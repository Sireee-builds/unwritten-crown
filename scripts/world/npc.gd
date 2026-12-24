class_name Npc
extends CharacterBody2D
## A villager. Talk with E; quest givers show a marker over their head:
##   !  a quest to offer     ?  a quest ready to hand in     ...  in progress
## Everyone has a round of places to go ("day" in npcs.json) and a house. They
## walk between them, stop to talk with each other, buy at the shop and the
## forge, spend time indoors, and stay home at night. Out of the player's sight
## all of it goes on without being drawn.

const INTERACT_RANGE := 34.0
const PACE := 34.0
const STEP_OUT := Vector2(0, 8)  # from the door to the ground in front of it
const CHATS := "res://data/npcs/chats.json"
const HEARD := 170.0  # how close the player must be to read what is said
const PAINTED := "res://assets/villagers/%s.png"

var npc_id := ""
var def: Dictionary = {}
var home := Vector2.ZERO
var world: Node
var rig: CharacterRig

var _marker: Label
var _name_label: Label
var room := ""  # the kind of house they are inside, "" outdoors
var door := Vector2.ZERO  # their own front door

var inside := Vector2.ZERO  # the door of the house they are in now

var _path: Array[Vector2] = []
## Where they are or are heading: [x, y, facing], ["home"], ["buy", service] or ["chat"].
var _goal := []
var _leaving := false  # on the way out of a room
var _with: Npc  # who they are talking with, or walking over to
var _script: Array = []  # what is left to say: [who, line, item]
var _say_in := 0.0
var _bubble: PanelContainer
var _bubble_for := 0.0
var _wait := 0.0
var _habit_in := 3.0  # seconds until they do their own little habit
var _fade: Tween
var _rng := RandomNumberGenerator.new()


static func create(id: String, at: Vector2) -> Npc:
	var n := Npc.new()
	n.npc_id = id
	n.def = GameData.npc(id)
	n.home = at
	n.position = at
	return n


func _ready() -> void:
	_rng.seed = hash(npc_id)
	add_to_group("interactable")
	add_to_group("npcs")
	collision_layer = Combat.LAYER_WORLD
	collision_mask = 0  # their paths already lead around everything
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 7.0
	shape.shape = c
	shape.position = Vector2(0, -4)
	add_child(shape)
	add_child(Fx.shadow(0.75))
	rig = CharacterRig.new()
	add_child(rig)
	if ResourceLoader.exists(PAINTED % npc_id):
		rig.paint(load(PAINTED % npc_id))
	else:
		rig.build(rig_appearance(), str(def.get("class", "")))
	_name_label = _label(def.get("name", npc_id), 7, Palette.BONE, -60)
	_name_label.visible = false
	_marker = _label("", 12, Palette.GOLD, -76)
	_build_bubble()
	_goal = [home.x, home.y, "down"]
	_wait = _rng.randf_range(10.0, 22.0)
	if world != null and def.has("house"):
		var h: Array = def.house
		door = world.door_of(h[0], Vector2(h[1], h[2]))
		if TimeManager.period() == TimeManager.Period.NIGHT:
			_goal = ["home"]
			_go_in()
			position = _way_in()[-1]
			_path.clear()
		TimeManager.period_changed.connect(_on_period)
		if world.gates != null:
			world.gates.last_call.connect(_on_last_call)


func _label(text: String, size: int, color: Color, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size * 2)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 32)
	l.scale = Vector2(0.5, 0.5)
	l.position = Vector2(-60, y)
	l.z_index = 30
	add_child(l)
	return l


## The NPC's look; the mother shares the player's skin tone and hair colour.
func rig_appearance() -> Dictionary:
	var app: Dictionary = GameData.default_appearance()
	app.merge(def.get("appearance", {}), true)
	for key in def.get("inherit", []):
		app[key] = GameManager.character.get("appearance", {}).get(key, app.get(key))
	return app


func display_name() -> String:
	return str(def.get("name", npc_id))


func quests() -> Array:
	return def.get("quests", [])


## "!" / "?" / "..." / "" for the head marker and the minimap.
func marker() -> String:
	if not QuestManager.wanted("talk", npc_id).is_empty():
		return "?"
	for q in quests():
		if QuestManager.is_ready(StringName(q)):
			return "?"
	for q in quests():
		if QuestManager.is_available(StringName(q)):
			return "!"
	for q in quests():
		if QuestManager.state(StringName(q)) == QuestManager.State.ACTIVE:
			return "..."
	return ""


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return "Talk"


