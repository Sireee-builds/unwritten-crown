class_name Bolt
extends Node2D
## Lightning between two places or two bodies, drawn anew many times a second.

const REDRAWN := 0.055
const LAYERS := [[4.4, Color(0.1, 0.14, 0.5, 0.85)], [2.5, Color(0.3, 0.6, 1.0)], [1.0, Color(0.94, 0.98, 1.0)]]

var from: Node2D  # when set, the ends keep to them
var to: Node2D
var life := 0.5

var _a := Vector2.ZERO
var _b := Vector2.ZERO
var _t := 0.0
var _next := 0.0
var _main := PackedVector2Array()
var _twigs := []


static func strike(parent: Node, a: Vector2, b: Vector2, seconds: float) -> Bolt:
	var l := Bolt.new()
	l._a = a
	l._b = b
	l.life = seconds
	l.z_index = 1
	parent.add_child(l)
	l._shape()
	return l


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _t >= life:
		queue_free()
		return
	if is_instance_valid(from):
		_a = (from as Player).palm() if from is Player else from.global_position + Vector2(0, -16)
	if is_instance_valid(to):
		_b = to.global_position + Vector2(0, -14)
	if _next <= 0.0:
		_next = REDRAWN
		_shape()


func _shape() -> void:
	var way := _b - _a
	var side := way.orthogonal().normalized()
	var count := maxi(4, int(way.length() / 7.0))
	_main = PackedVector2Array([_a])
	for i in range(1, count):
		_main.append(_a + way * i / count + side * randf_range(-5.5, 5.5))
	_main.append(_b)
	_twigs = []
	for i in 6:
		var at := _main[randi_range(1, count - 1)]
		var turn: float = way.angle() + (-1.0 if randf() < 0.5 else 1.0) * randf_range(0.5, 1.1)
		var twig := PackedVector2Array([at])
		for j in randi_range(2, 4):
			at += Vector2.from_angle(turn) * randf_range(3.0, 6.5)
			turn += randf_range(-0.7, 0.7)
			twig.append(at)
		_twigs.append(twig)
	queue_redraw()


func _draw() -> void:
	var wide := 1.15 if _t < 0.09 or life - _t < 0.08 else randf_range(0.5, 0.85)
	for layer in LAYERS:
		for twig: PackedVector2Array in _twigs:
			draw_polyline(twig, layer[1], maxf(0.5, layer[0] * wide * 0.5))
		draw_polyline(_main, layer[1], layer[0] * wide)
