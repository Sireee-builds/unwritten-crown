class_name StillLife
extends RefCounted
## What moves on the things of the map, on furniture and on painted walls: sails and the
## water wheel turn, flames burn, stew boils, crystals glint, leaves lean in the wind.
## All of it hangs on the thing's own picture. Places are in dots of that picture.
## Pictures: tools/make_still_life.py.

## How far the top leans, in dots (four to a step).
const LEANS := {"oak_0": 4.0, "oak_1": 4.0, "oak_2": 4.0, "oak_olive": 4.0, "autumn_oak": 4.0, "pine_0": 4.0, "pine_1": 4.0, "pine_2": 4.0, "snow_pine": 3.0,
	"willow": 6.0, "great_oak": 4.0, "swamp_tree": 4.0, "bush": 4.0, "bush_berry": 4.0, "hedge": 2.0, "reeds": 8.0, "ferns": 5.0, "foxgloves": 6.0, "sunflowers": 6.0,
	"swamp_flower": 5.0, "tuft": 4.0, "tuft_b": 4.0, "blooms_0": 3.0, "blooms_1": 3.0, "blooms_2": 3.0, "blooms_3": 3.0}
const PROPS := "res://assets/environments/"
## [strip, frames, a second, where [x, y, size], how far down its foot is]
const FLAMES := {
	"camp_gate": [["bowl_flame", 12, 11.0, [[143, 300, 1.5], [571, 300, 1.5]], 0.94]],
	"camp_great_hut": [["bowl_flame", 12, 11.0, [[74, 380, 1.45], [719, 380, 1.45]], 0.94]],
	"altar": [["candle_flame", 8, 9.0, [[222, 92, 1.1], [129, 109, 0.9]], 1.0]],
	"shrine": [["candle_flame", 8, 9.0, [[57, 151, 0.8], [71, 154, 0.8]], 1.0]],
	"flame_throne": [["bowl_flame", 12, 11.0, [[127, 366, 2.0], [349, 366, 2.0]], 0.94]],
	"candle_stand": [["candle_flame", 8, 9.0, [[32, 16, 1.0]], 1.0]],
	"chapel_altar": [["candle_flame", 8, 9.0, [[77, 21, 1.35], [305, 21, 1.35], [42, 84, 1.25], [342, 85, 1.25]], 1.0]],
	"cooking_pot": [["stew_boil", 8, 6.0, [[64, 0, 1.0]], 0.0]],
	"alchemy_table": [["alchemy_boil", 8, 7.0, [[200, 0, 1.0]], 0.0]],
	"stall": [["candle_flame", 8, 9.0, [[270, 230, 0.8], [290, 221, 0.8], [279, 254, 0.8], [299, 251, 0.8]], 1.0]],
}
const STEAM := {"cook_pot": Vector2(69, 92), "cooking_pot": Vector2(64, 24)}
## Eyes that glow: where, and how wide the light.
const EYES := {"orc_totem": [Vector2(66, 150), Vector2(126, 150)], "totem": [Vector2(53, 55), Vector2(75, 55), Vector2(53, 106), Vector2(76, 106)]}

