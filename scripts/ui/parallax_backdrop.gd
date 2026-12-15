class_name ParallaxBackdrop
extends Control
## A full-screen painted backdrop made of layers that drift gently with the
## mouse. Nearer layers (higher depth) move further.

const MARGIN := 14.0
const DRIFT := 10.0

const HOMETOWN := [
	["res://assets/environments/hometown/sky.png", 0.0],
	["res://assets/environments/hometown/far.png", 0.35],
	["res://assets/environments/hometown/near.png", 1.0],
]

## When false the layers stay still (used where characters stand on them).
var drift := true
var _layers: Array[TextureRect] = []
var _depths: Array[float] = []
var _look := Vector2.ZERO
var _time := 0.0


## Builds a backdrop from [path, depth] pairs, with a vignette and an
## optional dark veil (0 = none).
static func create(layers: Array, dim := 0.0) -> ParallaxBackdrop:
	var b := ParallaxBackdrop.new()
	b.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry in layers:
		var rect := TextureRect.new()
		rect.texture = load(entry[0])
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(rect)
		b._layers.append(rect)
		b._depths.append(float(entry[1]))
	var vignette := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.65, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.1), Color(0, 0, 0, 0.55)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.45)
	tex.fill_to = Vector2(1.1, 1.1)
	vignette.texture = tex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(vignette)
	if dim > 0.0:
		var veil := ColorRect.new()
		veil.color = Color(Palette.OBSIDIAN_DEEP, dim)
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(veil)
	return b


func _process(delta: float) -> void:
	if not drift:
		return
	_time += delta
	var view := get_viewport_rect().size
	var target := Vector2.ZERO
	if view.x > 0 and view.y > 0:
		target = ((get_viewport().get_mouse_position() / view - Vector2(0.5, 0.5)) * 2.0).clamp(Vector2(-1, -1), Vector2(1, 1))
	_look = _look.lerp(target, 1.0 - exp(-delta * 1.5))
	var sway := Vector2(sin(_time * 0.1), cos(_time * 0.07) * 0.4)
	for i in _layers.size():
		var shift := -(_look * 0.7 + sway * 0.3) * DRIFT * _depths[i]
		var r := _layers[i]
		r.offset_left = -MARGIN + shift.x
		r.offset_right = MARGIN + shift.x
		r.offset_top = -MARGIN + shift.y
		r.offset_bottom = MARGIN + shift.y
