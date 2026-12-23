class_name SkillArea
extends Node2D
## A patch of ground (or a line) where a skill keeps working for a while:
## a trap, a wall of fire, a dome, a rain of arrows, a beam.

var radius := 40.0
var life := 4.0
var every := 0.5
var line := Vector2.ZERO  # when set, the area runs from here to here + line
var tint := Color(1, 0.6, 0.3)
var solid := 0.16         # how strongly the ground is tinted
var on_tick: Callable     # called with this area
var on_draw: Callable     # called every frame with this area and delta, for moving ones

var _next := 0.0
var _t := 0.0


static func create(parent: Node, at: Vector2, reach: float, seconds: float, interval: float, color: Color, tick: Callable) -> SkillArea:
	var a := SkillArea.new()
	a.position = at
	a.radius = reach
	a.life = seconds
	a.every = interval
	a.tint = color
	a.on_tick = tick
	a.add_to_group("skill_areas")
	parent.add_child(a)
	return a


func covers(at: Vector2, extra := 0.0) -> bool:
	return Geometry2D.get_closest_point_to_segment(at, global_position, global_position + line).distance_to(at) < radius + extra


func enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.is_alive() and covers(e.global_position, e.radius))


func _physics_process(delta: float) -> void:
	_t += delta
	life -= delta
	_next -= delta
	if on_draw.is_valid():
		on_draw.call(self, delta)
	if _next <= 0.0:
		_next += every
		if on_tick.is_valid():
			on_tick.call(self)
	queue_redraw()
	if life <= 0.0:
		queue_free()


func _draw() -> void:
	var fade := clampf(life / 0.3, 0.0, 1.0) * (0.85 + 0.15 * sin(_t * 9.0))
	if line != Vector2.ZERO:
		draw_line(Vector2.ZERO, line, Color(tint, solid * fade), radius * 2.0)
		draw_line(Vector2.ZERO, line, Color(tint.lightened(0.5), solid * 1.6 * fade), radius * 0.7)
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.7))
	draw_circle(Vector2.ZERO, radius, Color(tint, solid * fade))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, Color(tint.lightened(0.3), 0.7 * fade), 1.5, true)
