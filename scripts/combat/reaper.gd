class_name Reaper
extends Node2D
## Curse of Decay: a giant in a torn cowl rises out of rotting ground, brings
## both hands down, and everyone there is left weak and rotting.
## Sheet: 9 drawings rising, then 8 striking.

const RISES := 12.0
const HANGS := 0.18       # it stands there before it strikes
const STRIKES := 11.0
const LANDS := 3          # the drawing of the strike that hits
const REACH := 84.0
const FOOT := 186.0
const STAYS := 0.35

var _p: Player
var _power := 1.0
var _t := 0.0
var _struck := false
var _wide := 1.0
var _picture: Sprite2D


static func call_up(p: Player, at: Vector2, power: float) -> void:
	var r := Reaper.new()
	r._p = p
	r._power = power
	r._wide = 1.34 if Progression.is_awake("curse_of_decay") else 1.0
	r.position = at + Vector2(0, -7)
	p.get_parent().add_child(r)
	var rot := GreatFx.put(p.get_parent(), "rot", at, PathMoves.CURSE_SECONDS)
	rot.z_index = GreatFx.UNDER
	rot.modulate.a = 0.7
	rot.create_tween().tween_property(rot, "scale", Vector2.ONE * GreatFx.DOT * 1.35 * r._wide, 0.6).from(Vector2.ONE * GreatFx.DOT * 0.3).set_ease(Tween.EASE_OUT)
	var circle := GreatFx.put(p.get_parent(), "soul_circle", at, 1.4)
	circle.z_index = GreatFx.UNDER
	circle.scale *= 1.5 * r._wide
	GreatFx.dim(p, Color(0.02, 0.0, 0.04, 0.3), 0.4, 1.2, 0.8)
	GreatFx.glow(p.world, at, Color(0.5, 1.0, 0.5), 2.0, 0.8, 0.8, 2.5)
	AudioManager.play_take("ghost_whisper", 0.85, &"cast")


func _ready() -> void:
	_picture = Sprite2D.new()
	_picture.texture = load("res://assets/fx/reaper.png")
	_picture.hframes = 17
	Hd.fit(_picture, 1.0 / GreatFx.DOT)
	_picture.offset.y = 96.0 - FOOT
	add_child(_picture)


func _process(delta: float) -> void:
	_t += delta
	var strike := _t - 9.0 / RISES - HANGS
	var at := int(strike * STRIKES)
	var sinks := strike - 8.0 / STRIKES - STAYS
	if strike < 0.0:
		_picture.frame = mini(8, int(_t * RISES))
	elif sinks < 0.0:
		_picture.frame = 9 + mini(7, at)
	elif sinks < 0.6:
		_picture.frame = 16
		_picture.modulate.a = 1.0 - sinks / 0.6
		_picture.position.y = sinks * 26.0
	else:
		queue_free()
	if at >= LANDS and strike >= 0.0 and not _struck:
		_struck = true
		if is_instance_valid(_p):
			_strike()


func _strike() -> void:
	var at := position + Vector2(0, 7)
	var s := Sparks.on(_p._fx_parent())
	s.ring(at, 15.0, 280.0, PathMoves.SOUL, 1.8, 0.4).spray(at, 60, 140.0, [Color(0.59, 1.0, 0.51), Color(0.35, 0.7, 0.31), PathMoves.VIOLET], 1.0, 24.0)
	SkillMoves.shake(_p, 0.6)
	AudioManager.play_sfx(&"slam")
	var cursed := SkillMoves.around(_p, at, REACH * _wide)
	for e: Enemy in cursed:
		_p.deal(e, 1.2 * _power, {"slow": PathMoves.CURSE_SECONDS, "burn": int(PathMoves.CURSE_SECONDS), "poison": true, "knockback": 10.0, "stun": 0.3})
		e.decay(PathMoves.CURSE_SECONDS)
	var p := _p
	for i in int(PathMoves.CURSE_SECONDS * 3.0):  # rot rises from them while it lasts
		SkillMoves.later(p, 0.33 * i, func() -> void:
			for e: Variant in cursed:
				if is_instance_valid(e) and e.is_alive() and e.is_decaying():
					Sparks.on(p._fx_parent()).spray(e.global_position + Vector2(randf_range(-8, 8), -randf_range(6, 26)), 2, 4.0,
						[Color(0.59, 1.0, 0.51), Color(0.47, 0.24, 0.67), Color(0.31, 0.59, 0.27)], 0.9, 20.0, 0.0, 1.3))