## The painted walls, by painting.
const WALL_FLAMES := {
	"room_cells": [["bowl_flame", 12, 11.0, [[353, 205, 1.9], [1439, 205, 1.9]], 0.94]],
	"room_guild": [["bowl_flame", 12, 11.0, [[687, 197, 1.8], [1110, 197, 1.8]], 0.94]],
	"room_shop": [["bowl_flame", 12, 11.0, [[224, 178, 2.0], [1568, 178, 2.0]], 0.94]],
	"room_treasury": [["bowl_flame", 12, 11.0, [[535, 203, 2.1], [1260, 203, 2.1]], 0.94]],
	"room_farmhouse": [["bowl_flame", 12, 11.0, [[850, 384, 0.9], [890, 388, 0.8], [930, 388, 0.8], [972, 384, 0.9]], 0.94]],
	"room_dining": [["candle_flame", 8, 9.0, [[262, 523, 1.4], [285, 489, 1.3], [310, 536, 1.4], [405, 538, 1.4], [432, 489, 1.3], [450, 522, 1.4], [334, 501, 0.9], [385, 501, 0.9],
		[1344, 523, 1.4], [1365, 489, 1.3], [1391, 536, 1.4], [1485, 538, 1.4], [1512, 489, 1.3], [1532, 522, 1.4], [1415, 501, 0.9], [1465, 501, 0.9]], 1.0]],
}
## Six windows full of candles: the middle of each, and the three flames on each of its boards.
const CANDLE_WINDOWS := [403, 500, 598, 1198, 1295, 1391]
const CANDLE_BOARDS := [[-14, 193, 0.8], [0, 183, 1.0], [13, 192, 0.8], [-14, 263, 0.8], [0, 254, 1.0], [14, 263, 0.8], [-14, 323, 0.8], [0, 313, 1.0], [14, 322, 0.8]]
const BLUE_CANDLES := [75, 404, 699, 1097, 1391, 1718]
## Banners painted on the walls.
const CLOTHS := {
	"room_dining": [Rect2(476, 104, 152, 258), Rect2(1170, 104, 152, 258)], "room_hall": [Rect2(476, 104, 152, 258), Rect2(1170, 104, 152, 258)],
	"room_throne": [Rect2(484, 104, 152, 258), Rect2(1180, 104, 152, 258)], "room_royal_bed": [Rect2(484, 104, 158, 258), Rect2(1174, 104, 156, 258)],
	"room_tavern": [Rect2(502, 100, 120, 140), Rect2(1194, 100, 128, 140)], "room_shop": [Rect2(70, 96, 88, 190), Rect2(1638, 96, 88, 190)],
	"room_lodge": [Rect2(580, 84, 98, 240), Rect2(1118, 84, 96, 240)]}
## Where something glows in the painting: the stove, the lanterns.
const GLOWS := {"room_barracks": [[900, 367, 150]], "castle_hall": [[110, 652, 190], [1170, 652, 190]], "castle_hall_upper": [[110, 652, 190], [1170, 652, 190]]}

static var _winds := {}
static var _flickers := {}
static var _glints := {}
static var _cloth: ShaderMaterial


## `s` stands in the world already; `begin` keeps neighbours from moving as one.
static func bring(s: Sprite2D, name: String, begin: int, glow: Texture2D) -> void:
	if LEANS.has(name):
		s.material = _wind(LEANS[name])
		return
	for f: Array in FLAMES.get(name, []):
		s.add_child(_row(f, s))
	if STEAM.has(name):
		var steam := HouseLife.strip(s, "chimney_smoke", 24, HouseLife._on(s, STEAM[name]), 8.0, begin * 5)
		steam.offset = Vector2(52, -110)
		steam.scale = Vector2.ONE * 0.42
		steam.modulate = Color(1.0, 1.0, 1.0, 0.5)
	for at: Vector2 in EYES.get(name, []):
		for size: float in [15.0, 44.0]:
			shine(s, HouseLife._on(s, at), size, Color(1.0, 0.75, 0.35, 0.95) if size < 20.0 else Color(1.0, 0.2, 0.05, 0.6), glow, 0.22, 0.75)
	match name:
		"windmill":
			_turning(s, "greenfield/props/windmill_sails", Vector2(317, 306), 1.0, 16.0, begin, PI / 4.0)
		"watermill":
			_turning(s, "kingdom/props/watermill_wheel", Vector2(537, 512), 0.95, -11.0, 0, 0.0)
			var post := Sprite2D.new()
			post.texture = load(PROPS + "kingdom/props/watermill_post.png")
			_as(post, s)
			s.add_child(post)
		"flame_throne":
			_overlay(s, 1, Color(1.0, 0.45, 0.1))
			var fire := FlameRow.create("environments/kingdom/flow/flames", 16, 12.0, [], 0.94).lit()
			for f: Array in [[240, 150, 1.5], [135, 235, 1.35], [345, 235, 1.35]]:
				var at := HouseLife._on(s, Vector2(f[0], f[1]))
				fire.spots.append([at.x, at.y, f[2]])
			fire.show_behind_parent = true
			s.add_child(fire)
		"crystals", "crystal_node":
			_overlay(s, 0, Color(0.95, 0.92, 1.0))
		"rune_circle":
			_overlay(s, 2, Color(0.35, 0.75, 1.0))
		"lamp":
			shine(s, HouseLife._on(s, Vector2(40, 60)), 120.0, Color(1.0, 0.72, 0.35, 0.42), glow, 1.0, 0.45)
		"goblin_banner", "wall_banner":
			s.material = _hanging()


