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
## Darkens the middle, behind the main menu column.
@export var center_shade := false

var _time := 0.0
var _look := Vector2.ZERO
var _embers: CPUParticles2D
var _layers: Array[Control] = []
var _stages: Array[Node2D] = []  # per layer, in the painting's own 1536x864 pixels
var _clouds: Array[Sprite2D] = []
var _birds: AnimatedSprite2D
var _glows: Array[Sprite2D] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for layer_name in LAYERS:
		var layer := get_node(layer_name) as Control
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layers.append(layer)
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var stage := Node2D.new()
		layer.add_child(stage)
		_stages.append(stage)
	_add_life()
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
	_animate(delta)


func _animate(delta: float) -> void:
	for i in _stages.size():  # keep the moving things pinned to the painting
		var size_now := _layers[i].size
		var k := maxf(size_now.x / 1536.0, size_now.y / 864.0)
		_stages[i].scale = Vector2(k, k)
		_stages[i].position = (size_now - Vector2(1536, 864) * k) / 2.0
	for i in _clouds.size():
		var c := _clouds[i]
		c.position.x = fposmod(c.position.x + delta * (6.0 + i * 3.0) + 200.0, 1936.0) - 200.0
	_birds.position.x = fposmod(_birds.position.x + delta * 34.0 + 200.0, 2600.0) - 200.0
	_birds.position.y = 250.0 + sin(_time * 0.6) * 14.0
	for i in _glows.size():
		_glows[i].modulate.a = 0.34 + sin(_time * 2.3 + i * 1.7) * 0.08 + sin(_time * 7.0 + i) * 0.03


func _art(name: String) -> Texture2D:
	return load("res://assets/codex/menu_anim/%s.png" % name)


func _still(layer: int, name: String, at: Vector2, scale_by := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _art(name)
	s.position = at
	s.scale = Vector2(scale_by, scale_by)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stages[layer].add_child(s)
	return s


func _strip(layer: int, name: String, at: Vector2, fps: float, scale_by := 1.0) -> AnimatedSprite2D:
	var sheet := _art(name)
	var frames := SpriteFrames.new()
	var w := sheet.get_width() / 4
	for i in 4:
		var cell := AtlasTexture.new()
		cell.atlas = sheet
		cell.region = Rect2(i * w, 0, w, sheet.get_height())
		frames.add_frame(&"default", cell)
	frames.set_animation_speed(&"default", fps)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.position = at
	s.scale = Vector2(scale_by, scale_by)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stages[layer].add_child(s)
	s.play(&"default")
	return s


## Drifting clouds, a passing flock, a flag, smoke, window light, leaves and
## fireflies. Positions are in the painting's pixels.
func _add_life() -> void:
	for spec in [["cloud_0", Vector2(380, 170), 0.55], ["cloud_1", Vector2(980, 90), 0.7], ["cloud_2", Vector2(1500, 300), 0.45]]:
		var cloud := _still(0, spec[0], spec[1], spec[2])
		cloud.modulate.a = 0.75
		_clouds.append(cloud)
	_birds = _strip(1, "birds", Vector2(500, 250), 7.0, 0.55)
	_birds.modulate = Color(0.16, 0.1, 0.2)
	_strip(2, "castle_flag", Vector2(1252, 446), 6.0, 0.42)
	_strip(3, "menu_smoke", Vector2(548, 588), 3.0, 0.6).modulate.a = 0.6
	_strip(3, "menu_smoke", Vector2(1052, 600), 2.5, 0.5).modulate.a = 0.5
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for at in [Vector2(292, 612), Vector2(318, 736), Vector2(1306, 668), Vector2(699, 730), Vector2(1310, 540)]:
		var glow := _still(3, "window_glow", at, 0.95)
		glow.material = additive
		_glows.append(glow)
	for spec in [[Vector2(330, 120), Vector2(1, 0)], [Vector2(1230, 100), Vector2(-1, 0)]]:
		var leaves := _particles("leaf", spec[0], 7, 11.0)
		leaves.direction = Vector2(spec[1].x * 0.3, 1)
		leaves.gravity = Vector2(spec[1].x * 4.0, 6.0)
		leaves.initial_velocity_min = 22.0
		leaves.initial_velocity_max = 40.0
		leaves.angular_velocity_min = -60.0
		leaves.angular_velocity_max = 60.0
		leaves.scale_amount_min = 0.45
		leaves.scale_amount_max = 0.7
		var turning := CanvasItemMaterial.new()
		turning.particles_animation = true
		turning.particles_anim_h_frames = 4
		turning.particles_anim_v_frames = 1
		turning.particles_anim_loop = true
		leaves.material = turning
		leaves.anim_speed_min = 4.0
		leaves.anim_speed_max = 7.0
	var flies := _particles("firefly", Vector2(768, 760), 22, 7.0)
	flies.emission_rect_extents = Vector2(700, 90)
	flies.direction = Vector2(0, -1)
	flies.spread = 180.0
	flies.gravity = Vector2.ZERO
	flies.initial_velocity_min = 5.0
	flies.initial_velocity_max = 14.0
	flies.scale_amount_min = 0.2
	flies.scale_amount_max = 0.45
	flies.material = additive
	var blink := Gradient.new()
	blink.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 1.0])
	blink.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.25), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	flies.color_ramp = blink


func _particles(name: String, at: Vector2, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _art(name)
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.position = at
	p.amount = amount
	p.lifetime = lifetime
	p.preprocess = lifetime
	p.local_coords = true
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(150, 30)
	_stages[4].add_child(p)
	return p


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
	if center_shade:
		var shade := TextureRect.new()
		shade.name = "CenterShade"
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(Palette.OBSIDIAN_DEEP, 0.62), Color(Palette.OBSIDIAN_DEEP, 0.36), Color(Palette.OBSIDIAN_DEEP, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		shade.texture = tex
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.anchor_left = 0.2
		shade.anchor_right = 0.8
		shade.anchor_bottom = 1.0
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
