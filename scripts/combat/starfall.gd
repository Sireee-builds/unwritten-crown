class_name Starfall
extends Node2D
## The Archmage's ultimate. A round gate opens in the sky and a constellation
## writes itself around it. Six crystal stars fall out one after another, each
## tumbling and dragging its fire along the way it really came, and then the
## great one, which leaves a hole full of night sky.

const GATE := Vector2(0, -122)  # from where the hero stood
const OPENS := 0.55
const FIRST := 0.75      # the first star leaves the gate
const EVERY := 0.27
const FALLS := 0.72
const SMALL := 6
const BIG_LEAVES := 2.45
const BIG_FALLS := 1.05
const SHUTS := 3.7
const OVER := 4.4
const REACH := 200.0     # how far from the hero they come down
const SMALL_BLOW := 1.1
const BIG_BLOW := 3.4    # six small ones and the great one: 1,000%
const GOLD := Color(1.0, 0.84, 0.43)
const BLUE := Color(0.43, 0.72, 1.0)
const VIOLET := Color(0.74, 0.5, 1.0)
const LIGHTS := [GOLD, BLUE, Color.WHITE]
const LINES := [Vector2(-108, 13), Vector2(-86, -4), Vector2(-75, -26), Vector2(-52, -40), Vector2(-20, -44), Vector2(15, -48), Vector2(48, -33), Vector2(75, -40), Vector2(98, -15), Vector2(84, 22)]

var p: Player
var power := 1.0
var gate := Vector2.ZERO

var _t := 0.0
var _sent := 0
var _small := SMALL + (2 if Progression.is_awake("starfall") else 0) + int(Progression.modifier("starfall_stars"))
var _sky := []  # {at, size, shift, color}
var _gate: Sprite2D
var _sparks: Sparks


static func call_down(hero: Player, strength: float) -> Starfall:
	var s := Starfall.new()
	s.p = hero
	s.power = strength
	s.gate = hero.global_position + GATE
	hero._fx_parent().add_child(s)
	return s