## What moves on the painting of a room. `room` is the painting, dots of it are its dots.
static func paint(room: Sprite2D, picture: String, glow: Texture2D) -> void:
	for f: Array in WALL_FLAMES.get(picture, []):
		room.add_child(_row(f, room))
	if picture == "room_chapel":
		var candles := FlameRow.create("candle_flame", 8, 9.0, []).lit()
		for x: int in CANDLE_WINDOWS:
			for b: Array in CANDLE_BOARDS:
				candles.spots.append([x + b[0], b[1] + 1, b[2]])
		room.add_child(candles)
	elif picture == "room_books":
		var blue := FlameRow.create("candle_flame_blue", 8, 9.0, []).lit()
		for x: int in BLUE_CANDLES:
			blue.spots.append_array([[x - 22, 190, 1.2], [x, 181, 1.3], [x + 22, 190, 1.2]])
		room.add_child(blue)
	elif picture == "room_farmhouse":
		var steam := HouseLife.strip(room, "chimney_smoke", 24, Vector2(930, 290), 8.0)
		steam.offset = Vector2(52, -110)
		steam.scale = Vector2.ONE * 0.45
		steam.modulate = Color(1, 1, 1, 0.4)
	for g: Array in GLOWS.get(picture, []):
		shine(room, Vector2(g[0], g[1]), g[2], Color(1.0, 0.6, 0.25, 0.42), glow, 0.8, 0.6)
	for r: Rect2 in CLOTHS.get(picture, []):
		var cloth := Cloth.new()
		cloth.of = room
		cloth.part = r
		room.add_child(cloth)


## A round light that trembles. A low speed makes it breathe.
static func shine(on: Node2D, at: Vector2, size: float, color: Color, glow: Texture2D, speed: float, depth: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = glow
	s.position = at
	s.scale = Vector2.ONE * size / glow.get_width()
	s.modulate = color
	var key := "%s %s" % [speed, depth]
	if not _flickers.has(key):
		_flickers[key] = _shader("flicker", {"speed": speed, "depth": depth})
	s.material = _flickers[key]
	on.add_child(s)
	return s


static func _shader(file: String, with: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/%s.gdshader" % file)
	for k: String in with:
		m.set_shader_parameter(k, with[k])
	return m


static func _wind(lean: float) -> ShaderMaterial:
	if not _winds.has(lean):
		_winds[lean] = _shader("wind", {"lean": lean})
	return _winds[lean]


static func _hanging() -> ShaderMaterial:
	if _cloth == null:
		_cloth = _shader("ribbons", {"knot": 0.25, "swing": 7.0})
	return _cloth


static func _row(f: Array, on: Sprite2D) -> FlameRow:
	var spots: Array = f[3].map(func(p: Array) -> Array:
		var at := HouseLife._on(on, Vector2(p[0], p[1]))
		return [at.x, at.y, p[2]])
	var row := FlameRow.create(f[0], f[1], f[2], spots, f[4])
	return row.lit() if f[0].contains("flame") else row


static func _as(s: Sprite2D, like: Sprite2D) -> void:
	s.centered = false
	s.offset = like.offset
	s.flip_h = like.flip_h
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _overlay(s: Sprite2D, kind: int, light: Color) -> void:
	if not _glints.has(kind):
		_glints[kind] = _shader("glint", {"kind": kind, "light": light})
	var over := Sprite2D.new()
	over.texture = s.texture
	_as(over, s)
	over.material = _glints[kind]
	s.add_child(over)


## Turns round its middle once in so many seconds.
static func _turning(s: Sprite2D, file: String, hub: Vector2, size: float, seconds: float, begin: int, from: float) -> void:
	var wheel := Sprite2D.new()
	wheel.name = "Turning"
	wheel.texture = load(PROPS + file + ".png")
	wheel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wheel.position = HouseLife._on(s, hub)
	wheel.scale = Vector2.ONE * size
	wheel.rotation = from + begin * 0.37
	s.add_child(wheel)
	var t := wheel.create_tween().set_loops()
	t.tween_property(wheel, "rotation", TAU * signf(seconds), absf(seconds)).as_relative()


## A banner of the painting, drawn again with its folds moving.
class Cloth extends Node2D:
	var of: Sprite2D
	var part: Rect2

	func _draw() -> void:
		if of.texture == null:
			return
		var whole := Vector2(of.texture.get_size())
		if material == null:
			material = StillLife._shader("ripple", {"part": Vector4(part.position.x / whole.x, part.position.y / whole.y, part.size.x / whole.x, part.size.y / whole.y)})
		draw_texture_rect_region(of.texture, part, part)
