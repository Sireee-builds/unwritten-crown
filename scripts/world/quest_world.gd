class_name QuestWorld
extends Node
## What the quests put into the world: the stronger creatures that come with a
## quest and stay after it ("spawns" in quests.json), the single named ones that
## wait until they are beaten, the hidden places to search ("find") and the
## things to pick ("pick"). What is marked "night" is there from 6 PM to 6 AM.

var world: Node2D
var _spots := {}  # "quest/objective/place" -> QuestSpot
var _picked := {}  # the keys of the places emptied this night
var _night := []  # what goes away at dawn
var _dark := false
var _own := {}  # a quest of the guild -> the creatures that came with it
var _open: Array[StringName] = []  # quests on offer, to tell of the new ones


func _ready() -> void:
	QuestManager.quest_started.connect(func(id: StringName) -> void:
		QuestManager.record("visit", world.current_area)  # they may be standing there already
		_populate(id)
		_refresh_spots())
	QuestManager.quest_progressed.connect(func(_id: StringName) -> void: _refresh_spots())
	QuestManager.quest_completed.connect(func(id: StringName) -> void:
		for e: Variant in _own.get(id, []):
			if is_instance_valid(e) and e.is_alive():
				e.fade()
		_own.erase(id)
		_refresh_spots()
		_tell.call_deferred())
	GameManager.leveled_up.connect(func(_level: int) -> void: _tell.call_deferred())
	_dark = VillageGates.night(TimeManager.minute_of_day)
	# in the order of the story, so that the latest to take a place keeps it
	for id: String in GameData.quests():
		if QuestManager.state(StringName(id)) in [QuestManager.State.ACTIVE, QuestManager.State.COMPLETED]:
			_populate(StringName(id))
	for id: String in QuestManager.contracts:
		if QuestManager.state(StringName(id)) == QuestManager.State.ACTIVE:
			_populate(StringName(id))
	_refresh_spots()
	_open = _offers()


func _process(_delta: float) -> void:
	if VillageGates.night(TimeManager.minute_of_day) == _dark:
		return
	_dark = not _dark
	_picked.clear()
	_refresh_spots()
	if _dark:
		for id: String in GameData.quests():
			if QuestManager.state(StringName(id)) in [QuestManager.State.ACTIVE, QuestManager.State.COMPLETED]:
				_populate(StringName(id), true)
		return
	for e: Variant in _night:
		if is_instance_valid(e):
			e.fade()
	_night.clear()


## Whether this quest, or one goal of it, is played on the map the hero is on.
func here(def: Dictionary, goal := {}) -> bool:
	return QuestManager.map_of(def, goal) == world.map_id()


## Where a place to search is: some are in a room of the castle.
func spot_at(goal: Dictionary, at: Array) -> Vector2:
	var p := Vector2(at[0], at[1])
	return p + world.rooms.room(goal.room).position if goal.has("room") else p


func _populate(id: StringName, only_night := false) -> void:
	var def := QuestManager.definition(id)
	if not here(def):
		return
	if def.has("contract"):
		_send_out(id, def)
		return
	for s: Dictionary in def.get("spawns", []):
		var by_night: bool = s.get("night", false)
		if (by_night and not _dark) or (only_night and not by_night):
			continue
		if s.get("unique", false) and _beaten(id, s.tag):
			continue
		var rect := _rect(s.rect)
		if s.get("clear", false):
			for e: Enemy in get_tree().get_nodes_in_group("enemies"):
				if not e is Boss and not e is Soldier and e.respawns and rect.has_point(e.home):
					e.queue_free()
		for i in int(s.count):
			var lvl := randi_range(int(s.level[0]), int(s.level[1]))
			var e: Enemy = world.spawn_enemy(s.enemy, lvl, world.random_point_in(rect), rect, s)
			if by_night:
				_night.append(e)


## The creatures of a guild quest come once, as many as are still to be beaten.
func _send_out(id: StringName, def: Dictionary) -> void:
	var left := 0
	for i in def.objectives.size():
		if str(def.objectives[i].target) == String(id):
			left = int(def.objectives[i].count) - int(QuestManager.progress(id)[i])
	_own[id] = []
	for s: Dictionary in def.get("spawns", []):
		var rect := _rect(s.rect)
		for i in mini(int(s.count), left):
			var e: Enemy = world.spawn_enemy(s.enemy, randi_range(int(s.level[0]), int(s.level[1])), world.random_point_in(rect), rect, s)
			e.respawns = false
			_own[id].append(e)
			left -= 1


func _beaten(id: StringName, tag: String) -> bool:
	var objectives: Array = QuestManager.definition(id).objectives
	for i in objectives.size():
		if objectives[i].target == tag:
			return QuestManager.is_met(id, i)
	return false


func _refresh_spots() -> void:
	var wanted := {}
	for id in QuestManager.ids_in_state(QuestManager.State.ACTIVE):
		var def := QuestManager.definition(id)
		var objectives: Array = def.get("objectives", [])
		for i in objectives.size():
			var goal: Dictionary = objectives[i]
			if not goal.type in ["find", "pick", "escort"] or not here(def, goal) or not QuestManager.is_open(id, i) or (goal.get("night", false) and not _dark):
				continue
			var at: Array = goal.get("places", [[goal.get("x"), goal.get("y")]])
			for n in at.size():
				var key := "%s/%d/%d" % [id, i, n]
				if not _picked.has(key):
					wanted[key] = [goal, Vector2(goal.path[0][0], goal.path[0][1]) if goal.type == "escort" else spot_at(goal, at[n])]
	for key: String in _spots.keys():
		if not wanted.has(key):
			_spots[key].queue_free()
			_spots.erase(key)
	for key: String in wanted:
		if not _spots.has(key):
			if wanted[key][0].type == "escort":
				_spots[key] = Escort.create(world, wanted[key][0])
				world.entities.add_child(_spots[key])
				continue
			var spot := QuestSpot.new()
			spot.goal = wanted[key][0]
			spot.position = wanted[key][1]
			spot.taken = func() -> void: _picked[key] = true
			world.entities.add_child(spot)
			_spots[key] = spot


