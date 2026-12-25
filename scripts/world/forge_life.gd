class_name ForgeLife
extends Node2D
## The great forge at work: the fire in its hearth, two fire bowls, the beacon on its
## tower, and the trip hammer that rises slowly and comes down in a shower of sparks.
## It hangs on the picture of the house (tools/make_forge.py) and counts in its pixels.

const PROPS := "res://assets/environments/kingdom/props/"
const BEAT := 2.4  # seconds from blow to blow
const LIFT := 20.0

var glow: Texture2D
var _hammer: Sprite2D
var _sparks: CPUParticles2D
var _glows: Array[Sprite2D] = []
var _time := 0.0
var _struck := false


func _ready() -> void:
	var house: Sprite2D = get_parent()
	position = house.offset
	var lit := CanvasItemMaterial.new()
	lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for f: Array in [["beacon_fire", 16, Vector2(751, 26), 12.0, 1.1], ["forge_fire", 16, Vector2(400, 474), 12.0, 1.0],
			["bowl_flame", 12, Vector2(321, 391), 11.0, 0.8], ["bowl_flame", 12, Vector2(476, 391), 11.0, 0.8]]:
		var s := HouseLife.strip(self, f[0], f[1], f[2], f[3], int(f[2].x))
		s.scale = Vector2.ONE * float(f[4])
		s.material = lit
	var rim := _picture("forge_rim", Vector2(639, 40))
	move_child(rim, 1)  # the beacon burns behind its battlements
	_hammer = _picture("forge_hammer", Vector2(482, 464))
	for g: Array in [[Vector2(400, 480), 230.0, 0.38], [Vector2(400, 590), 300.0, 0.18], [Vector2(751, 40), 260.0, 0.4]]:
		var s := Sprite2D.new()
		s.texture = glow
		s.position = g[0]
		s.scale = Vector2.ONE * float(g[1]) / 128.0
		s.modulate = Color(1.0, 0.52, 0.18, g[2])
		s.set_meta("strong", g[2])
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		s.material = add
		add_child(s)
		_glows.append(s)
	_sparks = CPUParticles2D.new()
	_sparks.position = Vector2(524, 534)
	_sparks.one_shot = true
	_sparks.emitting = false
	_sparks.explosiveness = 0.95
	_sparks.amount = 14
	_sparks.lifetime = 0.55
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 75.0
	_sparks.gravity = Vector2(0, 620)
	_sparks.initial_velocity_min = 110.0
	_sparks.initial_velocity_max = 260.0
	_sparks.scale_amount_min = 3.0
	_sparks.scale_amount_max = 5.0
	var cooling := Gradient.new()
	cooling.set_color(0, Color(1.0, 0.95, 0.7))
	cooling.set_color(1, Color(0.95, 0.3, 0.08, 0.0))
	_sparks.color_ramp = cooling
	_sparks.material = lit
	add_child(_sparks)


func _picture(name: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(PROPS + name + ".png")
	s.centered = false
	s.position = at
	add_child(s)
	return s


func _process(delta: float) -> void:
	_time += delta
	var t := fposmod(_time, BEAT) / BEAT
	var high := smoothstep(0.12, 0.72, t) if t < 0.92 else 1.0 - pow((t - 0.92) / 0.08, 2.0)
	_hammer.position.y = 464.0 - LIFT * high
	if t < 0.5 and _struck:
		_sparks.restart()
	_struck = t >= 0.5
	for i in _glows.size():
		var wave := 0.0 if SettingsManager.calm() else 0.12 * sin(_time * 9.0 + i) + 0.08 * sin(_time * 23.0 + i * 2.0)
		_glows[i].modulate.a = float(_glows[i].get_meta("strong")) * (1.0 + wave)
