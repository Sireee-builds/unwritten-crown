class_name VillageGates
extends Node
## The doors in Ashbrook's wall, and in Valedorn's. They stand open by day and are shut in the
## evening, at 6 PM, until 6 in the morning: whoever is still outside has to
## wait there. The north and south gatehouses have two leaves each, seen from
## the front; the west and east roads pass between towers with
## long leaves that close across them.

signal last_call  # an hour before: villagers go to the side they live on

const CALL := 17 * 60
const SHUT := 18 * 60
const OPEN := 6 * 60
const LATEST := 18 * 60 + 30  # nobody is waited for any longer
const ROOT := "res://assets/environments/greenfield/props/"
const SWING := 1.1  # seconds
const AJAR := 0.3  # how wide an open leaf looks from the front
const STEP := 17.0  # one piece of the shut side gates
const RAISED := 58.0  # the shut leaves are this high, so they are drawn that much up the screen
const THICK := 32.0
## What differs in Valedorn, whose gates are of stone (tools/kingdom_walls.py): the
## place of the doors in the drawing of the gatehouse, and what the watch says.
const CITY := {"root": "res://assets/environments/kingdom/props/", "leaf": Vector2(134, 233), "wide": 104.0, "px": 1.5, "half": 33.0,
	"soon": "The gates of Valedorn close in an hour, at 6 PM.",
	"shut": "Evening. The gates of Valedorn stay shut until six.",
	"open": "Morning. The gates of Valedorn are open.",
	"inside": "The gates stay shut from six in the evening until six in the morning. King's order, and a good one. If you have no bed in the city, sit down by our brazier. Nobody will trouble you here, and we will wake you when we open.",
	"danger": "Something is moving close by, we can hear it from up here. This is no place to sit down. Deal with it, or lead it away, and then come back to us.",
	"outside": "The captain counts the keys, so do not ask twice. But it looks quiet, and the stones are still warm from the day. Sit there with your back to the wall, and we will keep an eye on you until the gates open, at six in the morning."}

var world: Node2D
var doorstops: Array = []  # where the open doors stand
var gates: Array[Dictionary] = []  # {area, front, shut, body, open_body, leaves, pieces, spot}
var _minute := -1
var _city := false


static func night(minute: int) -> bool:
	return minute >= SHUT or minute < OPEN


## From the last call on, nobody sets out across the wall.
static func closing(minute: int) -> bool:
	return minute >= CALL or minute < OPEN


func build(w: Node2D, gatehouses: Array[Sprite2D]) -> void:
	world = w
	_city = world.map_id() == "kingdom"
	for i in world.map.gates.front.size():
		var g: Array = world.map.gates.front[i]
		if _city:
			_add_city_front(Vector2(g[0], g[1]))
			continue
		var house: Sprite2D = gatehouses.filter(func(s: Sprite2D) -> bool: return s.position == Vector2(g[0], g[1]))[0]
		_add_front(Vector2(g[0], g[1]), house)
	for g: Array in world.map.gates.side:
		_add_side(float(g[0]), float(g[1]), float(g[2]))
	_minute = TimeManager.minute_of_day
	for g in gates:
		_set_shut(g, night(_minute) and _is_clear(g), false)
		var bell := GateSpot.new()
		bell.gates = self
		bell.gate = g
		world.entities.add_child(bell)


func _add_front(at: Vector2, house: Sprite2D) -> void:
	var leaves := []
	for side in [0, 1]:
		var leaf := Sprite2D.new()
		leaf.texture = load(ROOT + ("wall_leaf_l.png" if side == 0 else "wall_leaf_r.png"))
		leaf.centered = false
		leaf.texture_filter = house.texture_filter
		leaf.offset.x = 0.0 if side == 0 else -float(leaf.texture.get_width())
		# in the drawing's pixels, from the gatehouse's corner: under the lintel
		leaf.position = house.offset + Vector2(236 if side == 0 else 408, 354)
		house.add_child(leaf)  # so that it fades with the gatehouse
		leaves.append(leaf)
	_add(Rect2(at.x - 24, at.y - 16, 48, 14), true, leaves, [], [])


