class_name LifeDrain
extends Node2D
## The Necromancer pulls the life out of an enemy: a stream of blood turning to
## green soul light, from a whirl over the victim to the hero's hands. When one
## is empty it takes the next. A roll breaks it off.

const LASTS := 2.5
const EVERY := 0.25
const EACH := 0.2       # ten times: 200%
const GIVES := 0.4      # of the damage comes back as health
const GIVES_AWAKE := 0.6
const REACH := 190.0
const BREAKS := 260.0
const TILE := 96.0      # the length of one drawing of the stream

var _p: Player
var _power := 1.0
var _foe: Enemy
var _t := 0.0
var _next := 0.0
var _whirl: Sprite2D
var _sparks: Sparks
var _stream: Texture2D


static func cast(p: Player, power: float) -> void:
	var d := LifeDrain.new()
	d._p = p
	d._power = power
	d._foe = SkillMoves.nearest(p, p._target_point(), REACH)
	if d._foe != null and d._foe.global_position.distance_to(p.global_position) > BREAKS:
		d._foe = SkillMoves.nearest(p, p.global_position, REACH)
	d.z_index = 1
	p._fx_parent().add_child(d)
	p.rig.hold("life_drain")
	GreatFx.dim(p, Color(0.04, 0.0, 0.03, 0.24), 0.3, LASTS - 0.3, 0.4)
	AudioManager.play_take("soul_drain", 1.0, &"cast")


func _ready() -> void:
	_stream = load("res://assets/fx/drain.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_whirl = Sprite2D.new()
	_whirl.texture = load("res://assets/fx/vortex.png")
	_whirl.hframes = 8
	Hd.fit(_whirl, 1.0 / GreatFx.DOT)
	add_child(_whirl)
	_sparks = Sparks.on(get_parent(), true)


func _process(delta: float) -> void:
	_t += delta
	if not is_instance_valid(_p) or not _p.is_alive() or _p.state != Player.State.NORMAL or _t >= LASTS:
		_stop()
		return
	if not is_instance_valid(_foe) or not _foe.is_alive() or _foe.global_position.distance_to(_p.global_position) > BREAKS:
		_foe = SkillMoves.nearest(_p, _p.global_position, REACH)
	_whirl.visible = _foe != null
	queue_redraw()
	if _foe == null:
		if _t > 0.35:  # nobody left to take from
			_stop()
		return
	_p._face_attack(_foe.global_position - _p.global_position)
	_whirl.position = _foe.global_position + Vector2(0, -16)
	_whirl.frame = int(_t * 12.0) % 8
	_whirl.modulate.a = clampf(_t / 0.25, 0.0, 1.0)
	_next -= delta
	if _next <= 0.0:
		_next += EVERY
		var took := _p.deal(_foe, EACH * _power, {"knockback": 0.0, "slow": 0.6, "drain": true})
		_p.heal(took * (GIVES_AWAKE if Progression.is_awake("life_drain") else GIVES) * (1.0 + Progression.modifier("drain_bonus")))
		_sparks.spray(_p.global_position + Vector2(0, -8), 6, 22.0, [PathMoves.SOUL, Color(0.82, 1.0, 0.75)], 0.8, 34.0)
		GreatFx.glow(_p.world, _foe.global_position, Color(1.0, 0.25, 0.3), 0.7, 0.7, 0.06, 0.25)
	if randf() < delta * 30.0:
		_sparks.send(_whirl.position + SkillMoves.scatter(14.0), _hand(), 0.5, [Color(0.9, 0.2, 0.25), PathMoves.SOUL].pick_random())


func _hand() -> Vector2:
	return _p.palm()


func _stop() -> void:
	_sparks.stays = false
	if is_instance_valid(_p):
		_p.rig.let_go()
	queue_free()


## The stream, in pieces that flow towards the hero.
func _draw() -> void:
	if _foe == null or not is_instance_valid(_foe):
		return
	var a := _hand()
	var way := _whirl.position - a
	var full := maxf(0.0, way.length() - 8.0)
	var begins := full * (1.0 - clampf(_t / 0.2, 0.0, 1.0))
	draw_set_transform(a, way.angle(), Vector2.ONE)
	var cell := int(_t * 14.0) % 8 * 192.0
	var x := -fmod(_t * 85.0, TILE)
	while x < full:
		var left := maxf(x, begins)
		var right := minf(x + TILE, full)
		if right > left:
			draw_texture_rect_region(_stream, Rect2(left, -16, right - left, 32), Rect2(cell + (left - x) * 2.0, 0, (right - left) * 2.0, 64))
		x += TILE
	draw_set_transform(Vector2.ZERO)