func can_interact() -> bool:
	return visible


func interact(w: Node) -> void:
	if w.player != null:
		rig.face(w.player.global_position - global_position)
		w.player.rig.face(global_position - w.player.global_position)
	w.hud.open_npc(self)


## Where they are on the map: at their door while they are indoors.
func map_position() -> Vector2:
	return inside if room != "" else position


func _physics_process(delta: float) -> void:
	var p: Player = world.player if world != null else null
	if room != "":  # two houses can share a room, so only guests of this one see them
		visible = p != null and world.indoors == room and world.map_position().distance_to(inside) < 2.0
	var seen: bool = world == null or (visible and world.near(position))
	rig.set_process(seen)
	var gap := position.distance_to(p.position) if p != null and visible else INF
	if seen:
		var m := marker()
		_marker.text = m
		_marker.add_theme_color_override("font_color", Palette.MUTED_TEXT if m == "..." else Palette.GOLD)
		_marker.position.y = -76 + sin(Time.get_ticks_msec() / 250.0) * 1.5
		_bubble_for -= delta
		_bubble.visible = _bubble_for > 0.0 and gap < HEARD
		_bubble.position = Vector2(-_bubble.size.x * 0.25, -54.0 - _bubble.size.y * 0.5)
		_marker.visible = not _bubble.visible
		_name_label.visible = gap < 90.0 and _with == null and not _bubble.visible
	if gap < INTERACT_RANGE:  # stops to talk
		rig.moving = false
		rig.face(p.position - position)
		return
	if _path.is_empty():
		rig.moving = false
		if _with != null and _talk(delta):
			return
		_habit_in -= delta
		if _habit_in <= 0.0:
			_habit_in = _rng.randf_range(4.0, 8.0)
			rig.do_habit()
		_wait -= delta
		if _wait <= 0.0 and world != null and def.has("day"):
			_next()
		return
	var to := _path[0] - position
	var step := PACE * delta
	rig.moving = true
	rig.face(to)
	if to.length() > step:
		position += to.normalized() * step
		return
	position = _path.pop_front()
	if _path.is_empty():
		_arrive()


func _on_period(period: TimeManager.Period) -> void:
	if period == TimeManager.Period.NIGHT:
		_head_for(["home"])
	elif _goal == ["home"]:
		_wait = minf(_wait, _rng.randf_range(1.0, 12.0))


## The gates close soon: back to the side of the wall they live on.
func _on_last_call() -> void:
	if on_the_wrong_side() or (not _path.is_empty() and _goal[0] is not String and world.gates.parts(door, Vector2(_goal[0], _goal[1]))) \
			or (_goal[0] is String and _goal[0] == "buy" and world.gates.parts(door, _keeper().door)):
		_head_for(["home"])


func on_the_wrong_side() -> bool:
	return def.has("house") and world.gates.parts(door, map_position())


## At home at once, without the walk.
func be_home() -> void:
	_part()
	_leaving = false
	_goal = ["home"]
	_go_in()
	position = _way_in()[-1]
	_path.clear()


func _can_reach(stop: Array) -> bool:
	if stop == ["home"] or world.gates == null:
		return true
	return not world.gates.parts(door, _keeper_of(stop[1]).door if stop[0] is String else Vector2(stop[0], stop[1]))


## Picks the next stop of the round: not this one, and not where someone else is.
func _next() -> void:
	if TimeManager.period() == TimeManager.Period.NIGHT:
		if _goal != ["home"]:
			_head_for(["home"])
		_wait = 5.0
		return
	if _customer() != null:  # somebody is coming to the counter
		_wait = 4.0
		return
	if room == "" and _rng.randf() < 0.45 and _visit_someone():
		return
	var stops: Array = def.day.filter(func(s: Array) -> bool: return s != _goal and not _taken(s) and _can_reach(s))
	if stops.is_empty():
		_wait = 5.0
		return
	_head_for(stops[_rng.randi() % stops.size()])


