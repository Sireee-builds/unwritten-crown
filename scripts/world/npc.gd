class_name Npc
extends CharacterBody2D
## A villager. Talk with E; quest givers show a marker over their head:
##   !  a quest to offer     ?  a quest ready to hand in     ...  in progress
## Everyone has a round of places to go ("day" in npcs.json) and a house. They
## walk between them, spend time indoors, and stay home at night. Out of the
## player's sight the round goes on without being drawn.

const INTERACT_RANGE := 34.0
const PACE := 34.0
const STEP_OUT := Vector2(0, 8)  # from the door to the ground in front of it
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

var _path: Array[Vector2] = []
var _goal := []  # the stop they are at or heading for: [x, y, facing] or ["home"]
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
	_goal = [home.x, home.y, "down"]
	_wait = _rng.randf_range(10.0, 22.0)
	if world != null and def.has("house"):
		var h: Array = def.house
		door = world.door_of(h[0], Vector2(h[1], h[2]))
		if TimeManager.period() == TimeManager.Period.NIGHT:
			_goal = ["home"]
			_go_in()
			position = _seat()[-1]
			_path.clear()
		TimeManager.period_changed.connect(_on_period)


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
	return door if room != "" else position


func _physics_process(delta: float) -> void:
	var p: Player = world.player if world != null else null
	if room != "":  # two houses can share a room, so only guests of this one see them
		visible = p != null and world.indoors == room and world.map_position().distance_to(door) < 2.0
	var seen: bool = world == null or (visible and world.near(position))
	rig.set_process(seen)
	var gap := position.distance_to(p.position) if p != null and visible else INF
	if seen:
		var m := marker()
		_marker.text = m
		_marker.add_theme_color_override("font_color", Palette.MUTED_TEXT if m == "..." else Palette.GOLD)
		_marker.position.y = -76 + sin(Time.get_ticks_msec() / 250.0) * 1.5
		_name_label.visible = gap < 90.0
	if gap < INTERACT_RANGE:  # stops to talk
		rig.moving = false
		rig.face(p.position - position)
		return
	if _path.is_empty():
		rig.moving = false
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


## Picks the next stop of the round: not this one, and not where someone else is.
func _next() -> void:
	if TimeManager.period() == TimeManager.Period.NIGHT:
		if _goal != ["home"]:
			_head_for(["home"])
		_wait = 5.0
		return
	var stops: Array = def.day.filter(func(s: Array) -> bool: return s != _goal and not _taken(s))
	if stops.is_empty():
		_wait = 5.0
		return
	_head_for(stops[_rng.randi() % stops.size()])


func _taken(stop: Array) -> bool:
	if stop == ["home"]:
		return false
	for n in get_tree().get_nodes_in_group("npcs"):
		if n != self and n._goal.size() > 1 and Vector2(n._goal[0], n._goal[1]).distance_to(Vector2(stop[0], stop[1])) < 26.0:
			return true
	return false


func _head_for(stop: Array) -> void:
	if room != "" and stop == ["home"]:
		return
	_goal = stop
	if room != "":  # back out the way they came in; the rest follows at the door
		_path = _seat()
		_path.reverse()
		_path.append(world.rooms.entrance(room))
	else:
		_walk_to_goal()


func _walk_to_goal() -> void:
	var to := door + STEP_OUT if _goal == ["home"] else Vector2(_goal[0], _goal[1])
	_path = world.route(position, to)


func _arrive() -> void:
	if room != "" and _goal != ["home"]:
		_go_out()
	elif room == "" and _goal == ["home"]:
		_go_in()
	else:
		var ways := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
		rig.face(ways[_goal[2] if room == "" else Interiors.SEATS[room][0]])
		_wait = _rng.randf_range(9.0, 20.0) if room == "" else _rng.randf_range(18.0, 35.0)


func _go_in() -> void:
	room = def.house[0]
	position = world.rooms.entrance(room)
	_path = _seat()


func _go_out() -> void:
	room = ""
	position = door + STEP_OUT
	visible = true
	modulate.a = 0.0
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(self, "modulate:a", 1.0, 0.3)
	_walk_to_goal()


## The way from the doormat to their place in the room.
func _seat() -> Array[Vector2]:
	var way: Array[Vector2] = []
	for v in Interiors.SEATS[room].slice(1):
		way.append(world.rooms.room(room).position + v)
	return way
