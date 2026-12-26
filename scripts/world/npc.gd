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
const GREETED_FROM := 72.0  # how close the hero passes by to be greeted
const GREET_AGAIN := 90000  # msec before the same person greets again
const HEARD := 170.0  # how close the player must be to read what is said
const PATIENCE := 8.0  # then they walk on, around the player
const SPACE := 28.0  # the room people leave each other
const TURNS := [0.0, 0.45, 0.9, 1.35, -0.45, -0.9, -1.35]  # ways past somebody: on the right first

var npc_id := ""
var def: Dictionary = {}
var home := Vector2.ZERO
var world: Node
var rig: CharacterRig

var pace := PACE
var hurry := 1.0  # faster than they usually walk
var dances: Couple  # who holds them now, at a festival
var _marker: Label
var _name_label: Label
var room := ""  # the kind of house they are inside, "" outdoors
var door := Vector2.ZERO  # their own front door

var _lodges := []  # the house they sleep in while a festival lasts, else empty
var _moves_home := false  # after it, once they are out of doors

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
var _greeted := -GREET_AGAIN
var _next_hello := 0
var _passing := false  # the hero is close, and has not been away since
static var _last_hello := -60000
var _wait := 0.0
var _habit_in := 3.0  # seconds until they do their own little habit
var _fade: Tween
var _heading := Vector2.ZERO  # the way they are walking now, zero when they stand
var _turn := 0.0  # how far they step aside for somebody
var _turn_for := 0.0
var _aside := false  # they left their way, and have to find it again
var _blocked_for := 0.0
var _replan_in := 0.0
var _stood_by := 0.0  # how long they have waited beside the player for a word
var _squeeze := 0.0  # seconds they walk on without minding anyone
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
	collision_layer = Combat.LAYER_WORLD if visible else 0
	visibility_changed.connect(func() -> void: collision_layer = Combat.LAYER_WORLD if visible else 0)  # nobody bumps into those who are indoors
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
	_dress()
	_name_label = _label(def.get("name", npc_id), 7, Palette.BONE, -60)
	_name_label.visible = false
	_marker = _label("", 12, Palette.GOLD, -76)
	_build_bubble()
	_goal = [home.x, home.y, "down"]
	_wait = _rng.randf_range(10.0, 22.0)
	if world != null and def.has("house"):
		_settle()


func _dress() -> void:
	if def.has("look"):
		rig.paint_folk(def.look, npc_id)
	else:
		rig.build(rig_appearance(), str(def.get("class", "")))


## Finds their house, and is in it when it is night.
func _settle() -> void:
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


## Everyone they may meet.
func _people() -> Array:
	return get_tree().get_nodes_in_group("npcs")


func _may_visit(n: Npc) -> bool:
	return n._feast().size() != 1


## Whether the map shows them: the large one, or the small one in the corner.
func on_map(_big: bool) -> bool:
	return true


## What the talk window shows of them.
func portrait() -> Dictionary:
	return {"id": npc_id, "appearance": rig_appearance(), "class": str(def.get("class", ""))}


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
	return QuestManager.of_person(npc_id)


## "!" / "?" / "..." / "" for the head marker and the minimap.
func marker() -> String:
	if not QuestManager.wanted("talk", npc_id).is_empty():
		return "?"
	for q in quests():
		if QuestManager.is_ready(StringName(q)) and QuestManager.ender(StringName(q)) == npc_id:
			return "?"
	for q in quests():
		if QuestManager.is_available(StringName(q)) and QuestManager.definition(StringName(q)).giver == npc_id:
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
	if dances != null:
		dances.tire()
	if w.player != null:
		rig.face(w.player.global_position - global_position)
		w.player.rig.face(global_position - w.player.global_position)
	w.hud.open_npc(self)


## Indoors: whether the hero is in the same room of the same house.
func _in_sight() -> bool:
	return world.indoors == room and world.map_position().distance_to(inside) < 2.0


## Where they are on the map: at their door while they are indoors.
func map_position() -> Vector2:
	return inside if room != "" else position


