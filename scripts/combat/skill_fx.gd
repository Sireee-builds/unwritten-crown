class_name SkillFx
extends Sprite2D
## The light and dust around the painted hero's skills (tools/skill_fx.py).
## One-shot effects free themselves; the ward stays while the guard holds.

const SHEETS := {  # columns, rows, frames a second
	"quake": [8, 1, 11.0], "quake_dust": [8, 1, 15.0], "charge": [6, 1, 17.0], "ward": [8, 3, 12.0],
	"cast_glow": [6, 1, 20.0], "mage_shield": [8, 1, 10.0], "mage_ice": [12, 1, 15.0], "mage_blink": [6, 1, 15.0],
	"ward_break": [5, 1, 18.0], "rush_wind": [4, 1, 20.0], "crash": [6, 1, 18.0],
}
const GHOST_EVERY := 0.045

var _seconds := 0.0      # how long a looping effect lasts, 0 for one that plays once
var _t := 0.0
var _rate := 12.0
var _ghost_in := 0.0
var _hands: CharacterRig  # light that keeps to a mage's moving hand
var _hand := 0
var _rig: CharacterRig   # a charge leaves pale copies of this figure behind


static func _make(parent: Node, kind: String, pos: Vector2, seconds := 0.0) -> SkillFx:
	var s := SkillFx.new()
	var spec: Array = SHEETS[kind]
	s.texture = load("res://assets/fx/%s.png" % kind)
	s.hframes = spec[0]
	s.vframes = spec[1]
	s._rate = spec[2]
	s._seconds = seconds
	s.position = pos
	Hd.fit(s)
	parent.add_child(s)
	return s


## Light gathers at the raised sword.
static func charge(hero: Node2D, at: Vector2) -> void:
	_make(hero, "charge", at).z_index = 5


## The ground breaks where Heavy Strike lands.
static func quake(hero: Node2D, pos: Vector2) -> void:
	# sorted by its far edge, so it lies on the ground under everyone's feet
	var ground := _make(hero.get_parent(), "quake", pos - Vector2(0, 16))
	ground.offset.y = 16 * Hd.PX
	var dust := _make(hero.get_parent(), "quake_dust", pos)
	dust.offset.y = -18 * 2


## Light gathers in the mage's hands, in the colour of the spell to come.
static func casting(hero: Node2D, rig: CharacterRig, tint: Color) -> void:
	var behind := rig.seen_from_behind()
	var hands := rig.casting_hands()
	for i in hands.size():
		var s := _make(hero, "cast_glow", hands[i])
		s._hands = rig
		s._hand = i
		s.z_index = 0 if behind else 5
		s.show_behind_parent = behind
		s.modulate = tint


## The clear bubble of Mana Shield, all around the mage.
## An awakened skill leaves the hands: a ring of gold and of its own colour.
static func awakened(p: Player, tint: Color) -> void:
	var gold := Color(1.0, 0.84, 0.43)
	Sparks.on(p._fx_parent()).ring(p.global_position, 8.0, 240.0, gold, 2.0, 0.4).ring(p.global_position, 5.0, 200.0, tint, 1.6, 0.4) \
		.spray(p.global_position + Vector2(0, -20), 26, 80.0, [gold, tint, Color.WHITE], 0.8, 70.0)
	GreatFx.glow(p.world, p.global_position, tint.lerp(gold, 0.4), 1.5, 1.0, 0.04, 0.5)


