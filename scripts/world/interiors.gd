class_name Interiors
extends Node2D
## The inside of Ashbrook's eight kinds of house. The rooms sit far above the
## map: walking through a door moves the player there, and stepping into the
## gap in the bottom wall brings them back out. The rooms of Valedorn: CityRooms.

const ART := "res://assets/codex/"
const SIZE := Vector2(448, 288)
const NEAR := 2.0  # the camera, as outside
const NEAREST := 2.6
const SKILL_BAR := 72.0  # what it covers at the foot of the screen
const FLOOR_TOP := 108.0  # where the back wall meets the floor
const CASTLE := "res://assets/environments/kingdom/props/%s.png"
const ORIGIN := Vector2(0, -1200)
const SPACING := 800.0
const FLAT := ["rug_red", "rug_green", "pelt_rug"]
const PASSABLE := ["rug_red", "rug_green", "pelt_rug", "trophy_antlers", "wall_banner"]

## Each room: its title, its hearth light, and furniture as [name, x, base y].
const ROOMS := {
	"cottage": {"title": "Your family's home", "art": "home", "hearth": Vector2(228, 92), "fire": ["log_fire", 228, 95, 1.25], "items": [
		["rug_red", 224, 214], ["bed", 46, 184], ["cupboard", 124, 132], ["table", 340, 200], ["stool", 288, 206],
		["stool", 392, 206], ["cooking_pot", 288, 128], ["bucket", 160, 134], ["sacks", 420, 140], ["plant_pot", 424, 262],
		["bed_double", 58, 270], ["candle_stand", 196, 128]]},
	"lodge": {"title": "The hunter's lodge", "art": "lodge", "hearth": Vector2.ZERO, "items": [
		["pelt_rug", 224, 220], ["weapon_rack", 52, 140], ["workbench", 376, 142], ["table", 110, 222], ["chair", 56, 226],
		["bed", 412, 250], ["sacks", 34, 262], ["candle_stand", 120, 132], ["armor_stand", 304, 134], ["bucket", 158, 134]]},
	"hall": {"title": "The elder's hall", "art": "hall", "hearth": Vector2.ZERO, "items": [
		["elder_chair", 224, 134], ["long_table", 104, 204], ["long_table", 344, 204], ["chair", 86, 160], ["chair", 126, 160],
		["chair", 322, 160], ["chair", 362, 160], ["bookshelf", 44, 134], ["bookshelf", 404, 134], ["candle_stand", 168, 132],
		["candle_stand", 280, 132], ["map_table", 74, 268], ["plant_pot", 420, 266]]},
	"farmhouse": {"title": "The farmhouse", "art": "farmhouse", "hearth": Vector2(230, 74), "items": [
		["rug_green", 224, 220], ["table", 112, 208], ["stool", 60, 214], ["stool", 164, 214], ["bed_double", 392, 244],
		["cupboard", 134, 128], ["sacks", 40, 266], ["cooking_pot", 292, 130], ["bucket", 172, 132], ["wardrobe", 408, 140]]},
	"shop": {"title": "Tansy's shop", "art": "shop", "hearth": Vector2.ZERO, "items": [
		["rug_green", 224, 228], ["shop_counter", 224, 178], ["shop_shelf", 48, 148], ["shop_shelf", 400, 148],
		["sacks", 40, 262], ["sacks", 86, 270], ["plant_pot", 410, 262], ["candle_stand", 128, 130], ["candle_stand", 320, 130]]},
	"forge": {"title": "The smithy", "art": "forge", "hearth": Vector2(148, 86), "fire": ["forge_fire", 144, 93, 2.0], "items": [
		["workbench", 340, 158], ["quench_tub", 214, 146], ["weapon_rack", 410, 236], ["armor_stand", 34, 190],
		["armor_stand", 34, 250], ["sacks", 408, 274], ["bucket", 90, 134]]},
	"house_stone": {"title": "A stone cottage", "art": "house_stone", "hearth": Vector2(224, 80), "fire": ["log_fire", 225, 86, 1.0], "items": [
		["rug_red", 224, 214], ["bed", 46, 190], ["table", 344, 214], ["chair", 400, 222], ["loom", 370, 138],
		["cupboard", 134, 130], ["bucket", 290, 130], ["plant_pot", 34, 262]]},
	"house_tile": {"title": "A tiled cottage", "art": "house_tile", "hearth": Vector2.ZERO, "items": [
		["rug_green", 224, 210], ["bed_double", 60, 204], ["wardrobe", 172, 130], ["bookshelf", 296, 130],
		["table", 348, 220], ["stool", 296, 226], ["plant_pot", 414, 134], ["candle_stand", 34, 130]]},
}