func _physics_process(delta: float) -> void:
	var p: Player = world.player if world != null else null
	if room != "":  # two houses can share a room, so only guests of this one see them
		visible = p != null and _in_sight()
	var seen: bool = world == null or (visible and world.near(position))
	rig.set_process(seen)
	var gap := position.distance_to(p.position) if p != null and visible else INF
	if seen:
		var m := marker()
		if _marker.text != m:
			_marker.text = m
			_marker.add_theme_color_override("font_color", Palette.MUTED_TEXT if m == "..." else Palette.GOLD)
		if m != "":
			_marker.position.y = -76 + sin(Time.get_ticks_msec() / 250.0) * 1.5
		if def.has("hellos"):
			_greet(gap)
		_bubble_for -= delta
		_bubble.visible = _bubble_for > 0.0 and gap < HEARD
		if _bubble.visible:
			_bubble.position = Vector2(-_bubble.size.x * 0.25, -54.0 - _bubble.size.y * 0.5)
		_marker.visible = not _bubble.visible and dances == null
		_name_label.visible = gap < 90.0 and dances == null and _with == null and not _bubble.visible
	_heading = Vector2.ZERO
	if dances != null:
		return
	if _moves_home and room == "":
		_moves_home = false
		_move_to(GameData.npc(npc_id).house)
	if gap > INTERACT_RANGE * (3.0 if _stood_by >= PATIENCE else 1.2):  # not before they are well past
		_stood_by = 0.0
	if gap < INTERACT_RANGE and hurry <= 1.0 and (_path.is_empty() or _stood_by < PATIENCE):  # stops to talk
		if not world.hud.is_modal():
			_stood_by += delta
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
	_walk(delta)


## One step along the way, past the others and never through them.
func _walk(delta: float) -> void:
	var to := _path[0] - position
	var step := pace * hurry * delta
	_turn_for -= delta
	_squeeze -= delta
	var others := _others_near(SPACE + 34.0) if _squeeze <= 0.0 else []
	_replan_in -= delta
	var corner: bool = _aside and _replan_in <= 0.0 and room == "" and world.is_walkable(position) and [4.0, 9.0, 14.0].any(func(far: float) -> bool: return not world.is_walkable(position + to.limit_length(far)))
	if _aside and (others.is_empty() or corner):
		_aside = corner and not others.is_empty()
		_replan_in = 0.06
		_turn = 0.0
		if room == "":
			_path = world.route(position, _path[-1], _standing())
			to = _path[0] - position
	var last := _path.size() == 1
	if _door_is_busy(last, to.length()):
		rig.moving = false
		_blocked_for += delta
		return
	if to.length() <= step or (not last and not others.is_empty() and to.length() < 12.0):
		if last and _leaving and _someone_at(inside + STEP_OUT):  # lets them clear the doorstep first
			rig.moving = false
			_wait_blocked(delta)
			return
		if last:
			position = _path[0]
		elif to.length() > step:
			_aside = true  # cut the corner: the next stretch may lead through something
		_path.pop_front()
		if _path.is_empty():
			_blocked_for = 0.0
			_arrive()
		return
	_heading = _way_past(to, others)
	if _heading == Vector2.ZERO:
		rig.moving = false
		rig.face(to)
		_wait_blocked(delta)
		return
	_blocked_for = maxf(0.0, _blocked_for - delta * 0.5)
	rig.moving = true
	rig.face(_heading)
	position = _on_free_ground(position + _heading * step, last and to.length() < 24.0)


## Where a step really leads: along the edge of a wall, never into it.
func _on_free_ground(at: Vector2, there: bool) -> Vector2:
	if room != "" or there or world.is_walkable(at) or not world.is_walkable(position):
		return at
	_aside = true  # and looks for the way again
	for slid in [Vector2(at.x, position.y), Vector2(position.x, at.y)]:
		if world.is_walkable(slid):
			return slid
	return position