func _taken(stop: Array) -> bool:
	if stop[0] is String:
		return stop[0] == "buy" and get_tree().get_nodes_in_group("npcs").any(func(n: Npc) -> bool: return n._goal == stop)
	for n in get_tree().get_nodes_in_group("npcs"):
		if n != self and n._goal.size() > 2 and Vector2(n._goal[0], n._goal[1]).distance_to(Vector2(stop[0], stop[1])) < 26.0:
			return true
	return false


func _head_for(stop: Array) -> void:
	_part()
	if room != "" and inside == door and stop == ["home"]:
		return
	_goal = stop
	if stop[0] is String and stop[0] == "buy":
		var keeper := _keeper()
		if keeper != null and keeper.room == "" and keeper._with == null:
			keeper._head_for(["home"])
	if room == "":
		_walk_to_goal()
	elif not _leaving:  # back out the way they came in; the rest follows at the door
		_leaving = true
		_path = _way_in()
		_path.reverse()
		_path.append(world.rooms.entrance(room))


func _walk_to_goal() -> void:
	var to: Vector2
	match _goal[0]:
		"home": to = door + STEP_OUT
		"buy": to = _keeper().door + STEP_OUT
		_: to = Vector2(_goal[0], _goal[1])
	_path = world.route(position, to)


func _arrive() -> void:
	if _leaving:
		_go_out()
	elif room == "" and _goal[0] is String:
		_go_in()
	elif room != "" and _goal[0] is String and _goal[0] == "buy":
		_with = _keeper()
		_say_in = 0.6
		_wait = 12.0  # how long they will wait to be served
	elif _with == null:
		var ways := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
		rig.face(ways[_goal[2] if room == "" else Interiors.SEATS[room][0]])
		_wait = _rng.randf_range(9.0, 20.0) if room == "" else _rng.randf_range(18.0, 35.0)


func _go_in() -> void:
	var host := _keeper() if _goal[0] == "buy" else self
	room = host.def.house[0]
	inside = host.door
	position = world.rooms.entrance(room)
	_path = _way_in()


func _go_out() -> void:
	_leaving = false
	position = inside + STEP_OUT
	room = ""
	visible = true
	modulate.a = 0.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, 0.3)
	_walk_to_goal()


## The way from the doormat to their place in the room they are in.
func _way_in() -> Array[Vector2]:
	var way: Array[Vector2] = []
	for v in Interiors.SEATS[room].slice(1) if inside == door else Interiors.COUNTERS[room]:
		way.append(world.rooms.room(room).position + v)
	return way


# --- talking and buying ---------------------------------------------------------
static func _said() -> Dictionary:
	return GameData.load_json(CHATS)


## Who runs the shop or forge they are going to.
func _keeper() -> Npc:
	return _keeper_of(_goal[1])


func _keeper_of(service: String) -> Npc:
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.def.get("service", "") == service:
			return n
	return null


func _customer() -> Npc:
	for n in get_tree().get_nodes_in_group("npcs"):
		if def.has("service") and n != self and n._goal == ["buy", def.service] and not n._leaving:
			return n
	return null


## Walks over to somebody who is standing about, to talk. False if nobody is.
func _visit_someone() -> bool:
	var near: Array = get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool:
		return n != self and n.room == "" and n._with == null and n._path.is_empty() and n._goal.size() > 2 \
			and n._customer() == null and n.position.distance_to(position) < 420.0 \
			and (world.gates == null or not world.gates.parts(door, n.position)))
	if near.is_empty():
		return false
	var friend: Npc = near[_rng.randi() % near.size()]
	var side := 1.0 if position.x > friend.position.x else -1.0
	for s in [side, -side]:
		var spot: Vector2 = friend.position + Vector2(26.0 * s, 0)
		if world.is_walkable(spot) and world.is_walkable(spot + Vector2(6.0 * s, 0)):
			_goal = [spot.x, spot.y, "left" if s > 0.0 else "right"]
			_with = friend
			friend._with = self
			_script = _pick_chat(friend)
			_say_in = 0.7
			_walk_to_goal()
			return true
	return false


