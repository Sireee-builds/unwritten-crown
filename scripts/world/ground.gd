class_name Ground
extends Node2D
## The painted ground. The map comes in pieces of which only a few are ever in
## sight, so only those around the camera are unpacked; far ones are dropped.
## Files (tools/gen_world.py): ground_X_Y.dat holds two bytes a pixel, zlib
## packed; tex/NN.dat is a lossless WebP picture of one seamless texture. Both
## are read directly, as going through a texture and back takes a phone seconds.

const ROOT := "res://assets/environments/greenfield/"
const LAYERS := 14
const NEAR := 480.0  # pieces this close to the picture's edge are made ready
const FAR := 1500.0

static var _layers: Texture2DArray
static var _pictures: Array[Image] = []

var _pieces := []  # [sprite, its place on the map, file]


## Gives the memory back when the hero leaves for the kingdom.
static func drop() -> void:
	_layers = null


## Makes one more texture ready. True when all are there.
static func prepare() -> bool:
	if _layers != null:
		return true
	var img := Image.new()
	img.load_webp_from_buffer(FileAccess.get_file_as_bytes(ROOT + "tex/%02d.dat" % _pictures.size()))
	img.convert(Image.FORMAT_RGB8)
	img.generate_mipmaps()
	_pictures.append(img)
	if _pictures.size() < LAYERS:
		return false
	_layers = Texture2DArray.new()
	_layers.create_from_images(_pictures)
	_pictures.clear()
	return true


func build(map: Dictionary) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # a story page or a menu lies over it, but it shows
	while not prepare():
		pass
	var chunk := float(map.chunk)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://scripts/world/ground.gdshader")
	paint.set_shader_parameter("layers", _layers)
	var whole := Rect2(0, 0, map.size[0], map.size[1])
	for c in map.chunks:
		var s := Sprite2D.new()
		s.material = paint
		s.centered = false
		s.position = Vector2(c[0], c[1]) * chunk
		add_child(s)
		_pieces.append([s, Rect2(s.position, Vector2(chunk, chunk)).intersection(whole), ROOT + "ground_%d_%d.dat" % [c[0], c[1]]])


func _process(_delta: float) -> void:
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect()
	var spare := true  # one piece a frame ahead of need, so nothing stutters
	for p in _pieces:
		var s: Sprite2D = p[0]
		var at: Rect2 = p[1]
		if s.texture != null:
			if not at.intersects(view.grow(FAR)):
				s.texture = null
		elif at.intersects(view):
			s.texture = _read(p[2], at.size)
		elif spare and at.intersects(view.grow(NEAR)):
			s.texture = _read(p[2], at.size)
			spare = false


func _read(file: String, size: Vector2) -> Texture2D:
	var bytes := FileAccess.get_file_as_bytes(file).decompress(int(size.x * size.y) * 2, FileAccess.COMPRESSION_DEFLATE)
	return ImageTexture.create_from_image(Image.create_from_data(int(size.x), int(size.y), false, Image.FORMAT_LA8, bytes))