## Where whoever lives there spends their time: the way they face, then the steps
## from the doormat to the spot.
const SEATS := {
	"cottage": ["right", Vector2(224, 160), Vector2(258, 152)],
	"lodge": ["up", Vector2(224, 190), Vector2(370, 164)],
	"hall": ["down", Vector2(224, 158)],
	"farmhouse": ["right", Vector2(224, 172), Vector2(264, 150)],
	"shop": ["down", Vector2(142, 214), Vector2(142, 148), Vector2(224, 148)],
	"forge": ["left", Vector2(224, 200), Vector2(262, 164)],
	"house_stone": ["up", Vector2(224, 172), Vector2(364, 158)],
	"house_tile": ["up", Vector2(224, 172), Vector2(296, 150)],
}

## Where a customer stands to buy, step by step from the doormat.
const COUNTERS := {
	"shop": [Vector2(200, 234), Vector2(188, 204)],
	"forge": [Vector2(224, 206), Vector2(232, 176)],
}

var world: Node
var plan := ROOMS
var _built := {}  # room key -> Rect2
var _floors := {}  # room key -> the Sprite2D of its painting
var _hall_of := {}  # room key -> the hallway it stands against (CityRooms.JOIN)
var _lights: Array[PointLight2D] = []


func build(w: Node, which := ROOMS) -> void:
	world = w
	plan = which
	var at := ORIGIN
	for key: String in plan:
		if _built.has(key):
			continue
		var ways: Array = plan[key].get("ways", [])
		if not ways.is_empty():
			at.x += SPACING
		_built[key] = Rect2(at, plan[key].get("size", SIZE))
		for i in mini(ways.size(), CityRooms.JOIN.size()):
			_built[ways[i]] = Rect2(at + CityRooms.JOIN[i], SIZE)
			_hall_of[ways[i]] = key
		at.x += SPACING * (2 if not ways.is_empty() else 1)
	for key: String in plan:
		_build_room(key, _built[key])


## All that lies open to one another with this room: a hallway and the rooms along it.
func together(key: String) -> Array:
	var hall: String = _hall_of.get(key, key)
	return [hall] + plan[hall].get("ways", []).slice(0, CityRooms.JOIN.size()) if plan.has(hall) else []


## Whether one simply walks from one room into the other.
func joined(one: String, other: String) -> bool:
	return one != other and together(one).has(other)


## Whether the door at the far end of the hallway is between them.
func through_door(one: String, other: String) -> bool:
	return joined(one, other) and together(one)[1] in [one, other]


## How near the camera comes. A room that stands alone fills the screen from its top
## down to the skill bar; in the castle, where rooms lie open to each other, it stays as outside.
func zoom(key: String) -> float:
	if not _stands_alone(key):
		return NEAR
	var view: Vector2 = world.get_viewport_rect().size
	var foot := 0.0 if InputManager.touch else SKILL_BAR
	return clampf(minf((view.y - foot) / (room(key).size.y + 4.0), view.x / (room(key).size.x + 60.0)), NEAR, NEAREST)


func _stands_alone(key: String) -> bool:
	return together(key).size() < 2 and room(key).size == SIZE


## What the camera shows of a room: all of it, in the middle of the screen, and of a
## hallway what is around the hero.
func frame(key: String) -> Rect2:
	var half: Vector2 = world.get_viewport_rect().size / zoom(key) / 2.0
	var r := room(key)
	if _stands_alone(key):
		var foot := 0.0 if InputManager.touch else SKILL_BAR / zoom(key)
		return Rect2(r.get_center() - half + Vector2(0, foot / 2.0), half * 2.0)
	r = r.grow(20.0)
	if plan[key].has("ways"):
		r = r.grow_side(SIDE_TOP, 30.0)
	if r.size.y > half.y * 2.0:
		half = half.max(r.size / 2.0)
	return Rect2(r.get_center() - half, half * 2.0)