func _ready() -> void:
	z_index = -1  # the gate stays behind sparks and numbers
	for i in 80:
		_sky.append({"at": gate + Vector2(randf_range(-330, 330), randf_range(-75, 70)), "size": 1.0 if i % 6 == 0 else 0.5, "shift": randf() * TAU,
			"color": [Color(1.0, 0.92, 0.74), Color(0.63, 0.78, 1.0), Color(0.82, 0.67, 1.0)][i % 3]})
	_gate = GreatFx.put(self, "sky_gate", gate, OVER)
	_gate.scale = Vector2.ZERO
	var tw := _gate.create_tween()
	tw.tween_property(_gate, "scale", Vector2.ONE * GreatFx.DOT, OPENS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(SHUTS - OPENS)
	tw.tween_property(_gate, "scale", Vector2.ZERO, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_sparks = Sparks.on(self, true)
	_sparks.ring(gate, 8.0, 260.0, GOLD, 1.5, 0.45)
	GreatFx.dim(p, Color(0.0, 0.01, 0.06, 0.5), 0.5, SHUTS - 0.5, 0.7)
	GreatFx.glow(p.world, gate, Color(0.6, 0.62, 1.0), 2.6, 0.9, OPENS, SHUTS)
	AudioManager.play_sfx(&"cast")
	AudioManager.play_take("crystal", 0.7)


func _process(delta: float) -> void:
	_t += delta
	if _t >= OVER or not is_instance_valid(p):
		queue_free()
		return
	while _sent < _small and _t >= FIRST + EVERY * SMALL / _small * _sent:
		_sent += 1
		_send(_mark(), false)
	if _sent == _small and _t >= BIG_LEAVES:
		_sent += 1
		_send(_crowd(), true)
	if _t < SHUTS and randf() < delta * 40.0:  # stardust drizzles out of the gate
		_sparks.spray(gate + Vector2(randf_range(-40, 40), randf_range(-10, 30)), 1, 8.0, LIGHTS, 0.9, -26.0)
	queue_redraw()


## Somebody near the hero, or open ground around them.
func _mark() -> Vector2:
	var near := SkillMoves.around(p, p.global_position, REACH)
	if near.is_empty():
		return p.global_position + SkillMoves.scatter(130.0)
	return near.pick_random().global_position


## Where the most of them stand together.
func _crowd() -> Vector2:
	var best := p.global_position + p.aim * 85.0
	var most := 0
	for e: Node2D in SkillMoves.around(p, p.global_position, REACH):
		var many := SkillMoves.around(p, e.global_position, 70.0).size()
		if many > most:
			most = many
			best = e.global_position
	return best


func _send(to: Vector2, big: bool) -> void:
	var star := FallingStar.new()
	star.p = p
	star.power = power
	star.big = big
	star.from = gate + (Vector2(randf_range(-26, 26), randf_range(-12, 12)) if not big else Vector2.ZERO)
	star.to = to
	star.seconds = BIG_FALLS if big else FALLS
	get_parent().add_child(star)
	_sparks.spray(star.from, 26 if big else 12, 70.0, LIGHTS, 0.5)
	AudioManager.play_take("star_fall", 0.85 if big else 1.0, &"dodge")


func _draw() -> void:
	var dark := clampf(_t / 0.6, 0.0, 1.0) * clampf((OVER - _t) / 0.6, 0.0, 1.0)
	for s: Dictionary in _sky:
		var lit := dark * (0.55 + 0.45 * sin(_t * 5.0 + s.shift))
		if lit > 0.2:
			draw_rect(Rect2(s.at, Vector2(s.size, s.size) * (2.0 if lit > 0.8 else 1.0)), Color(s.color, lit))
	var written := clampf((_t - 0.25) / 0.7, 0.0, 1.0) * (LINES.size() - 1)
	for i in LINES.size():
		if written < i - 0.01:
			break
		var a: Vector2 = gate + LINES[i]
		if i < LINES.size() - 1:
			var b: Vector2 = gate + LINES[i + 1]
			draw_line(a, a.lerp(b, clampf(written - i, 0.0, 1.0)), Color(0.45, 0.62, 0.95, dark * 0.9), 0.7)
		_twinkle(a, 3.0 + sin(_t * 6.0 + i), dark)


func _twinkle(at: Vector2, r: float, a: float) -> void:
	for part in [[1.0, BLUE, 1.2], [0.7, Color(1.0, 0.97, 0.86), 0.7]]:
		for way in [Vector2.RIGHT, Vector2.DOWN]:
			draw_line(at - way * r * part[0], at + way * r * part[0], Color(part[1], a), part[2])


## One of the stars, from the gate to the ground.
class FallingStar extends Node2D:
	const ROUND := {false: [8, 22.0], true: [16, 14.0]}  # drawings of a turn, and how many a second
	const HOLE := 176.0   # the row of the tail's drawing where the star sits

	var p: Player
	var power := 1.0
	var big := false
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var seconds := 0.7

	var _t := 0.0
	var _bend := Vector2.ZERO
	var _way := []  # where it has just been
	var _star: Sprite2D
	var _tail: Sprite2D
	var _sparks: Sparks
	var _turn := 1.0

	func _ready() -> void:
		z_index = 2
		_turn = signf(to.x - from.x) if absf(to.x - from.x) > 1.0 else 1.0
		_bend = Vector2(lerpf(from.x, to.x, 0.72), from.y + 6.0)  # out of the gate sideways, then ever steeper
		_tail = _picture("star_tail", 12)
		_tail.offset.y = 104.0 - HOLE
		_star = _picture("star_big" if big else "star_spin", ROUND[big][0])
		_star.frame = randi() % _star.hframes
		_sparks = Sparks.on(get_parent(), true)
		_sparks.z_index = 1
		var mark := GreatFx.put(p.get_parent(), "star_circle", to, seconds + 0.12)
		mark.z_index = GreatFx.UNDER
		mark.scale *= 1.0 if big else 0.5
		GreatFx.glow(p.world, to, Color(0.7, 0.8, 1.0), 2.6 if big else 1.3, 1.0 if big else 0.7, seconds, 0.35)
		_place(0.0)

	func _picture(sheet: String, columns: int) -> Sprite2D:
		var s := Sprite2D.new()
		s.texture = load("res://assets/fx/%s.png" % sheet)
		s.hframes = columns
		Hd.fit(s, 1.0 / GreatFx.DOT)
		add_child(s)
		return s

	func _spot(k: float) -> Vector2:
		var foot := to - Vector2(0, 12)
		return from.lerp(_bend, k).lerp(_bend.lerp(foot, k), k)

	func _place(k: float) -> void:
		var e := k * k * 0.75 + k * 0.25  # slowly out of the gate, then faster and faster
		var at := _spot(e)
		var go := _spot(minf(1.0, e + 0.02)) - _spot(maxf(0.0, e - 0.02))
		position = at
		_way.push_front(at)
		if _way.size() > 16:
			_way.pop_back()
		var near := lerpf(0.3, 1.25, e) if big else lerpf(0.3, 0.8, e)  # small in the sky, large on the ground
		_star.scale = Vector2.ONE * GreatFx.DOT * near
		_star.rotation += _turn * (0.05 if big else 0.09)
		_tail.rotation = go.angle() - PI / 2.0
		_tail.scale = Vector2(1.0, lerpf(0.55, 1.3, e)) * GreatFx.DOT * near * (2.35 if big else 1.15)
		_tail.modulate.a = clampf(k * 5.0, 0.0, 1.0)

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(p):
			_sparks.stays = false
			queue_free()
			return
		if _t >= seconds:
			_land()
			return
		_place(_t / seconds)
		_star.frame = int(_t * ROUND[big][1]) % _star.hframes
		_tail.frame = int(_t * 20.0) % 12
		_sparks.spray(position + Vector2(randf_range(-4, 4), randf_range(-4, 4)), 5 if big else 2, 34.0 if big else 20.0, [GOLD, BLUE, VIOLET, Color.WHITE], 0.55, 0.0, 40.0)
		if big:
			SkillMoves.shake(p, 0.02 + 0.05 * _t / seconds)
		queue_redraw()

	## The streak along the way it came, thinner the longer ago.
	func _draw() -> void:
		var wide := 3.2 if big else 1.0
		for layer in [[7.0, Color(0.3, 0.42, 1.0, 0.28)], [4.0, Color(0.5, 0.82, 1.0, 0.45)], [1.6, Color(1.0, 0.93, 0.7, 0.8)]]:
			for i in _way.size() - 1:
				var left := 1.0 - float(i) / _way.size()
				draw_line(_way[i] - position, _way[i + 1] - position, Color(layer[1], layer[1].a * left), layer[0] * left * wide)

	func _land() -> void:
		var ground := p.get_parent()
		var air := get_parent()
		_sparks.stays = false
		queue_free()
		var s := Sparks.on(air)
		var hole := GreatFx.put(ground, "star_crater", to, 3.4 if big else 2.4)
		hole.z_index = GreatFx.UNDER
		hole._t = randf() * 0.8
		var hit := GreatFx.put(air, "star_hit", to + Vector2(0, -12))
		if not big:
			hole.scale *= 0.42
			hit.scale *= 0.95
			GreatFx.put(air, "nova", to + Vector2(0, -12)).scale *= 0.8
			s.ring(to, 8.0, 190.0, Color(0.85, 0.94, 1.0), 1.6, 0.35).ring(to, 4.0, 150.0, GOLD, 1.0, 0.4)
			s.spray(to + Vector2(0, -8), 34, 120.0, [GOLD, BLUE, Color.WHITE, Color(0.25, 0.22, 0.27)], 0.9, 80.0, 260.0)
			SkillMoves.hit_around(p, to, 56.0, SMALL_BLOW * power, {"knockback": 60.0, "burn": 2, "stun": 0.25})
			SkillMoves.shake(p, 0.4)
			AudioManager.play_take("crystal", 1.0, &"ice")
			return
		hit.scale *= 1.9
		hit.offset.y = -14.0
		GreatFx.put(air, "star_blast", to + Vector2(0, -34)).scale *= 1.45
		GreatFx.put(air, "nova", to + Vector2(0, -18)).scale *= 2.0
		for wave in [[450.0, Color(1.0, 0.98, 0.88), 3.0], [390.0, GOLD, 2.0], [330.0, BLUE, 2.0], [270.0, VIOLET, 1.5]]:
			s.ring(to, 14.0, wave[0], wave[1], wave[2], 0.6)
		s.spray(to + Vector2(0, -10), 170, 260.0, [GOLD, BLUE, Color.WHITE, VIOLET, Color(0.2, 0.17, 0.24)], 1.5, 150.0, 260.0, 1.3)
		var at := to  # the star itself is gone by then
		for i in 18:  # light goes on rising out of the hole
			SkillMoves.later(p, 0.4 + 0.14 * i, func() -> void:
				Sparks.on(air).spray(at + SkillMoves.scatter(52.0), 2, 5.0, [BLUE, GOLD, VIOLET], 1.2, 45.0))
		SkillMoves.hit_around(p, to, 112.0, BIG_BLOW * power, {"knockback": 170.0, "burn": 3, "stun": 1.2})
		GreatFx.flash(p, Color(1.0, 0.98, 0.92), 0.42, 0.22)
		GreatFx.glow(p.world, to, Color(1.0, 0.86, 0.6), 4.0, 1.5, 0.04, 0.9)
		GreatFx.glow(p.world, to, Color(0.45, 0.52, 1.0), 2.0, 0.9, 0.4, 3.0)
		SkillMoves.shake(p, 1.0)
		AudioManager.play_sfx(&"slam")
		AudioManager.play_take("star_blast", 1.0, &"fire")
		AudioManager.play_take("crystal", 0.8, &"ice")