static func bubble(hero: Node2D, seconds: float) -> SkillFx:
	var s := _make(hero, "mage_shield", Vector2(0, -23), seconds)
	s.z_index = 2
	var full := s.scale
	s.scale = full * 0.4
	s.create_tween().tween_property(s, "scale", full, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return s


## Ice breaks out of the ground: a great cluster and smaller ones around it.
static func ice(parent: Node, at: Vector2, wide := 1.0) -> void:
	for i in 7:
		var out := Vector2.ZERO if i == 0 else Vector2.from_angle(TAU * i / 6.0 + 0.4) * Vector2(38, 24) * wide
		var s := _make(parent, "mage_ice", at + out)
		s.offset.y = -54 * 2  # stands on its foot
		s.scale *= 0.95 if i == 0 else randf_range(0.5, 0.62)
		s.flip_h = i % 2 == 1
		s._t = 0.0 if i == 0 else -randf_range(0.03, 0.12)
		s.visible = i == 0


## Where the mage vanishes, and where they come back.
static func flash(parent: Node, at: Vector2) -> void:
	var s := _make(parent, "mage_blink", at + Vector2(0, 1))
	s.offset.y = -44 * 2


## The wall of light in front of a raised shield.
static func ward(hero: Node2D, aim: Vector2, seconds: float) -> SkillFx:
	var s := _make(hero, "ward", Vector2.ZERO, seconds)
	s.offset.y = -42 * 2  # the feet are 14 dots above the foot of the cell
	s.turn(aim)
	var full := s.scale
	s.scale = full * Vector2(0.5, 0.7)
	s.create_tween().tween_property(s, "scale", full, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return s


func turn(aim: Vector2) -> void:
	var side := absf(aim.x) > absf(aim.y) * 0.9
	frame_coords.y = 2 if side else 0 if aim.y > 0.0 else 1
	flip_h = side and aim.x < 0.0
	z_index = 1 if side or aim.y > 0.0 else 0
	show_behind_parent = not side and aim.y <= 0.0
	position = Vector2(0, 5) if not side and aim.y > 0.0 else Vector2(0, -5) if not side else Vector2.ZERO


## The wall, or the bubble, stops a blow.
func struck(from: Vector2) -> void:
	var at := global_position + Vector2(0, -20) + from.normalized() * Vector2(16, 10)
	_make(get_parent().get_parent(), "ward_break", at).z_index = 6
	modulate = Color(1.9, 1.9, 1.9)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)


## The wave in front of a charge, and the pale copies behind it.
static func rush(hero: Node2D, rig: CharacterRig, dir: Vector2, seconds: float) -> void:
	var s := _make(hero, "rush_wind", Vector2(0, -20) + dir * 2.0, seconds)
	s.rotation = dir.angle()
	s.z_index = 4
	s._rig = rig


static func crash(parent: Node, pos: Vector2) -> void:
	_make(parent, "crash", pos).z_index = 6


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.0:
		return
	visible = true
	if _hands != null and _hands.is_attacking():
		var hands := _hands.casting_hands()
		position = hands[mini(_hand, hands.size() - 1)]
	var step := int(_t * _rate)
	if _seconds <= 0.0:
		if step >= hframes:
			queue_free()
		else:
			frame_coords.x = step
		return
	frame_coords.x = step % hframes
	if _rig != null:
		modulate.a = clampf((_seconds - _t) / 0.08, 0.0, 1.0)
		_ghost_in -= delta
		if _ghost_in <= 0.0:
			_ghost_in = GHOST_EVERY
			_leave_ghost()
	elif _seconds - _t < 0.6:  # it flickers before it goes out
		self_modulate.a = 0.45 + 0.55 * absf(sin(_t * 16.0))
	if _t >= _seconds:
		queue_free()


## Ends a looping effect early.
func finish() -> void:
	_seconds = minf(_seconds, _t + 0.05)


func _leave_ghost() -> void:
	var hero := get_parent() as Node2D
	var ghost := _rig.ghost()
	if ghost == null:
		return
	ghost.position = hero.position + _rig.position
	ghost.modulate = Color(1.0, 0.78, 0.35, 0.6)
	hero.get_parent().add_child(ghost)
	hero.get_parent().move_child(ghost, hero.get_index())  # behind the hero
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.28)
	tw.tween_callback(ghost.queue_free)
	var back := Vector2.from_angle(rotation) * -12.0
	Fx.anim(hero.get_parent(), "puff", hero.position + back + Vector2(randf_range(-4, 4), randf_range(-3, 1)), 0.0, 1.0).z_index = 0
