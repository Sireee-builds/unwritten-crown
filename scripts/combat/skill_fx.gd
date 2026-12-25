class_name SkillFx
extends Sprite2D
## The light and dust around the painted hero's skills (tools/skill_fx.py).
## One-shot effects free themselves; the bubble stays while the shield holds.

const SHEETS := {  # columns, rows, frames a second
	"cast_glow": [6, 1, 20.0], "mage_shield": [8, 1, 10.0], "mage_ice": [12, 1, 15.0], "mage_blink": [6, 1, 15.0],
	"ward_break": [5, 1, 18.0],
}

var _seconds := 0.0      # how long a looping effect lasts, 0 for one that plays once
var _t := 0.0
var _rate := 12.0
var _hands: CharacterRig  # light that keeps to a mage's moving hand
var _hand := 0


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


## An awakened skill leaves the hands: a ring of gold and of its own colour.
static func awakened(p: Player, tint: Color) -> void:
	var gold := Color(1.0, 0.84, 0.43)
	Sparks.on(p._fx_parent()).ring(p.global_position, 8.0, 240.0, gold, 2.0, 0.4).ring(p.global_position, 5.0, 200.0, tint, 1.6, 0.4) \
		.spray(p.global_position + Vector2(0, -20), 26, 80.0, [gold, tint, Color.WHITE], 0.8, 70.0)
	GreatFx.glow(p.world, p.global_position, tint.lerp(gold, 0.4), 1.5, 1.0, 0.04, 0.5)


## The clear bubble of Mana Shield, all around the mage.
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


## The bubble stops a blow.
func struck(from: Vector2) -> void:
	var at := global_position + Vector2(0, -20) + from.normalized() * Vector2(16, 10)
	_make(get_parent().get_parent(), "ward_break", at).z_index = 6
	modulate = Color(1.9, 1.9, 1.9)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.2)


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
	if _seconds - _t < 0.6:  # it flickers before it goes out
		self_modulate.a = 0.45 + 0.55 * absf(sin(_t * 16.0))
	if _t >= _seconds:
		queue_free()


## Ends a looping effect early.
func finish() -> void:
	_seconds = minf(_seconds, _t + 0.05)


