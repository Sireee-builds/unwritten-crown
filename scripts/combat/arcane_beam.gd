class_name ArcaneBeam
extends Node2D
## The Archmage's beam: three lenses open in front of the hand, and light pours
## through them for as long as the mage stands to it. It turns with the aim, and
## a roll breaks it off.

const LONG := 250.0
const HALF := 10.5      # its half width
const OPENS := 0.4
const LASTS := 2.6      # with the opening: CharacterRig.LASTS
const EVERY := 0.26
const BLOWS := 10       # of 30% each
const LENSES := [[0.0, 0.62], [12.0, 0.84], [26.0, 1.06]]
const LAYERS := [[1.42, Color(0.17, 0.07, 0.47, 0.6)], [1.18, Color(0.38, 0.2, 0.9, 0.92)], [0.96, Color(0.24, 0.51, 1.0)], [0.72, Color(0.51, 0.8, 1.0)], [0.46, Color.WHITE]]
const RUNES := [  # strokes on a 4 x 6 grid
	[[1, 0, 1, 6], [1, 0, 4, 2], [1, 3, 4, 5]], [[0, 0, 4, 6], [4, 0, 0, 6]], [[2, 0, 2, 6], [0, 2, 4, 2], [0, 2, 2, 0]],
	[[0, 0, 0, 6], [4, 0, 4, 6], [0, 2, 4, 4]], [[2, 0, 0, 3], [0, 3, 2, 6], [2, 0, 4, 3], [4, 3, 2, 6]],
]

var _p: Player
var _power := 1.0
var _t := 0.0
var _from := Vector2.ZERO
var _way := Vector2.RIGHT
var _blows := 0
var _on := 0.0
var _wide := 2.0 if Progression.is_awake("arcane_beam") else 1.0
var _lens: Array[Sprite2D] = []
var _sparks: Sparks
var _hum: AudioStreamPlayer
var _tune: AudioStream


static func cast(p: Player, power: float) -> void:
	var b := ArcaneBeam.new()
	b._p = p
	b._power = power
	b.z_index = 1
	p._fx_parent().add_child(b)
	p.rig.hold("arcane_beam")
	GreatFx.dim(p, Color(0.0, 0.0, 0.05, 0.3), 0.4, LASTS, 0.5)
	AudioManager.play_sfx(&"cast")


func _ready() -> void:
	for l in LENSES:
		var s := Sprite2D.new()
		s.texture = load("res://assets/fx/beam_lens.png")
		Hd.fit(s, 1.0 / GreatFx.DOT)
		s.scale = Vector2.ZERO
		add_child(s)
		_lens.append(s)
	_sparks = Sparks.on(get_parent(), true)
	_sparks.z_index = 2


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_p) or not _p.is_alive() or _p.state != Player.State.NORMAL or _t > OPENS + LASTS + 0.3:
		_stop()
		return
	if not _p.use_test_input:
		_p._face_attack(_p._mouse_aim())
	var palm := _p.palm()
	_from = palm - _p.global_position if _t <= delta else _from.lerp(palm - _p.global_position, minf(1.0, delta * 18.0))
	var end := Player.CHEST + Vector2(0, -4) + _p.aim * (LONG + 20.0)
	_way = (end - _from).normalized()  # from the open palm to where the hero aims
	rotation = _way.angle()
	position = _p.global_position + _from + _way * 5.0
	var ends := clampf((OPENS + LASTS - _t) / 0.25, 0.0, 1.0)
	for i in LENSES.size():
		var up := clampf((_t - 0.1 * i) / 0.22, 0.0, 1.0) * ends
		_lens[i].position.x = LENSES[i][0]
		_lens[i].scale = Vector2.ONE * GreatFx.DOT * LENSES[i][1] * lerpf(1.0, _wide, 0.5) * (0.5 + 0.5 * up) * (1.0 + 0.03 * sin(_t * 17.0 + i)) if up > 0.0 else Vector2.ZERO
		_lens[i].modulate.a = up
	if _t < OPENS:  # light gathers
		for i in 2:
			var off := Vector2.from_angle(randf() * TAU) * randf_range(24, 46)
			_sparks.send(position + off, position, 0.3, [PathMoves.GOLD, PathMoves.BLUE, Color.WHITE].pick_random())
	elif _on <= 0.0 and ends > 0.9:
		GreatFx.flash(_p, Color(0.88, 0.94, 1.0), 0.35, 0.2)
		GreatFx.put(get_parent(), "nova", position)
		GreatFx.glow(_p.world, position + _way * 70.0, Color(0.5, 0.65, 1.0), 2.6, 1.0, 0.08, LASTS)
		SkillMoves.shake(_p, 0.6)
		_hum = AudioManager.play_take("beam", 1.0, &"fire")
		_tune = _hum.stream if _hum != null else null
	_on = clampf((_t - OPENS) / 0.12, 0.0, 1.0) * ends
	if _on > 0.0:
		SkillMoves.shake(_p, delta * 2.6)
		_sparks.spray(position + _way * randf() * LONG, 2, 46.0, [PathMoves.GOLD, PathMoves.BLUE, Color(0.75, 0.5, 1.0)], 0.6)
		while _blows < BLOWS and _t > OPENS + EVERY * (_blows + 0.4):
			_blows += 1
			_burn()
	queue_redraw()