## The gatehouses of the city come and go with the squares around the hero, so
## their doors stand by themselves, just in front of them.
func _add_city_front(at: Vector2) -> void:
	var size: Dictionary = world.map.sprites.city_gate
	var corner := at + Vector2(-size.w / 2.0, 2.0 - size.h)
	var leaves := []
	for side in [0, 1]:
		var leaf := Sprite2D.new()
		leaf.texture = load(CITY.root + ("city_leaf_l.png" if side == 0 else "city_leaf_r.png"))
		leaf.centered = false
		leaf.position = Vector2(corner.x + (CITY.leaf.x + CITY.wide * side) / CITY.px, at.y + 0.2)
		var top: float = corner.y + CITY.leaf.y / CITY.px
		leaf.offset = Vector2(-float(leaf.texture.get_width()) * side, (top - leaf.position.y) * CITY.px)
		Hd.fit(leaf, CITY.px)
		leaf.set_meta("wide", leaf.scale.x)
		leaf.set_meta("stays", true)
		world.entities.add_child(leaf)
		world.cover(leaf, Rect2(corner + Vector2(4, 4), Vector2(size.w - 8, size.h - 8)))
		leaves.append(leaf)
	_add(Rect2(at.x - CITY.half, at.y - 18, CITY.half * 2.0, 16), true, leaves, [], [])


func _add_side(x: float, y0: float, y1: float) -> void:
	var inward := 1.0 if x < world.village.get_center().x else -1.0
	var leaves := []
	var stops := []
	# In Ashbrook they stand open against each tower. In the city, where houses are
	# close by, they slide into the towers, and nothing of them is seen by day.
	for y: float in [] if _city else [y0 + 2.0, y1 - 1.0]:
		var leaf := Sprite2D.new()
		leaf.texture = load(ROOT + "wall_leaf_open.png")
		leaf.centered = false
		leaf.offset = Vector2(0, -leaf.texture.get_height())
		leaf.position = Vector2(x + inward * 16.0, y)
		Hd.fit(leaf)
		leaf.set_meta("wide", leaf.scale.x * inward)
		leaf.set_meta("stays", true)
		leaf.scale.x *= inward
		world.entities.add_child(leaf)
		leaves.append(leaf)
		var size := Vector2(leaf.texture.get_size()) / Hd.PX
		var left := leaf.position.x if inward > 0.0 else leaf.position.x - size.x
		stops.append(Rect2(left, y - 9.0, size.x, 8.0))
		world.cover(leaf, Rect2(left, y - size.y, size.x, size.y))
	var pieces := []
	var count := int((y1 - y0) / STEP)
	for i in count:
		var piece := Sprite2D.new()
		piece.texture = load(CITY.root + "city_leaf_shut.png" if _city else ROOT + "wall_leaf_shut.png")
		piece.region_enabled = true
		piece.region_rect = Rect2(0, i * STEP * Hd.PX, piece.texture.get_width(), STEP * Hd.PX)
		piece.centered = false
		piece.offset = Vector2(-piece.texture.get_width() / 2.0, -(STEP + RAISED) * Hd.PX)
		piece.position = Vector2(x, minf(y0 + (i + 1) * STEP, y1 - 1.0))
		Hd.fit(piece)
		world.entities.add_child(piece)
		pieces.append(piece)
	_add(Rect2(x - THICK / 2.0, y0 - 10, THICK, y1 - y0 + 10), false, leaves, pieces, stops)


func _add(area: Rect2, front: bool, leaves: Array, pieces: Array, stops: Array) -> void:
	doorstops.append_array(stops)
	gates.append({"area": area, "front": front, "shut": false, "leaves": leaves, "pieces": pieces,
		"body": _body([area]), "open_body": _body(stops)})


func _body(rects: Array) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_mask = 0
	for r: Rect2 in rects:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = r.size
		shape.shape = box
		shape.position = r.get_center()
		body.add_child(shape)
	world.add_child(body)
	return body


func any_shut() -> bool:
	return gates.any(func(g: Dictionary) -> bool: return g.shut)


## Whether there is a shut gate between two places.
func parts(a: Vector2, b: Vector2) -> bool:
	return closing(TimeManager.minute_of_day) and world.village.has_point(a) != world.village.has_point(b)


## Nobody stands in the way of the doors.
func _is_clear(g: Dictionary) -> bool:
	var room: Rect2 = g.area.grow(16.0)
	if world.player != null and world.indoors == "" and room.has_point(world.player.position):
		return false
	if world.collectors != null and world.collectors.waits_at(g.area):
		return false  # the watch waits for the king's men, however late
	if TimeManager.minute_of_day >= LATEST or TimeManager.minute_of_day < OPEN:
		return true
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.room == "" and (room.has_point(n.position) or n.on_the_wrong_side()):
			return false
	return true