func _pick_chat(friend: Npc) -> Array:
	var own := []
	var any := []
	for c in _said().chats:
		if not c.has("who"):
			any.append([c.lines, self, friend])
		elif c.who == [npc_id, friend.npc_id]:
			own.append([c.lines, self, friend])
		elif c.who == [friend.npc_id, npc_id]:
			own.append([c.lines, friend, self])
	var from := own if not own.is_empty() and _rng.randf() < 0.6 else any
	var pick: Array = from[_rng.randi() % from.size()]
	var lines := []
	for i in pick[0].size():
		lines.append([pick[1 + i % 2], pick[0][i], ""])
	return lines


## One moment of a conversation. The one who walked over leads it. Returns
## false when there is nothing to hold them here.
func _talk(delta: float) -> bool:
	if not is_instance_valid(_with):
		_with = null
		return false
	var buying: bool = _goal[0] is String and _goal[0] == "buy"
	if not buying and _with._path.is_empty() and _with.position.distance_to(position) < 60.0:
		rig.face(_with.position - position)
	if not buying and _with._script.size() > 0:  # the other one leads
		return true
	if buying:
		if _with.room != room or not _with._path.is_empty() or _with._leaving:  # nobody behind the counter yet
			_wait -= delta
			if _wait <= 0.0:
				_with = null
				_wait = 0.0
			return _with != null
		rig.face(_with.position - position)
		_with.rig.face(position - _with.position)
		if _script.is_empty() and _say_in > 0.0 and _wait > 0.0:
			var deals: Array = _said().trade[_goal[1]]
			var deal: Dictionary = deals[_rng.randi() % deals.size()]
			for i in deal.lines.size():
				_script.append([self if i % 2 == 0 else _with, deal.lines[i], deal.item if i == 1 else ""])
			_wait = 0.0
	_say_in -= delta
	if _say_in > 0.0:
		return true
	if _script.is_empty():
		_part()
		_wait = _rng.randf_range(1.0, 4.0)
		return true
	var next: Array = _script.pop_front()
	var time := 1.5 + str(next[1]).length() * 0.045
	next[0].say(next[1], time)
	if next[2] != "":
		_receive(next[2])
	_say_in = time + 0.35
	return true


## Ends a conversation for both.
func _part() -> void:
	var friend := _with
	_with = null
	_script = []
	if is_instance_valid(friend) and friend._with == self:
		friend._with = null
		friend._script = []
		friend._wait = _rng.randf_range(4.0, 10.0)


## Says a line of spoken.json aloud. Returns how long it takes.
func speak(line: String) -> float:
	var time := AudioManager.say_aloud(npc_id + "_" + line, world.player.global_position.distance_to(global_position) if world.indoors == "" else INF)
	say(GameData.spoken(npc_id, line), maxf(3.0, time + 0.4))
	return time


func say(line: String, seconds: float) -> void:
	(_bubble.get_child(0) as Label).text = line
	_bubble.size = Vector2.ZERO
	_bubble_for = seconds


## What they bought, held up for a moment.
func _receive(item: String) -> void:
	var s := Sprite2D.new()
	s.texture = Art.item_icon(item)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.scale = Vector2.ONE * 16.0 / s.texture.get_width()
	s.position = Vector2(0, -52)
	s.z_index = 31
	add_child(s)
	var t := create_tween()
	t.tween_property(s, "position:y", -64.0, 0.5).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.0)
	t.tween_property(s, "modulate:a", 0.0, 0.4)
	t.tween_callback(s.queue_free)


func _build_bubble() -> void:
	_bubble = make_bubble()
	add_child(_bubble)


static func make_bubble() -> PanelContainer:
	var bubble := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.93, 0.88, 0.77, 0.97)
	box.border_color = Color(0.24, 0.17, 0.11)
	box.set_border_width_all(2)
	box.set_corner_radius_all(9)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 6
	box.content_margin_bottom = 7
	bubble.add_theme_stylebox_override("panel", box)
	bubble.scale = Vector2(0.5, 0.5)
	bubble.z_index = 40
	bubble.visible = false
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble.add_child(l)
	var tail := Polygon2D.new()
	tail.color = box.border_color
	bubble.add_child(tail)
	bubble.resized.connect(func() -> void:
		var at := Vector2(bubble.size.x / 2.0, bubble.size.y - 1.0)
		tail.polygon = PackedVector2Array([at + Vector2(-7, 0), at + Vector2(7, 0), at + Vector2(0, 8)]))
	return bubble