## Where to walk next to get from `p` to a place in one of the rooms of this floor;
## to the way out for Vector2.INF.
func toward(key: String, p: Vector2, to: Vector2) -> Vector2:
	var hall: String = _hall_of.get(key, key)
	var corner := room(hall).position
	var goal := ""
	for k: String in together(key):
		if to != Vector2.INF and room(k).has_point(to):
			goal = k
	if goal == key:
		return to
	if key != hall:
		var i: int = plan[hall].ways.find(key)
		if i == 0:
			var mat := room(key).position + Vector2(SIZE.x / 2.0, SIZE.y - 24.0)
			return mat if absf(p.x - mat.x) > 14.0 else mat + Vector2(0, 28)
		return _across(p, corner, i, -1.0)
	if goal != "":
		var i: int = plan[hall].ways.find(goal)
		if i == 0:
			var step := corner + Vector2(CityRooms.HALL.x / 2.0, 134.0)
			return step if absf(p.x - step.x) > 8.0 else step - Vector2(0, 40)
		return _across(p, corner, i, 1.0)
	var size := room(key).size
	var out := room(key).position + Vector2(size.x / 2.0, size.y + 4.0)
	return out if absf(p.x - out.x) <= 14.0 else out - Vector2(0, 28)


## Where to walk next from here to a place in any room of the same building, by the stairs too.
func lead(key: String, p: Vector2, room_key: String, to: Vector2) -> Vector2:
	if room_key == key or room_key in together(key):
		return toward(key, p, to)
	var hall: String = _hall_of.get(key, key)
	var up: int = plan[hall].get("ways", []).find(_hall_of.get(room_key, room_key))
	if up < 0:
		return toward(key, p, Vector2.INF)
	return toward(key, p, room(hall).position + CityRooms.HALL_WAYS[up].get_center() + Vector2(0, 14))


## The room behind the front door of the building this room is in.
func building(key: String) -> String:
	key = _hall_of.get(key, key)
	return building(back(key)) if back(key) != "" else key


## Through a side opening, out of the hallway (`way` 1) or into it (-1): level with it first.
func _across(p: Vector2, corner: Vector2, i: int, way: float) -> Vector2:
	var side := -1.0 if i % 2 == 1 else 1.0
	var gap: Vector2 = CityRooms.OPENINGS[(i - 1) / 2]
	var middle := corner + Vector2(0.0 if side < 0.0 else CityRooms.HALL.x, (gap.x + gap.y) / 2.0)
	if absf(p.y - middle.y) > 5.0 and (p.x - middle.x) * side * way < -14.0:
		return middle - Vector2(side * way * 34.0, 0)
	return middle + Vector2(side * way * 30.0, 0)


func room(key: String) -> Rect2:
	return _built.get(key, Rect2())


func title(key: String) -> String:
	return str(plan[key].title)


## Where the player appears on coming in, or on coming back from the room `from`.
func entrance(key: String, from := "") -> Vector2:
	var r := room(key)
	var ways: Array = plan[key].get("ways", [])
	if ways.has(from):
		return r.position + CityRooms.HALL_BACK[ways.find(from)]
	return r.position + Vector2(r.size.x / 2.0, r.size.y - 22.0)


## True once the player has stepped into the doorway.
func at_exit(key: String, p: Vector2) -> bool:
	var at := p - room(key).position
	var size := room(key).size
	return at.y > size.y - 9.0 and absf(at.x - size.x / 2.0) < 34.0


## Where the player is walking to from here: another room, "out", or "" while they stay.
func way_on(key: String, p: Vector2) -> String:
	if _hall_of.has(key) and not through_door(key, _hall_of[key]):
		return _hall_of[key] if room(_hall_of[key]).grow(-4.0).has_point(p) else ""
	if at_exit(key, p):
		return plan[key].get("back", "out")
	var ways: Array = plan[key].get("ways", [])
	for i in ways.size():
		if i in range(1, CityRooms.JOIN.size()):
			if room(ways[i]).grow(-4.0).has_point(p):
				return ways[i]
			continue
		if CityRooms.HALL_WAYS[i].has_point(p - room(key).position):
			return ways[i]
	return ""


