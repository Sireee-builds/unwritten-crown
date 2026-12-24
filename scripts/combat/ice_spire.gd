class_name IceSpire
extends Node2D
## A spire of ice that shoots up, holds whoever stands in it, and breaks.
## Sheet: 9 drawings growing, then 8 breaking.

const GROWS := 30.0
const BREAKS := 14.0
const FOOT := 139.0  # the row of its foot

var _t := 0.0
var _wait := 0.0
var _held: Enemy
var _back: Sprite2D
var _front: Sprite2D  # only its lower part, in front of the one inside
var _p: Player


static func grow(p: Player, held: Enemy, at: Vector2, size: float, wait: float) -> void:
	var s := IceSpire.new()
	s._p = p
	s._held = held
	s._wait = wait
	s.position = at + Vector2(0, -1)
	s.scale = Vector2.ONE * size
	p.get_parent().add_child(s)


func _ready() -> void:
	_back = _picture(self)
	if _held != null:
		var ahead := Node2D.new()  # a place of its own among those that stand there
		ahead.position = position + Vector2(0, 3)
		get_parent().add_child(ahead)
		_front = _picture(ahead)
		_front.position.y = -3.0


func _picture(on: Node) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/fx/ice_spire.png")
	s.hframes = 17
	Hd.fit(s, 1.0 / GreatFx.DOT)
	s.offset.y = 72.0 - FOOT
	s.flip_h = randf() < 0.5
	s.visible = false
	on.add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	var up := _t - _wait
	if up < 0.0:
		return
	var broken := _t - PathMoves.FROZEN - 0.1
	if broken < 0.0:
		_back.visible = true
		_back.frame = mini(8, int(up * GROWS))
		if _front != null:
			_front.visible = true
			_front.frame = mini(4, int(up * GROWS))
			_front.flip_h = _back.flip_h
		return
	if _front != null:
		_front.get_parent().queue_free()
		_front = null
	if _back.frame < 9:
		var s := Sparks.on(_p._fx_parent() if is_instance_valid(_p) else get_parent())
		s.spray(position + Vector2(0, -14), 18 if _held != null else 9, 115.0, [Color.WHITE, PathMoves.ICE, Color(0.31, 0.59, 0.83)], 0.9, 55.0, 260.0, 1.4)
	z_index = 1
	var at := 9 + int(broken * BREAKS)
	if at > 16:
		queue_free()
	else:
		_back.frame = at


func _exit_tree() -> void:
	if _front != null and is_instance_valid(_front):
		_front.get_parent().queue_free()
