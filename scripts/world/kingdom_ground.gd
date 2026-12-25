class_name KingdomGround
extends Node2D
## The kingdom's ground and Ironridge's rock on top of it. Like Ground, only the
## pieces around the camera are unpacked. Files: tools/build_kingdom.py.

const ROOT := "res://assets/environments/kingdom/"
const STEP := 2  # game pixels to one pixel of the map
const TILE := 256.0  # a picture of rock
const NEAR := 420.0
const FAR := 1400.0

static var _layers: Texture2DArray
static var _fine: Texture2DArray  # what one walks on, at twice the sharpness
static var _lava: Texture2DArray
static var _flow: ImageTexture
static var _pictures: Array[Image] = []

var _pieces := []  # [sprite, its place on the map, file, rock?]


## Makes one more painting ready. True when all are there.
static func prepare(count: int, fine: int) -> bool:
	if _layers != null:
		return true
	if _pictures.size() < count + fine:
		var next := _pictures.size()
		var img := Image.new()
		img.load_webp_from_buffer(FileAccess.get_file_as_bytes(ROOT + ("tex/%02d.dat" % next if next < count else "tex/fine%d.dat" % (next - count))))
		img.convert(Image.FORMAT_RGB8)
		img.generate_mipmaps()
		_pictures.append(img)
		return false
	var sheet := Image.new()
	sheet.load_webp_from_buffer(FileAccess.get_file_as_bytes(ROOT + "tex/lava.dat"))
	sheet.convert(Image.FORMAT_RGB8)
	var frames: Array[Image] = []
	for i in 16:
		var frame := sheet.get_region(Rect2i(i % 4 * 256, i / 4 * 256, 256, 256))
		frame.generate_mipmaps()
		frames.append(frame)
	_lava = Texture2DArray.new()
	_lava.create_from_images(frames)
	var streaks := Image.new()
	streaks.load_webp_from_buffer(FileAccess.get_file_as_bytes(ROOT + "tex/flow.dat"))
	_flow = ImageTexture.create_from_image(streaks)
	_layers = Texture2DArray.new()
	_layers.create_from_images(_pictures.slice(0, count))
	_fine = Texture2DArray.new()
	_fine.create_from_images(_pictures.slice(count))
	_pictures.clear()
	return true


## The streaks and swirls that all running water is made of.
static func current() -> Texture2D:
	return _flow


## Gives the memory back when the hero leaves the kingdom.
static func drop() -> void:
	_layers = null
	_fine = null
	_lava = null
	_flow = null


func build(map: Dictionary) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	while not prepare(int(map.sources), int(map.fine)):
		pass
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/world/kingdom_ground.gdshader")
	paint.set_shader_parameter("layers", _layers)
	paint.set_shader_parameter("fine", _fine)
	paint.set_shader_parameter("lava", _lava)
	paint.set_shader_parameter("current", _flow)
	paint.set_shader_parameter("bed", int(map.bed))
	var tint := PackedVector4Array()
	var base := PackedVector4Array()
	var kind := PackedVector2Array()
	for l: Dictionary in map.looks:
		tint.append(Vector4(l.tint[0], l.tint[1], l.tint[2], l.sat))
		base.append(Vector4(l.mean[0], l.mean[1], l.mean[2], l.contrast))
		kind.append(Vector2(l.src, l.mode))
	paint.set_shader_parameter("tint", tint)
	paint.set_shader_parameter("base", base)
	paint.set_shader_parameter("kind", kind)
	var whole := Rect2(0, 0, map.size[0], map.size[1])
	var chunk := float(map.chunk)
	for y in int(ceil(whole.size.y / chunk)):
		for x in int(ceil(whole.size.x / chunk)):
			_add(Vector2(x, y) * chunk, chunk, whole, ROOT + "ground/%d_%d.dat" % [x, y], false).material = paint
	for c: Array in map.cliffs:
		_add(Vector2(c[0], c[1]) * TILE, TILE, whole.grow(TILE), ROOT + "cliffs/%d_%d.dat" % [c[0], c[1]], true)


func _add(at: Vector2, side: float, whole: Rect2, file: String, rock: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.position = at
	s.scale = Vector2.ONE * (0.5 if rock else float(STEP))
	s.z_index = 1 if rock else 0
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if rock else CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	_pieces.append([s, Rect2(at, Vector2(side, side)).intersection(whole), file, rock])
	return s


func _process(_delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var spare := true  # one piece a frame ahead of need, so nothing stutters
	for p in _pieces:
		var s: Sprite2D = p[0]
		var at: Rect2 = p[1]
		if s.texture != null:
			if not at.intersects(view.grow(FAR)):
				s.texture = null
		elif at.intersects(view) or (spare and at.intersects(view.grow(NEAR))):
			spare = spare and at.intersects(view)
			s.texture = _rock(p[2]) if p[3] else _read(p[2], at.size / STEP)


func _read(file: String, size: Vector2) -> Texture2D:
	var bytes := FileAccess.get_file_as_bytes(file).decompress(int(size.x * size.y) * 2, FileAccess.COMPRESSION_DEFLATE)
	return ImageTexture.create_from_image(Image.create_from_data(int(size.x), int(size.y), false, Image.FORMAT_LA8, bytes))


func _rock(file: String) -> Texture2D:
	var img := Image.new()
	img.load_webp_from_buffer(FileAccess.get_file_as_bytes(file))
	return ImageTexture.create_from_image(img)
