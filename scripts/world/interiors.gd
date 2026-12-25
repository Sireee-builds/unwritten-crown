class_name Interiors
extends Node2D
## The inside of Ashbrook's eight kinds of house. The rooms sit far above the
## map: walking through a door moves the player there, and stepping into the
## gap in the bottom wall brings them back out. The rooms of Valedorn: CityRooms.

const ART := "res://assets/codex/"
const SIZE := Vector2(448, 288)
const FLOOR_TOP := 108.0  # where the back wall meets the floor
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
	"house_stone": {"title": "A stone cottage", "art": "house_stone", "hearth": Vector2(224, 80), "items": [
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
var _lights: Array[PointLight2D] = []


func build(w: Node, which := ROOMS) -> void:
	world = w
	plan = which
	var index := 0
	for key in plan:
		var at := ORIGIN + Vector2(index * SPACING, 0)
		_build_room(key, Rect2(at, plan[key].get("size", SIZE)))
		index += 1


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
	if at_exit(key, p):
		return plan[key].get("back", "out")
	var ways: Array = plan[key].get("ways", [])
	for i in ways.size():
		if CityRooms.HALL_WAYS[i].has_point(p - room(key).position):
			return ways[i]
	return ""


## The next room on the way out of the building, "" where the door leads outside.
func back(key: String) -> String:
	return plan[key].get("back", "")


func picture(key: String) -> String:
	return plan[key].get("picture", "room_" + plan[key].art)


## Keeps the painting of the room the player is in, and only that one: together
## they take more memory than a phone likes to give.
func show_room(key: String) -> void:
	for k: String in _floors:
		_floors[k].texture = load(ART + "interiors/%s.png" % picture(k)) if k == key else null


func _build_room(key: String, rect: Rect2) -> void:
	_built[key] = rect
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

	var walls := StaticBody2D.new()
	walls.collision_layer = Combat.LAYER_WORLD
	add_child(walls)
	var gap := 30.0
	var sides := [Rect2(0, -32, size.x, top + 32), Rect2(-32, 0, 40, size.y), Rect2(size.x - 8, 0, 40, size.y)]
	if def.has("ways"):  # with openings
		sides = [Rect2(0, -32, 26, top + 32), Rect2(70, -32, 48, top + 32), Rect2(202, -32, 48, top + 32), Rect2(294, -32, 26, top + 32), Rect2(0, -32, size.x, 92)]
		for x: float in [-32.0, size.x - 13.0]:
			sides.append_array([Rect2(x, 0, 45, 262), Rect2(x, 293, 45, 170), Rect2(x, 494, 45, size.y - 494)])
		sides.append_array([Rect2(-40, 240, 24, 280), Rect2(size.x + 16, 240, 24, 280)])
	for r in sides + [Rect2(0, size.y - 8, size.x / 2.0 - gap, 40), Rect2(size.x / 2.0 + gap, size.y - 8, size.x / 2.0 - gap, 40),
			Rect2(size.x / 2.0 - gap, size.y + 6, gap * 2.0, 24)]:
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