## Everyone they could bump into where they are now.
func _others_near(reach: float) -> Array:
	var found := []
	for n: Npc in _people():
		if n != self and n.room == room and (room == "" or n.inside == inside) and n.position.distance_to(position) < reach:
			found.append(n)
	if _stood_by >= PATIENCE and world.player.position.distance_to(position) < reach:
		found.append(world.player)
	if room == "":
		for s: Soldier in get_tree().get_nodes_in_group("soldiers"):
			if s.is_alive() and s.position.distance_to(position) < reach:
				found.append(s)
	return found


## Where the others are standing outdoors.
func _standing() -> Array:
	var spots := _people().filter(func(n: Npc) -> bool:
		return n != self and n != _with and n.room == "" and n._path.is_empty()).map(func(n: Npc) -> Vector2: return n.position)
	if _stood_by >= PATIENCE:
		spots.append(world.player.position)
	return spots


## One at a time through a door: whoever comes out goes first, and nobody turns
## to leave while somebody is still walking in.
func _door_is_busy(last: bool, left: float) -> bool:
	if _blocked_for > 12.0:
		return false
	var people := _people()
	if room != "":
		return _leaving and position.distance_to(_path[-1]) > SPACE * 2.0 and people.any(func(n: Npc) -> bool:
			return n != self and n.room == room and n.inside == inside and not n._leaving and not n._path.is_empty())
	if not last or not _goal[0] is String or left > SPACE + 8.0:
		return false
	var host := self if _goal[0] == "home" else _keeper()
	var mat: Vector2 = world.rooms.entrance(host.def.house[0])
	return people.any(func(n: Npc) -> bool:
		if n == self:
			return false
		if n.room != "":
			return n.inside == host.door and ((n._leaving and left > SPACE - 4.0) or n.position.distance_to(mat) < SPACE)
		var theirs := n.position.distance_to(_path[-1])  # two at one door: the nearer goes in first
		return n._path.size() == 1 and n._goal[0] is String and n._path[-1] == _path[-1] and (theirs < left or (theirs == left and n.npc_id < npc_id)))


func _someone_at(spot: Vector2) -> bool:
	return _blocked_for < 5.0 and _people().any(func(n: Npc) -> bool:
		return n != self and n.room == "" and n.position.distance_to(spot) < SPACE)


## The direction nearest to `to` that leaves the others their room. Zero: wait.
func _way_past(to: Vector2, others: Array) -> Vector2:
	var ahead := to.normalized()
	if others.is_empty():
		return ahead
	if _turn_for > 0.0 and _turn != 0.0 and _leads_past(ahead.rotated(_turn), others):
		return ahead.rotated(_turn)
	var turns := TURNS.duplicate()
	if _turn < 0.0:  # stays on the side it chose
		turns = [0.0, -0.45, -0.9, -1.35, 0.45, 0.9, 1.35]
	for t: float in turns:
		if t != 0.0 and _path.size() == 1 and to.length() < SPACE:
			break  # the place itself is taken: no walking in circles around it
		if _leads_past(ahead.rotated(t), others):
			if t != _turn:
				_turn = t
				_turn_for = 0.35
			_aside = _aside or t != 0.0
			return ahead.rotated(t)
	return Vector2.ZERO


func _leads_past(way: Vector2, others: Array) -> bool:
	if room == "" and not way.is_equal_approx((_path[0] - position).normalized()):  # not into a wall
		if not world.is_walkable(position + way * 6.0) or not world.is_walkable(position + way * 13.0):
			return false
	return _keeps_room(way, others)


func _keeps_room(way: Vector2, others: Array) -> bool:
	var far := minf(26.0, position.distance_to(_path[0])) if _path.size() == 1 else 26.0  # no farther than they go
	for o: Node2D in others:
		var their: Vector2 = o._heading if o is Npc else Vector2.ZERO
		var apart: Vector2 = o.position - position
		var gap := apart.length()
		if way.dot(apart) <= 0.0:
			continue
		var closing := way - their
		var when := clampf(apart.dot(closing) / maxf(0.01, closing.length_squared()), 0.0, far)
		if (apart - closing * when).length() < minf(SPACE, gap - 0.02):
			return false
	return true


