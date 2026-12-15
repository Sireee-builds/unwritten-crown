extends Control
## The night over Valedorn, shared by every menu screen.
## Five painted layers drift with the mouse (nearer layers move more),
## embers rise from the valley, and an optional shade keeps text readable.

## How far each layer moves relative to the nearest one.
const LAYERS := {"Sky": 0.0, "Mountains": 0.12, "Castle": 0.3, "Village": 0.5, "Trees": 1.0}
const MARGIN := 16.0
const DRIFT := 12.0

## Darkens the whole scene (0 = none, 1 = black) for screens with panels.
@export_range(0.0, 1.0) var dim := 0.0
## Darkens the left side, behind the main menu column.
@export var left_shade := false

var _time := 0.0
var _look := Vector2.ZERO
var _embers: CPUParticles2D
var _layers: Array[Control] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer_name in LAYERS:
		var layer := get_node(layer_name) as Control
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layers.append(layer)
	_add_embers()
	_add_shades()
	resized.connect(_on_resized)
	_on_resized()


func _process(delta: float) -> void:
	_time += delta
	var view := get_viewport_rect().size
	var target := Vector2.ZERO
	if view.x > 0 and view.y > 0:
		target = (get_viewport().get_mouse_position() / view - Vector2(0.5, 0.5)) * 2.0
		target = target.clamp(Vector2(-1, -1), Vector2(1, 1))
	_look = _look.lerp(target, 1.0 - exp(-delta * 1.5))
	var sway := Vector2(sin(_time * 0.11), cos(_time * 0.07) * 0.4)
	var i := 0
	for layer_name in LAYERS:
		var shift: Vector2 = -(_look * 0.7 + sway * 0.3) * DRIFT * LAYERS[layer_name]
		var layer := _layers[i]
		layer.offset_left = -MARGIN + shift.x
		layer.offset_right = MARGIN + shift.x
		layer.offset_top = -MARGIN + shift.y
		layer.offset_bottom = MARGIN + shift.y
		i += 1


func _add_embers() -> void:
	_embers = CPUParticles2D.new()
	_embers.amount = 40
	_embers.lifetime = 10.0
	_embers.preprocess = 10.0
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.direction = Vector2(0.35, -1.0)
	_embers.spread = 20.0
	_embers.gravity = Vector2(3.0, -4.0)
	_embers.initial_velocity_min = 10.0
	_embers.initial_velocity_max = 28.0
	_embers.scale_amount_min = 2.0
	_embers.scale_amount_max = 4.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	ramp.colors = PackedColorArray([
		Color(Palette.GOLD, 0.0), Color(Palette.GOLD, 0.9),
		Color(Palette.EMBER.lightened(0.2), 0.6), Color(Palette.EMBER, 0.0)])
	_embers.color_ramp = ramp
	# Behind the trees layer, in front of the castle.
	add_child(_embers)
	move_child(_embers, get_node("Trees").get_index())


func _add_shades() -> void:
	if left_shade:
		var shade := TextureRect.new()
		shade.name = "LeftShade"
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		g.colors = PackedColorArray([Color(Palette.OBSIDIAN_DEEP, 0.88), Color(Palette.OBSIDIAN_DEEP, 0.6), Color(Palette.OBSIDIAN_DEEP, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill_from = Vector2(0, 0)
		tex.fill_to = Vector2(1, 0)
		shade.texture = tex
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.anchor_bottom = 1.0
		shade.anchor_right = 0.62
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
	var vignette := TextureRect.new()
	vignette.name = "Vignette"
	var vg := Gradient.new()
	vg.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	vg.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.12), Color(0, 0, 0, 0.6)])
	var vtex := GradientTexture2D.new()
	vtex.gradient = vg
	vtex.fill = GradientTexture2D.FILL_RADIAL
	vtex.fill_from = Vector2(0.5, 0.45)
	vtex.fill_to = Vector2(1.1, 1.1)
	vignette.texture = vtex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vignette)
	if dim > 0.0:
		var veil := ColorRect.new()
		veil.name = "Dim"
		veil.color = Color(Palette.OBSIDIAN_DEEP, dim)
		veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(veil)


func _on_resized() -> void:
	if _embers:
		_embers.position = Vector2(size.x * 0.5, size.y + 8.0)
		_embers.emission_rect_extents = Vector2(size.x * 0.6, 8.0)