func _process(_delta: float) -> void:
	if gates.is_empty():
		return
	var now := TimeManager.minute_of_day
	if now != _minute:
		var was := _minute
		_minute = now
		if not closing(was) and closing(now):
			last_call.emit()
			if not night(now) and not _city:
				_call("closing")
			if not night(now):
				world.hud.show_area("The gates close soon", CITY.soon if _city else "The village gates close in an hour, at 6 PM.", _style())
		if not night(was) and night(now):
			if _city:
				_call("closing")
			world.hud.show_area("The gates are shut", CITY.shut if _city else "Evening. Sleep in your bed at home until morning.", _style())
		elif night(was) and not night(now):
			world.hud.show_area("The gates are open", CITY.open if _city else "Morning. The road is free again.", _style())
			_call("open")
		if night(now) and world.collectors != null:
			world.collectors.turn_in()
		if night(now) and (now >= LATEST or now < OPEN):
			for n in get_tree().get_nodes_in_group("npcs"):
				if n.on_the_wrong_side():
					n.be_home()
	for g in gates:
		if g.shut != night(now) and (g.shut or _is_clear(g)):
			_set_shut(g, not g.shut, world.near(g.area.get_center()))


## The watch shouts from the towers. One hears it in the village and near it.
func _call(line: String) -> void:
	var p: Vector2 = world.player.position
	if world.indoors == "" or line == "open":
		AudioManager.say_aloud(("val_gates_" if _city else "gate_") + line, p.distance_to(p.clamp(world.village.position, world.village.end)), false, 700.0)


func _set_shut(g: Dictionary, shut: bool, seen: bool) -> void:
	g.shut = shut
	g.body.collision_layer = Combat.LAYER_WORLD if shut else 0
	g.open_body.collision_layer = 0 if shut else Combat.LAYER_WORLD
	if g.has("move") and g.move.is_valid():
		g.move.kill()
	var time := SWING if seen else 0.0
	if seen and world.indoors == "" and g.area.get_center().distance_to(world.player.position) < 420.0:
		AudioManager.play_sfx(&"gate")
	var t: Tween = create_tween().set_parallel()
	t.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	g.move = t
	if g.front and _city:
		for leaf: Sprite2D in g.leaves:
			var wide: float = leaf.get_meta("wide")
			leaf.visible = true
			t.tween_property(leaf, "scale:x", wide if shut else wide * AJAR, time)
		if not shut:  # the drawing has them standing open
			t.chain().tween_callback(func() -> void:
				for leaf: Sprite2D in g.leaves:
					leaf.visible = false)
		return
	if g.front:
		for leaf: Sprite2D in g.leaves:
			t.tween_property(leaf, "scale:x", 1.0 if shut else AJAR, time)
		return
	for leaf: Sprite2D in g.leaves:
		leaf.visible = true
		t.tween_property(leaf, "scale:x", float(leaf.get_meta("wide")) * (0.06 if shut else 1.0), time)
	# the shut leaves reach from both towers to the middle
	var last: int = g.pieces.size() - 1
	for i in g.pieces.size():
		var from_end := float(mini(i, last - i)) / maxf(1.0, last / 2.0)
		var piece: Sprite2D = g.pieces[i]
		t.tween_callback(piece.set_visible.bind(shut)).set_delay(time * (from_end if shut else 1.0 - from_end))
	if shut:
		t.chain().tween_callback(func() -> void:
			for leaf: Sprite2D in g.leaves:
				leaf.visible = false)


## The hero has come to a shut gate.
func knock() -> void:
	var inside: bool = world.village.has_point(world.player.position)
	var danger := get_tree().get_nodes_in_group("enemies").any(func(e: Node2D) -> bool: return e.is_alive() and e.position.distance_to(world.player.position) < 230.0)
	if _city:
		world.hud.open_gate(CITY.inside if inside else CITY.danger if danger else CITY.outside, inside or not danger)
	elif inside:
		world.hud.open_gate("The gates stay shut from six in the evening until six in the morning. It is for your own good. There are things out there that only come after dark, and they know the way to our door. Go home and sleep in your bed. It will be morning before you know it.", false)
	elif danger:
		world.hud.open_gate("Something is moving close by, we can hear it from up here. This is no place to sit down. Deal with it, or lead it away, and then come back to us.", false)
	else:
		world.hud.open_gate("We gave the elder our word on it. But it looks quiet, and there is a dry spot under the lantern. Sit there with your back to the wall, and we will keep an eye on you until the gates open, at six in the morning.", true)


## The place at a shut gate where E asks to be let in.
class GateSpot:
	extends Node2D

	var gates: VillageGates
	var gate: Dictionary

	func _ready() -> void:
		add_to_group("interactable")

	func interact_position() -> Vector2:
		var p: Vector2 = gates.world.player.position
		return p.clamp(gate.area.position, gate.area.end)

	func interact_prompt() -> String:
		return "Gate"

	func can_interact() -> bool:
		return gate.shut and interact_position().distance_to(gates.world.player.position) < 26.0

	func interact(_w: Node) -> void:
		gates.knock()


## Whose banner tells of the gates.
func _style() -> String:
	return "valedorn" if _city else "greenfield"