## The next room on the way out of the building, "" where the door leads outside.
func back(key: String) -> String:
	return plan[key].get("back", "")


func picture(key: String) -> String:
	return plan[key].get("picture", "room_" + plan[key].art)


## Keeps the paintings that can be seen from the room the player is in, and only
## those: together they take more memory than a phone likes to give.
func show_room(key: String) -> void:
	var seen := together(key)
	for k: String in _floors:
		var had: bool = _floors[k].texture != null
		_floors[k].texture = load(ART + "interiors/%s.png" % picture(k)) if k in seen else null
		if had != (_floors[k].texture != null):
			for patch in _floors[k].get_children():
				patch.queue_redraw()
		_floors[k].visible = k in seen


func _build_room(key: String, rect: Rect2) -> void:
	var def: Dictionary = plan[key]
	var size := rect.size
	var top := float(def.get("top", FLOOR_TOP))
	var dark := ColorRect.new()  # hides the grass and sky beyond the walls
	dark.color = Color(0.035, 0.032, 0.04)
	dark.position = rect.position - Vector2(360, 260)
	dark.size = rect.size + Vector2(720, 520)
	dark.z_index = -12
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	var floor_art := Sprite2D.new()
	_floors[key] = floor_art
	floor_art.centered = false
	floor_art.position = rect.position
	floor_art.z_index = -11
	Hd.fit(floor_art)
	add_child(floor_art)
	StillLife.paint(floor_art, picture(key), world.glow_texture())

	var walls := StaticBody2D.new()
	walls.collision_layer = Combat.LAYER_WORLD
	add_child(walls)
	var gap := 30.0
	var sides := [Rect2(0, -32, size.x, top + 32), Rect2(-32, 0, 40, size.y), Rect2(size.x - 8, 0, 40, size.y)]
	sides += [Rect2(0, size.y - 8, size.x / 2.0 - gap, 40), Rect2(size.x / 2.0 + gap, size.y - 8, size.x / 2.0 - gap, 40),
			Rect2(size.x / 2.0 - gap, size.y + 6, gap * 2.0, 24)]
	var at_side: int = plan[_hall_of[key]].ways.find(key) if _hall_of.has(key) else 0
	if def.has("ways"):  # with openings
		sides = sides.slice(3) + [Rect2(0, 8, 26, top - 8), Rect2(70, 8, 48, top - 8), Rect2(202, 8, 48, top - 8), Rect2(294, 8, 26, top - 8), Rect2(0, 8, size.x, 52)]
		for x: float in [0.0, size.x - 13.0]:
			sides.append_array(_beside(Rect2(x, 0, 13, size.y), CityRooms.OPENINGS))
		_furnish_hall(key, rect.position)
	elif at_side > 0:  # against a hallway: open to it, and without a door of its own
		var y: float = CityRooms.JOIN[at_side].y
		var opening: Vector2 = CityRooms.OPENINGS[(at_side - 1) / 2] - Vector2(y, y)
		var left := at_side % 2 == 1  # of the hallway
		sides = [Rect2(0, -4, size.x, top + 4), Rect2(0, size.y - 8, size.x, 12), Rect2(-32 if left else size.x - 8, 0, 40, size.y)]
		sides.append_array(_beside(Rect2(size.x - 8 if left else 0.0, 0, 8, size.y), [opening]))
		_shut(floor_art)
	for r: Rect2 in sides:
		_solid(walls, Rect2(rect.position + r.position, r.size))

	for item in def["items"]:
		var name: String = item[0]
		var base := rect.position + Vector2(item[1], item[2])
		var s := Sprite2D.new()
		s.texture = load(ART + "furniture/%s.png" % name)
		var w := float(s.texture.get_width()) / Hd.PX
		var h := float(s.texture.get_height()) / Hd.PX
		s.centered = false
		s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
		s.position = base
		Hd.fit(s)
		var hangs: bool = item.size() > 3  # on the wall
		if name in FLAT or hangs:
			s.z_index = -10
			add_child(s)
		else:
			var shadow := Fx.shadow(w / 30.0 * Hd.PX)
			shadow.position = Vector2(2, -2) * Hd.PX
			shadow.show_behind_parent = true
			s.add_child(shadow)
			world.entities.add_child(s)
		StillLife.bring(s, name, int(base.x), world.glow_texture())
		if not name in PASSABLE and not hangs:
			_solid(walls, Rect2(base + Vector2(-w / 2.0 + 3, -minf(h, 22.0)), Vector2(w - 6, minf(h, 22.0) - 3)))

	if def.has("fire"):  # burns over the painted one
		var holder := Node2D.new()
		holder.position = rect.position + Vector2(def.fire[1], def.fire[2])
		holder.scale = Vector2.ONE * float(def.fire[3]) / Hd.PX
		holder.z_index = -10
		add_child(holder)
		var flame := HouseLife.strip(holder, def.fire[0], 16, Vector2.ZERO, 12.0, int(def.fire[1]))
		flame.offset = Vector2(0, -flame.sprite_frames.get_frame_texture(&"default", 0).get_height() / 2.0)
		var lit := CanvasItemMaterial.new()
		lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		flame.material = lit
	if def.hearth != Vector2.ZERO:
		var light := PointLight2D.new()
		light.texture = _glow()
		light.texture_scale = 1.6
		light.energy = 0.45
		light.position = rect.position + def.hearth
		add_child(light)
		_lights.append(light)