func _burn() -> void:
	var end := position + _way * LONG
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		var chest := e.global_position + Vector2(0, -12)
		var at := Geometry2D.get_closest_point_to_segment(chest, position, end)
		if e.is_alive() and at.distance_to(chest) < HALF * _wide + e.radius:
			_p.deal(e, 0.3 * _power, {"knockback": 6.0})
			_sparks.spray(at, 9, 125.0, [PathMoves.GOLD, PathMoves.BLUE, Color.WHITE], 0.4)
			if not e.is_alive():
				GreatFx.put(get_parent(), "nova", at)


func _stop() -> void:
	_sparks.stays = false
	AudioManager.hush(_hum, _tune)
	if is_instance_valid(_p):
		_p.rig.let_go()
	queue_free()


func _draw() -> void:
	if _t < OPENS + 0.1:
		_flare(Vector2.ZERO, 14.0 * clampf(_t / OPENS, 0.0, 1.0) + 1.5 * sin(_t * 40.0), _t * 5.0)
	if _on <= 0.0:
		return
	var k := _on * (1.0 + 0.08 * sin(_t * 41.0))
	_ribbons(k, false)
	for layer in LAYERS:
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		var x := 0.0
		while x <= LONG:
			var wave := (sin(x * 0.18 - _t * 34.0) + 1.3 * sin(x * 0.074 - _t * 21.0) + 0.55 * sin(x * 0.42 - _t * 52.0)) * k
			var r: float = HALF * _wide * k * clampf(x / 13.0, 0.25, 1.0) * clampf((LONG - x) / 26.0, 0.0, 1.0) * layer[0]
			top.append(Vector2(x, -r - 0.1 + wave * 0.35))
			low.append(Vector2(x, r + 0.1 + wave * 0.35))
			x += 5.0
		low.reverse()
		top.append_array(low)
		draw_colored_polygon(top, layer[1])
	for i in 7:  # streaks that race along
		var x := fmod(_t * 420.0 + i * 41.0, LONG - 24.0)
		var y := HALF * _wide * 0.6 * sin(i * 2.4) * k
		draw_line(Vector2(x, y), Vector2(x + 14.0, y), Color(0.86, 0.95, 1.0), 1.0)
	for i in 6:  # and golden letters
		var at := Vector2(fmod(_t * 215.0 + i * 41.5, LONG - 16.0), sin(i * 2.1) * 3.0 * k - 3.5)
		for stroke in RUNES[i % RUNES.size()]:
			draw_line(at + Vector2(stroke[0], stroke[1]) * 1.15, at + Vector2(stroke[2], stroke[3]) * 1.15, Color(0.77, 0.5, 0.1), 0.9)
	_ribbons(k, true)
	_flare(Vector2(4, 0), 23.0 * _on + 2.5 * sin(_t * 50.0), _t * 7.0)


## Two golden ribbons wind around it: half of each turn lies behind.
func _ribbons(k: float, front: bool) -> void:
	for turn: float in [0.0, PI]:
		var last := Vector2.ZERO
		var x := 0.0
		while x <= LONG - 14.0:
			var a: float = x * 0.1 - _t * 13.0 + turn
			var at := Vector2(x, sin(a) * 16.0 * k * minf(1.0, x / 20.0) * clampf((LONG - x) / 40.0, 0.2, 1.0))
			if x > 0.0 and (cos(a) > 0.0) == front:
				draw_line(last, at, Color(0.38, 0.2, 0.05), 2.6)
				draw_line(last, at, Color(0.96, 0.69, 0.26), 1.6)
				draw_line(last, at, Color(1.0, 0.96, 0.8), 0.5)
			last = at
			x += 3.0


func _flare(at: Vector2, r: float, turn: float) -> void:
	for layer in [[1.25, Color(0.16, 0.26, 0.78, 0.8)], [1.0, Color(0.42, 0.72, 1.0)], [0.72, Color(1.0, 0.88, 0.5)], [0.5, Color.WHITE]]:
		var points := PackedVector2Array()
		for i in 16:
			var far: float = r * layer[0] * (1.0 if i % 4 == 0 else 0.55 if i % 4 == 2 else 0.24)
			points.append(at + Vector2.from_angle(turn + TAU * i / 16.0) * maxf(0.3, far))
		draw_colored_polygon(points, layer[1])
