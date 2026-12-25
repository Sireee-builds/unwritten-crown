class_name WraithForm
extends Node2D
## For a while the Necromancer is a wraith: nothing can touch them, and what
## they pass through bleeds its life. Sheet: flying, then slashing (down, up, side).

const LASTS := 5.0
const LASTS_AWAKE := 7.0
const FASTER := 0.35
const TOUCH := 18.0
const AGAIN := 0.9      # before the same enemy feels it again
const DAMAGE := 0.8
const FOOT := 140.0
const DARK := [Color(0.17, 0.13, 0.25), Color(0.27, 0.16, 0.43), Color(0.09, 0.08, 0.14), Color(0.43, 0.2, 0.67)]

var _p: Player
var _power := 1.0
var _t := 0.0
var _ghost := 0.0
var _slash := 9.0
var _picture: Sprite2D
var _touched := {}  # enemy -> when


static func take(p: Player, power: float) -> void:
	for old in p.get_children():
		if old is WraithForm:
			old.queue_free()
	p.buffs["wraith_form"] = LASTS_AWAKE if Progression.is_awake("wraith_form") else LASTS
	var w := WraithForm.new()
	w._p = p
	w._power = power
	p.add_child(w)


func _ready() -> void:
	_picture = Sprite2D.new()
	_picture.texture = load("res://assets/fx/wraith.png")
	_picture.hframes = 8
	_picture.vframes = 6
	Hd.fit(_picture, 1.0 / GreatFx.DOT)
	_picture.offset.y = 84.0 - FOOT
	add_child(_picture)
	_smoke()


## The change, there and back.
func _smoke() -> void:
	var at := _p.global_position + Vector2(0, -17)
	var s := Sparks.on(_p._fx_parent())
	s.ring(_p.global_position, 8.0, 210.0, PathMoves.SOUL, 1.6, 0.4).spray(at, 60, 95.0, DARK + [PathMoves.VIOLET, PathMoves.SOUL], 0.9, 16.0, 0.0, 1.6, 1.0)
	GreatFx.glow(_p.world, _p.global_position, Color(0.6, 1.0, 0.6), 1.4, 1.0, 0.04, 0.5)
	SkillMoves.shake(_p, 0.35)
	AudioManager.play_take("ghost_whisper", 1.0, &"dodge")


func _process(delta: float) -> void:
	_t += delta
	if not _p.buffs.has("wraith_form") or not _p.is_alive():
		_smoke()
		queue_free()
		return
	var row := _p.rig._row()
	if _p.rig.is_attacking() and _slash > 0.6:
		_slash = 0.0
	_slash += delta
	var slashing := _slash < 0.5
	_picture.frame = (row + 3) * 8 + int(_slash * 16.0) % 8 if slashing else row * 8 + int(_t * 10.0) % 8
	_picture.flip_h = _p.rig.facing == CharacterRig.Facing.LEFT
	_picture.position.y = -5.0 + 2.0 * sin(_t * 4.0)
	var left := float(_p.buffs.wraith_form)
	_picture.modulate.a = clampf(_t / 0.25, 0.0, 1.0) * (0.55 + 0.45 * sin(_t * 18.0) if left < 1.0 else 0.94)
	_ghost -= delta
	if _p.velocity.length() > 20.0 and _ghost <= 0.0:
		_ghost = 0.07
		_leave_ghost()
	if randf() < delta * 40.0:
		Sparks.on(_p._fx_parent()).spray(_p.global_position + Vector2(randf_range(-14, 14), -randf_range(0, 14)), 1, 8.0, DARK + [PathMoves.SOUL], 0.8, 14.0, 0.0, 1.3)
	for e: Enemy in SkillMoves.around(_p, _p.global_position, TOUCH):
		if _t - float(_touched.get(e, -9.0)) > AGAIN:
			_touched[e] = _t
			_slash = 0.0
			Sparks.on(_p._fx_parent()).spray(e.global_position + Vector2(0, -16), 22, 120.0, [Color(0.82, 1.0, 0.75), PathMoves.SOUL, PathMoves.VIOLET], 0.7)
			_p.deal(e, DAMAGE * _power, {"slow": 1.5, "knockback": 0.0})


func _leave_ghost() -> void:
	var g: Sprite2D = _picture.duplicate(0)
	g.position = _p.global_position + _picture.position
	g.modulate = Color(0.75, 1.1, 0.95, 0.28)
	_p.get_parent().add_child(g)
	g.z_index = -1
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.32)
	tw.tween_callback(g.queue_free)
