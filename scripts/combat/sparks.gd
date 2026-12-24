class_name Sparks
extends Node2D
## Small squares of light, dust and bone that fly off a spell, and the thin
## rings that run out along the ground. It goes when the last one has.

var _dots := []   # {at, go, pull, color, life, age, size}
var _rings := []  # {at, from, speed, color, width, life, age}
var stays := false  # waits for more to be added


static func on(parent: Node, keep := false) -> Sparks:
	var s := Sparks.new()
	s.stays = keep
	parent.add_child(s)
	return s


## `up` throws them into the air, and `pull` brings them down again.
func spray(at: Vector2, count: int, speed: float, colors: Array, life := 0.8, up := 0.0, pull := 0.0, size := 1.0, flat := 0.6) -> Sparks:
	for i in count:
		var way := Vector2.from_angle(randf() * TAU) * randf_range(0.4, 1.0) * speed * Vector2(1.0, flat)
		_dots.append({"at": at, "go": way - Vector2(0, up * randf_range(0.4, 1.0)), "pull": pull, "color": colors.pick_random(),
			"life": life * randf_range(0.5, 1.0), "age": 0.0, "size": size * (1.5 if randf() < 0.33 else 1.0)})
	return self


## One that flies from here to there.
func send(from: Vector2, to: Vector2, seconds: float, color: Color, size := 1.0) -> void:
	_dots.append({"at": from, "go": (to - from) / seconds, "pull": 0.0, "color": color, "life": seconds, "age": 0.0, "size": size})


func ring(at: Vector2, from: float, speed: float, color: Color, width := 1.5, life := 0.5) -> Sparks:
	_rings.append({"at": at, "from": from, "speed": speed, "color": color, "width": width, "life": life, "age": 0.0})
	return self


func _process(delta: float) -> void:
	for d: Dictionary in _dots:
		d.age += delta
		d.go.y += d.pull * delta
		d.at += d.go * delta
	for r: Dictionary in _rings:
		r.age += delta
	_dots = _dots.filter(func(d: Dictionary) -> bool: return d.age < d.life)
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r.age < r.life)
	if _dots.is_empty() and _rings.is_empty() and not stays:
		queue_free()
	queue_redraw()


func _draw() -> void:
	for r: Dictionary in _rings:
		var gone: float = r.age / r.life
		draw_set_transform(r.at, 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, r.from + r.speed * r.age, 0, TAU, 56, Color(r.color, r.color.a * (1.0 - gone * gone)), r.width * (1.0 - gone * 0.5), true)
	draw_set_transform(Vector2.ZERO)
	for d: Dictionary in _dots:
		var side: float = d.size if d.age < d.life * 0.7 else d.size * 0.6
		draw_rect(Rect2(d.at - Vector2(side, side) / 2.0, Vector2(side, side)), d.color)
