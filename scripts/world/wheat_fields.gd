class_name WheatFields
extends Node
## The wheat of a map: every field in `map.wheat` is planted in rows that stand
## among the people, so one walks through it. Only the fields near the camera
## are there. The rows are drawn by tools/make_wheat.py. A field is written as left,
## top, right, bottom and, if it has a scarecrow, where that one stands.

const SHEET := "res://assets/environments/greenfield/props/wheat_rows.png"
const LONG: Array[float] = [272.0, 272.0, 272.0, 224.0, 224.0, 160.0, 160.0]  # as in the tool
const EDGE := 10.0
const TALL := 42.0
const STEP := 15.0  # from one row to the next
const WALKERS := 10

var world: Node2D

var _fields := {}  # number in map.wheat: its rows
var _paint: ShaderMaterial  # wind only
var _bent: ShaderMaterial  # and people: for the rows beside them
var _sheet: Texture2D
var _wait := 0.0


static func create(at: Node2D) -> WheatFields:
	var w := WheatFields.new()
	w.name = "Wheat"
	w.world = at
	w.process_mode = Node.PROCESS_MODE_ALWAYS
	w._sheet = load(SHEET)
	w._paint = ShaderMaterial.new()
	w._paint.shader = load("res://scripts/world/wheat.gdshader")
	w._paint.set_shader_parameter("rows", float(LONG.size()))
	w._paint.set_shader_parameter("sheet", Vector2(272.0 + 2.0 * EDGE, TALL * LONG.size()))
	w._bent = w._paint.duplicate()
	return w


func standing() -> int:
	return _fields.size()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.4
		_look()
	if not _fields.is_empty():
		_part()


func _look() -> void:
	var view := Rect2(_eye(), Vector2.ZERO).grow_individual(620.0, 440.0, 620.0, 480.0)
	var list: Array = world.map.get("wheat", [])
	for i in list.size():
		var f := Rect2(list[i][0], list[i][1], list[i][2] - list[i][0], list[i][3] - list[i][1])
		if f.intersects(view):
			if not _fields.has(i):
				_fields[i] = _plant(f, i)
		elif _fields.has(i) and not f.intersects(view.grow(200.0)):
			for row: Sprite2D in _fields[i]:
				row.queue_free()
			_fields.erase(i)


func _eye() -> Vector2:
	var cam := get_viewport().get_camera_2d()
	return cam.get_screen_center_position() if cam else Vector2.ZERO


func _plant(f: Rect2, number: int) -> Array[Sprite2D]:
	var rng := RandomNumberGenerator.new()
	rng.seed = number + 5
	var out: Array[Sprite2D] = []
	var y := f.position.y + 14.0
	var last := -1
	while y <= f.end.y + 1.0:
		var wide := f.size.x - rng.randf_range(2.0, 10.0)
		var fits: Array[int] = []
		for i in LONG.size():
			if i != last and absf(wide / LONG[i] - 1.0) < 0.19:
				fits.append(i)
		last = fits[rng.randi() % fits.size()]
		var s := Sprite2D.new()
		s.texture = _sheet
		s.region_enabled = true
		s.region_rect = Rect2(0.0, last * TALL * Hd.PX, (LONG[last] + 2.0 * EDGE) * Hd.PX, TALL * Hd.PX)
		s.region_filter_clip_enabled = true
		s.centered = false
		s.offset = Vector2(-s.region_rect.size.x / 2.0, -s.region_rect.size.y + 4.0)
		s.material = _paint
		Hd.fit(s)
		s.scale.x *= wide / LONG[last]
		s.position = Vector2(f.get_center().x + rng.randf_range(-3.0, 3.0), y)
		world.entities.add_child(s)
		out.append(s)
		y += STEP
	return out


## Tells the wheat who is standing in it: the hero, monsters, villagers.
func _part() -> void:
	var who: Array[Vector3] = []
	var eye := _eye()
	for i: int in _fields:
		var w: Array = world.map.wheat[i]
		if w.size() > 4 and who.size() < 4:
			who.append(Vector3(w[4], w[5], 21.0))
	for group: StringName in [&"player", &"enemies", &"npcs", &"gather", &"chests", &"soldiers", &"allies"]:
		for n: Node in get_tree().get_nodes_in_group(group):
			var at := n as Node2D
			if at == null or who.size() >= WALKERS or absf(at.global_position.x - eye.x) > 360.0 or absf(at.global_position.y - eye.y) > 240.0:
				continue
			for i: int in _fields:
				var f: Array = world.map.wheat[i]
				if Rect2(f[0], f[1], f[2] - f[0], f[3] - f[1]).grow(26.0).has_point(at.global_position):
					who.append(Vector3(at.global_position.x, at.global_position.y, 26.0))
					break
	for i: int in _fields:
		for row: Sprite2D in _fields[i]:
			var near := who.any(func(w: Vector3) -> bool: return absf(row.position.y - w.y - 5.0) < 26.0 and absf(row.position.x - w.x) < 180.0)
			row.material = _bent if near else _paint
	_bent.set_shader_parameter("count", who.size())
	who.resize(WALKERS)
	_bent.set_shader_parameter("walkers", who)