## A wall with gaps in it, each from y to y.
func _beside(wall: Rect2, gaps: Array) -> Array:
	var out := []
	var y := 0.0
	for g: Vector2 in gaps:
		out.append(Rect2(wall.position.x, y, wall.size.x, g.x - y))
		y = g.y
	out.append(Rect2(wall.position.x, y, wall.size.x, wall.size.y - y))
	return out


## The doors at the far end of a hallway, the room one sees through the middle one,
## and the carpets that run through its sides.
func _furnish_hall(key: String, corner: Vector2) -> void:
	var kind := "_upper" if key == "upstairs" else ""
	_lay("castle_view" + kind, corner + Vector2(114, 40))
	for d: Array in [["castle_door" + kind, 114.0, 40.0, 160.0], ["castle_stair_door" + kind, 27.0, 51.0, 49.0], ["castle_stair_door" + kind, 249.5, 51.0, 271.0]]:
		add_child(CastleDoor.create(world, load(CASTLE % d[0]), corner + Vector2(d[1], d[2]), corner + Vector2(d[3], 116)))
	for gap: Vector2 in CityRooms.OPENINGS:
		var y := (gap.x + gap.y) / 2.0 - 18.5  # the picture is one piece with the carpet painted in the hallway
		_lay("castle_way" + kind, corner + Vector2(-29, y))
		_lay("castle_way" + kind, corner + Vector2(CityRooms.HALL.x - 21.0, y)).flip_h = true


func _lay(picture_name: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(CASTLE % picture_name)
	s.centered = false
	s.position = at
	s.z_index = -10
	Hd.fit(s)
	add_child(s)
	return s


## Closes the painted gap in the bottom wall with the wall and floor beside it.
func _shut(floor_art: Sprite2D) -> void:
	var patch := FloorPatch.new()
	patch.of = floor_art
	patch.show_behind_parent = false
	floor_art.add_child(patch)


class FloorPatch extends Node2D:
	const GAP := Rect2(808, 1100, 180, 52)
	var of: Sprite2D

	func _draw() -> void:
		if of.texture != null:
			draw_texture_rect_region(of.texture, GAP, Rect2(GAP.position + Vector2(GAP.size.x + 12, 0), GAP.size))


func _solid(body: StaticBody2D, r: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = r.size
	shape.shape = box
	shape.position = r.get_center()
	body.add_child(shape)


func _glow() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.62, 0.3, 1))
	g.set_color(1, Color(1.0, 0.62, 0.3, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in _lights.size():
		_lights[i].energy = 0.45 + sin(t * 9.0 + i) * 0.05 + sin(t * 23.0 + i * 2.0) * 0.04
