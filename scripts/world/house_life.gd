class_name HouseLife
extends RefCounted
## What moves on a house: the smoke of its chimneys, and the fires and the hammer of
## the great forge. All of it hangs on the house's own picture, so it fades with it.
## Strips: tools/make_house_life.py.

## Mouths of the chimneys, in pixels of each picture, and how thick the smoke is.
const CHIMNEYS := {
	"cottage": [[92, 8, 0.8]], "lodge": [[86, 10, 0.8]], "farmhouse": [[96, 10, 0.8]], "shop": [[112, 8, 0.7]],
	"house_stone": [[86, 10, 0.8]], "house_tile": [[100, 10, 0.8]], "forge": [[392, 74, 1.0]],
	"own_house_2": [[44, 6, 0.8]], "own_house_3": [[44, 6, 0.8]], "potion_shop": [[490, 50, 0.8]], "robe_maker": [[86, 8, 0.8]], "spellbook_shop": [[438, 90, 0.7]], "city_house_blue": [[74, 8, 0.8]],
	"city_house_red": [[444, 8, 0.75]], "town_house_red": [[48, 8, 0.7]], "town_house_small": [[292, 56, 0.75]], "watermill": [[106, 8, 0.8]],
	"tavern": [[112, 8, 0.85]], "witch_hut": [[150, 70, 0.8]], "great_forge": [[236, 124, 1.0], [538, 124, 1.0]]}

static var _strips := {}


static func bring(house: Sprite2D, name: String, begin: int, glow: Texture2D) -> void:
	for c: Array in CHIMNEYS.get(name, []):
		var s := strip(house, "chimney_smoke", 24, _on(house, Vector2(c[0], c[1])), 9.0, begin * 7 + int(c[0]))
		s.offset = Vector2(52, -110)  # its foot is in the chimney
		s.scale = Vector2.ONE * float(c[2]) * 1.3
		s.modulate = Color(1, 1, 1, 0.92)
	if name == "great_forge":
		var life := ForgeLife.new()
		life.glow = glow
		house.add_child(life)
	StillLife.bring(house, name, begin, glow)


## A point of the picture, for something that hangs on it.
static func _on(house: Sprite2D, at: Vector2) -> Vector2:
	if house.flip_h:
		at.x = float(house.texture.get_width()) / house.hframes - at.x
	return house.offset + at


static func strip(on: Node, fx: String, frames: int, at: Vector2, fps: float, begin := 0) -> AnimatedSprite2D:
	if not _strips.has(fx):
		var sheet: Texture2D = load("res://assets/fx/%s.png" % fx)
		var set := SpriteFrames.new()
		var wide := float(sheet.get_width()) / frames
		for i in frames:
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(i * wide, 0, wide, sheet.get_height())
			set.add_frame(&"default", cell)
		set.set_animation_speed(&"default", fps)
		_strips[fx] = set
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _strips[fx]
	s.position = at
	on.add_child(s)
	s.play(&"default")
	s.frame = begin % frames
	return s
