class_name Dancer
extends AnimatedSprite2D
## Somebody who dances at a festival, or two people of Ashbrook who dance with each
## other (pair_a to pair_c): on the spot, or round and round the middle of the
## square. The pictures are assets/environments/festivals/dance_*.png, 16 to a dance.

const FRAMES := 16
const DOTS := CharacterRig.FOLK_DOTS
const PAIR_DOTS := 2.0  # the villagers are drawn a little coarser
const BELOW := 6.0  # rows of the picture under the feet
const ROUND := 15.0  # seconds for one time round

static var _dances := {}

var ring := Rect2()  # middle and half width and height of the way round; none: on the spot
var turn := 0.0  # where on it, 0 to 1
var side_on := false  # drawn from the side, facing right


static func invite(world: Node, who: String, at: Vector2, circle := Rect2(), start := 0.0) -> Dancer:
	if not _dances.has(who):
		var sheet: Texture2D = load(Festival.ART % ("dance_" + who))
		var frames := SpriteFrames.new()
		var wide := sheet.get_width() / FRAMES
		for i in FRAMES:
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(i * wide, 0, wide, sheet.get_height())
			frames.add_frame(&"default", cell)
		_dances[who] = frames
	var d := Dancer.new()
	d.sprite_frames = _dances[who]
	d.side_on = who == "coat"
	d.ring = circle
	d.turn = start
	d.position = at
	var dots := PAIR_DOTS if who.begins_with("pair") else DOTS
	Hd.fit(d, dots)
	d.offset = Vector2(0, BELOW - d.sprite_frames.get_frame_texture(&"default", 0).get_height() / 2.0)
	d.speed_scale = randf_range(1.9, 2.1)
	d.play(&"default")
	d.frame = randi() % FRAMES
	var shade := Sprite2D.new()
	shade.texture = world.glow_texture()
	shade.modulate = Color(0.02, 0.03, 0.02, 0.5)
	shade.scale = Vector2(0.3 if who.begins_with("pair") else 0.17, 0.07) * dots
	shade.show_behind_parent = true
	d.add_child(shade)
	d._step(0.0)
	return d


func _process(delta: float) -> void:
	_step(delta)


func _step(delta: float) -> void:
	if ring.size == Vector2.ZERO:
		return
	turn = fposmod(turn + delta / ROUND, 1.0)
	var way := turn * TAU
	position = ring.position + Vector2(cos(way), sin(way)) * ring.size
	if side_on:
		flip_h = sin(way) > 0.0  # in front of the pole they go to the left