## Somebody is in the way. After a moment they make do with where they are, or
## excuse themselves and push past.
func _wait_blocked(delta: float) -> void:
	var before := _blocked_for
	_blocked_for += delta
	if room == "" and not _path.is_empty():  # looks for another way: first one of them, then the other
		var first: bool = _others_near(SPACE + 20.0).all(func(o: Node2D) -> bool: return not o is Npc or o._path.is_empty() or npc_id < o.npc_id)
		var when := 0.7 if first else 2.2
		if before < when and _blocked_for >= when:
			_path = world.route(position, _path[-1], _standing() + _others_near(SPACE + 20.0).map(func(o: Node2D) -> Vector2: return o.position))
			_turn = 0.0
	if _blocked_for > 1.5 and room == "" and _goal.size() > 2 and _path[-1].distance_to(position) < SPACE * 1.6:
		_path.clear()
		_blocked_for = 0.0
		_arrive()
	elif _blocked_for > 5.0 and room == "" and _goal.size() > 2 and TimeManager.period() != TimeManager.Period.NIGHT:  # goes somewhere else instead
		_blocked_for = 0.0
		_path.clear()
		_part()
		_wait = 0.5
	elif _blocked_for > 7.0:
		_blocked_for = 0.0
		_squeeze = 1.2


func _on_period(period: TimeManager.Period) -> void:
	if not _feast().is_empty():
		return
	if period == TimeManager.Period.NIGHT:
		_head_for(["home"])
	elif _goal == ["home"]:
		_wait = minf(_wait, _rng.randf_range(1.0, 12.0))


## The gates close soon: back to the side of the wall they live on.
func _on_last_call() -> void:
	if on_the_wrong_side() or (not _path.is_empty() and _goal[0] is not String and world.gates.parts(door, Vector2(_goal[0], _goal[1]))) \
			or (_goal[0] is String and _goal[0] == "buy" and world.gates.parts(door, _keeper().door)):
		_head_for(["home"])


## Sleeps in this house for some days: [kind, x, y].
func lodge(h: Array) -> void:
	_moves_home = false
	if _lodges != h:
		_lodges = h
		_move_to(h)


func leave_lodging() -> void:
	_lodges = []
	_moves_home = true


func _move_to(h: Array) -> void:
	def = def.duplicate()
	def.house = h
	door = world.door_of(h[0], Vector2(h[1], h[2]))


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
	if _to_the_festival():
		return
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


## Where the festival of these days would have them, if there is one.
func _feast() -> Array:
	return world.festival.stops(self) if world != null and world.festival != null else []


## Sets out for the square, or for another place on it. False: today is a day like others.
func _to_the_festival() -> bool:
	var there := _feast()
	if there.is_empty() or _customer() != null:
		return false
	if there.size() == 1:  # their own place, to dance
		if _goal == there[0] and position.distance_to(Vector2(there[0][0], there[0][1])) < 5.0:
			_wait = 3.0  # else somebody was in the way: once more
		else:
			_head_for(there[0])
		return true
	if _goal in there:
		rig.face(world.festival.middle - position)
		if room == "" and _rng.randf() < 0.45 and _visit_someone():
			return true
	var free: Array = there.filter(func(s: Array) -> bool: return s != _goal and not _taken(s))
	if free.is_empty():
		return false
	_head_for(free[_rng.randi() % free.size()])
	return true