## Where the open goals of the quests on screen are, for the maps.
func places() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for id in QuestManager.tracked():
		if QuestManager.is_ready(id):
			continue
		var def := QuestManager.definition(id)
		var objectives: Array = def.get("objectives", [])
		for i in objectives.size():
			var goal: Dictionary = objectives[i]
			if not QuestManager.is_open(id, i) or not here(def, goal):
				continue
			match goal.type:
				"find":
					out.append(world.door_at("castle") if goal.has("room") else Vector2(goal.x, goal.y))
				"pick", "escort":
					for key: String in _spots:
						if _spots[key].goal == goal:
							out.append(_spots[key].position)
				"visit":
					for a: Dictionary in world.map.areas:
						if a.name == goal.target:
							out.append(_rect(a.rect).get_center())
				"kill":
					var there: Array = def.get("spawns", []).filter(func(s: Dictionary) -> bool: return s.tag == goal.target)
					if there.is_empty():  # an ordinary creature: where it lives closest to the hero
						there = world.map.enemy_zones.filter(func(z: Dictionary) -> bool: return z.enemy == goal.target)
						var from: Vector2 = world.map_position()
						there.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rect(a.rect).get_center().distance_squared_to(from) < _rect(b.rect).get_center().distance_squared_to(from))
						there.resize(mini(1, there.size()))
					for s: Dictionary in there:
						out.append(_rect(s.rect).get_center())
	return out


func _offers() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in QuestManager.upcoming():
		if QuestManager.is_available(id):
			out.append(id)
	return out


## Someone in the village has something new to ask.
func _tell() -> void:
	var now := _offers()
	var said: Array[String] = []
	for id in now:
		var who: String = GameData.npc(QuestManager.definition(id).giver).get("name", "")
		if not id in _open and not who in said:
			said.append(who)
			world.hud.show_area(who, "Has a new quest for you", "quest")
	_open = now


static func _rect(r: Array) -> Rect2:
	return Rect2(r[0], r[1], r[2], r[3])


## A place to search: a gold mark floats over it until E is pressed there.
## Or a flower to pick, which shines in the dark.
class QuestSpot:
	extends Node2D

	var goal := {}
	var taken := Callable()
	var _mark: Sprite2D
	var _high := -30.0

	func _ready() -> void:
		add_to_group("interactable")
		_mark = Sprite2D.new()
		_mark.texture = Art.codex("markers/quest_available.png")
		_mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mark.scale = Vector2.ONE * 16.0 / _mark.texture.get_height()
		if goal.type == "pick":
			_high = -20.0
			_mark.scale *= 0.6
			var picture := str(goal.get("picture", "res://assets/environments/greenfield/props/herb.png"))
			if goal.has("icon"):  # what somebody has lost
				var thing := Sprite2D.new()
				thing.texture = Contracts.picture(goal.icon)
				thing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				thing.scale = Vector2.ONE * float(goal.tall) / Contracts.ICON
				thing.position.y = -float(goal.tall) * 0.35
				add_child(thing)
			elif picture != "":  # else it is there already, or cannot be seen
				var flower := Sprite2D.new()
				flower.texture = load(picture)
				flower.offset.y = -flower.texture.get_height() / 2.0 + 8.0
				if not goal.has("picture"):
					flower.modulate = Color(1.1, 1.35, 2.4)
				Hd.fit(flower)
				if goal.has("tall"):  # so many pixels high in the game
					flower.scale = Vector2.ONE * float(goal.tall) / flower.texture.get_height()
				add_child(flower)
			var light := Sprite2D.new()  # a soft shine, drawn over the dark
			light.texture = GradientTexture2D.new()
			light.texture.gradient = Gradient.new()
			light.texture.gradient.set_color(0, Color(0.5, 0.7, 1.0, 0.75))
			light.texture.gradient.set_color(1, Color(0.3, 0.5, 1.0, 0.0))
			light.texture.fill = GradientTexture2D.FILL_RADIAL
			light.texture.fill_from = Vector2(0.5, 0.5)
			light.texture.fill_to = Vector2(1.0, 0.5)
			light.texture.width = 64
			light.texture.height = 64
			light.position.y = -6.0
			light.material = CanvasItemMaterial.new()
			light.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			add_child(light)
		_mark.z_index = 30
		add_child(_mark)

	func _process(_delta: float) -> void:
		_mark.position.y = _high + sin(Time.get_ticks_msec() / 320.0) * 2.0

	func interact_position() -> Vector2:
		return global_position

	func interact_prompt() -> String:
		return str(goal.get("verb", "Pick" if goal.type == "pick" else "Search"))

	func can_interact() -> bool:
		return true

	func interact(w: Node) -> void:
		taken.call()
		if goal.type == "pick":
			AudioManager.play_sfx(&"gather", 0.1)
			w.hud.toast("+1 %s" % str(goal.get("what", str(goal.target).capitalize())))
		else:
			w.hud.open_find(goal)
		QuestManager.record(goal.type, goal.target)
