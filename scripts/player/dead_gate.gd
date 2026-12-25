class_name DeadGate
extends Node2D
## Army of the Dead: the gate of a crypt breaks out of the ground. Knights march
## out of it, two liches rise beside it, and at last a giant made of bones.
## Sheet: the gate, sinking. Played backwards it rises.

const FOOT := 234.0
const RISES := 9.0
const STANDS := 4.6
const KNIGHTS := 4

var _p: Player
var _power := 1.0
var _t := 0.0
var _gate: Sprite2D


static func open(p: Player, power: float) -> void:
	for s: Skeleton in Skeleton.all(p):
		s.crumble()
	var g := DeadGate.new()
	g._p = p
	g._power = power
	var side := signf(p.aim.x) if absf(p.aim.x) > 0.2 else 1.0
	g.position = SkillMoves.reachable(p, p.global_position + Vector2(74.0 * side, -26.0), 90.0)
	p.get_parent().add_child(g)


func _ready() -> void:
	var ground := get_parent()
	_gate = Sprite2D.new()
	_gate.texture = load("res://assets/fx/crypt.png")
	_gate.hframes = 9
	_gate.frame = 8
	_gate.visible = false
	Hd.fit(_gate, 1.0 / GreatFx.DOT)
	_gate.offset.y = 120.0 - FOOT
	add_child(_gate)
	var circle := GreatFx.put(ground, "soul_circle", position, STANDS + 1.2)
	circle.z_index = GreatFx.UNDER
	circle.scale *= 2.0
	var lines := CrackLines.new()
	lines.from = _p.global_position
	lines.to = position
	lines.z_index = GreatFx.UNDER
	ground.add_child(lines)
	GreatFx.dim(_p, Color(0.02, 0.0, 0.05, 0.42), 0.5, STANDS, 0.8)
	GreatFx.glow(_p.world, position, Color(0.6, 0.4, 1.0), 3.0, 0.9, 0.5, STANDS + 0.6)
	GreatFx.glow(_p.world, position + Vector2(0, -20), Color(0.55, 1.0, 0.6), 1.7, 0.9, 1.2, STANDS)
	AudioManager.play_take("gate_rise", 1.0, &"slam")
	AudioManager.play_take("ghost_whisper", 0.75)
	var hero := _p
	var power := _power
	var at := position
	var side := 1.0 if at.x >= hero.global_position.x else -1.0
	var way := Vector2(hero.aim.x if absf(hero.aim.x) > 0.2 else 0.3, hero.aim.y).normalized()
	var many := KNIGHTS + int(Progression.modifier("summon_count"))
	for i in many:
		SkillMoves.later(hero, 1.15 + 0.22 * i, func() -> void: _call(hero, at + Vector2(randf_range(-5, 5), 6.0), power, i, "knight", Vector2(way.x * 60.0, 26.0 + (i - (many - 1) / 2.0) * 22.0)))
	var beds := [Vector2(-22.0 * side, 46.0), Vector2(62.0 * side, 14.0), Vector2(24.0 * side, -34.0)]  # never on top of the hero
	for i in (3 if Progression.is_awake("army_of_the_dead") else 2):
		var beside: Vector2 = at + beds[i]
		SkillMoves.later(hero, 1.5 + 0.35 * i, func() -> void: _call(hero, SkillMoves.reachable(hero, beside, 170.0), power, i, "lich"))
	SkillMoves.later(hero, 2.2, func() -> void: _call(hero, SkillMoves.reachable(hero, at + way * 62.0 + Vector2(0, 30), 190.0), power, 0, "colossus"))



static func _call(hero: Player, at: Vector2, power: float, which: int, what: String, out := Vector2.ZERO) -> void:
	Skeleton.raise(hero, at, power, which, what, out).sight = Skeleton.ARMY_SIGHT


func _process(delta: float) -> void:
	_t += delta
	var up := _t - 0.35
	_gate.visible = up >= 0.0
	if up < 1.0:
		_gate.frame = clampi(8 - int(up * RISES), 0, 8)
		_rubble(delta)
	elif up < STANDS:
		_gate.frame = [0, 1, 2, 3, 2, 1][int(_t * 6.0) % 6]
		if randf() < delta * 26.0:
			Sparks.on(_air()).spray(position + Vector2(randf_range(-18, 18), -14), 2, 13.0, [PathMoves.SOUL, Color(0.86, 1.0, 0.78), PathMoves.VIOLET], 1.1, 46.0)
	else:
		var down := int((up - STANDS) * 10.0)
		if down > 8:
			queue_free()
			return
		_gate.frame = down
		_rubble(delta)


func _air() -> Node:
	return _p._fx_parent() if is_instance_valid(_p) else get_parent()


func _rubble(delta: float) -> void:
	if is_instance_valid(_p):
		SkillMoves.shake(_p, delta * 3.2)
	if randf() < delta * 30.0:
		Sparks.on(_air()).spray(position + Vector2(randf_range(-56, 56), 0), 5, 30.0, [Color(0.27, 0.22, 0.2), Color(0.43, 0.38, 0.31), Color(0.16, 0.13, 0.14)], 0.8, 65.0, 210.0, 1.5)


## The ground splits from the hero's hand to the gate.
class CrackLines extends Node2D:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var _t := 0.0
	var _lines := []

	func _ready() -> void:
		for i in 8:
			var at := from
			var turn := (to - from).angle() + (i - 3.5) * 0.2
			var line := PackedVector2Array([at])
			for j in (12 if i in [3, 4] else 7):
				turn += randf_range(-0.3, 0.3)
				at += Vector2.from_angle(turn) * Vector2(8.0, 5.5)
				line.append(at)
			_lines.append(line)

	func _process(delta: float) -> void:
		_t += delta
		modulate.a = clampf((5.4 - _t) / 0.8, 0.0, 1.0)
		if _t > 5.4:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for line: PackedVector2Array in _lines:
			var shown := line.slice(0, clampi(int(_t / 0.55 * line.size()), 0, line.size()))
			if shown.size() < 2:
				continue
			for layer in [[2.6, Color(0.07, 0.04, 0.1)], [1.5, Color(0.43, 0.2, 0.75)], [0.6, Color(0.78, 1.0, 0.75)]]:
				draw_polyline(shown, layer[1], layer[0])