func _taken(stop: Array, but: Npc = null) -> bool:
	if stop[0] is String:
		return stop[0] == "buy" and _people().any(func(n: Npc) -> bool: return n._goal == stop)
	if world.festival != null and world.festival.holds(Vector2(stop[0], stop[1]), self):
		return true
	for n in _people():
		if n != self and n != but and n._goal.size() > 2 and Vector2(n._goal[0], n._goal[1]).distance_to(Vector2(stop[0], stop[1])) < SPACE + 4.0:
			return true
		if n != self and n != but and n.room == "" and n._path.is_empty() and n.position.distance_to(Vector2(stop[0], stop[1])) < SPACE + 4.0:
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
	_path = world.route(position, to, _standing())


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
		if room == "" and _goal in _feast():
			_wait *= 2.0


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
	for v in Interiors.SEATS[room].slice(1) if inside == door and _lodges.is_empty() and not _moves_home else Interiors.COUNTERS[room]:
		way.append(world.rooms.room(room).position + v)
	return way


# --- talking and buying ---------------------------------------------------------
static func _said() -> Dictionary:
	return GameData.load_json(CHATS)


func _chats() -> Array:
	return _said().chats


## Who runs the shop or forge they are going to.
func _keeper() -> Npc:
	return _keeper_of(_goal[1])


func _keeper_of(service: String) -> Npc:
	for n in _people():
		if n.def.get("service", "") == service:
			return n
	return null


func _customer() -> Npc:
	for n in _people():
		if def.has("service") and n != self and n._goal == ["buy", def.service] and not n._leaving:
			return n
	return null


## Walks over to somebody who is standing about, to talk. False if nobody is.
func _visit_someone() -> bool:
	var near: Array = _people().filter(func(n: Npc) -> bool:
		return n != self and _may_visit(n) and n.room == "" and n._with == null and n._path.is_empty() and n._goal.size() > 2 \
			and n._customer() == null and n.position.distance_to(position) < 420.0 \
			and (world.gates == null or not world.gates.parts(door, n.position)))
	if near.is_empty():
		return false
	return _walk_over_to(near[_rng.randi() % near.size()])


func _walk_over_to(friend: Npc) -> bool:
	var side := 1.0 if position.x > friend.position.x else -1.0
	for s in [side, -side]:
		var spot: Vector2 = friend.position + Vector2((SPACE + 2.0) * s, 0)
		if not _taken([spot.x, spot.y, ""], friend) and world.is_walkable(spot) and world.is_walkable(spot + Vector2(6.0 * s, 0)):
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
	for c: Dictionary in (friend if friend is Guest else self)._chats():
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
	if dances != null:
		dances.scatter()
	var friend := _with
	_with = null
	_script = []
	if is_instance_valid(friend) and friend._with == self:
		friend._with = null
		friend._script = []
		friend._wait = _rng.randf_range(4.0, 10.0)


## A short hello as the hero walks by. It belongs to no conversation, and stops when one opens.
func _greet(gap: float) -> void:
	if gap > GREETED_FROM:
		_passing = _passing and gap < GREETED_FROM * 1.6
		return
	var now := Time.get_ticks_msec()
	if _passing or _with != null or _bubble_for > 0.0 or now - _greeted < GREET_AGAIN or now - _last_hello < 9000 \
			or world.hud.is_modal() or SceneManager.is_dark() or not AudioManager.is_quiet():
		return
	_passing = true
	_greeted = now
	_last_hello = now
	var n := _next_hello % (def.hellos as Array).size()
	_next_hello = n + 1
	if _path.is_empty():
		rig.face(world.player.position - position)
	var time := AudioManager.say_aloud("%s_hello_%d" % [npc_id, n + 1], gap, false, HEARD, true)
	say(def.hellos[n], maxf(1.8, time + 0.4))


## Says a line of spoken.json aloud. Returns how long it takes.
func speak(line: String) -> float:
	var time := AudioManager.say_aloud(npc_id + "_" + line, world.player.global_position.distance_to(global_position) if world.indoors == "" else INF)
	say(GameData.spoken(npc_id, line), maxf(3.0, time + 0.4))
	return time


## What can be heard of this person besides their `lines`: {words: clip}.
func recorded(_only_talk := false) -> Dictionary:
	return {}


func say(line: String, seconds: float) -> void:
	(_bubble.get_child(0) as Label).text = line
	_bubble.size = Vector2.ZERO
	_bubble.visible = _bubble.visible and seconds > 0.0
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
