class_name FoeMark
extends Node2D
## A red ring on the ground: here something will strike. It fills up, and when it is
## full the blow lands (its own, when `lands` says what; otherwise its maker's).

var foe: Enemy
var reach := 40.0
var delay := 1.0
var lands := {}
var power := 0.0
var _t := 0.0
var _falling: Sprite2D
var _hero: Node


static func create(by: Enemy, at: Vector2, radius: float, wait: float, what := {}) -> FoeMark:
	var m := FoeMark.new()
	m.foe = by
	m.position = at
	m.reach = radius
	m.delay = wait
	m.lands = what
	m.power = by.might() * float(what.get("power", 0.0))
	m._hero = by.player()
	m.z_as_relative = false
	m.z_index = -1  # above the ground, below everyone's feet
	return m


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if lands.is_empty():
		if _t >= delay or not is_instance_valid(foe) or foe.state != Enemy.State.WINDUP:
			queue_free()
		return
	if lands.fx == "meteor" and _t > delay - 0.4:
		if _falling == null:
			_falling = Fx.still("meteor", 62.0)
			_falling.z_as_relative = false
			_falling.z_index = 12
			add_child(_falling)
		_falling.frame = int(_t / 0.06) % _falling.hframes
		_falling.position = Vector2(-150, -330) * ((delay - _t) / 0.4) + Vector2(-6, -26)
	if _t >= delay:
		_strike()


func _strike() -> void:
	var layer := get_parent()
	match lands.fx:
		"meteor":
			Fx.strip(layer, "burst", position, reach * 2.4)
		"judgment":
			Fx.strip(layer, "judgment", position + Vector2(0, -reach * 1.05), reach * 2.1, 0.0, false, Color.WHITE, 12.0)
		_:
			Fx.strip(layer, lands.fx, position, reach * 2.3, 0.0, false, Color.WHITE, 13.0)
	var key: String = Blows.HEARD.get(lands.fx, "")
	if key == "":
		AudioManager.play_sfx(&"slam", 0.15)
	else:
		AudioManager.play_take(key, 1.0, &"slam")
	for who: Node2D in ([_hero] if is_instance_valid(_hero) and _hero.is_alive() else []) + get_tree().get_nodes_in_group("skeletons"):
		var off := who.global_position - global_position
		if Vector2(off.x, off.y / 0.75).length() < reach + 4.0:
			who.take_damage(power, global_position)
	if is_instance_valid(foe) and foe.world != null:
		foe.world.shake(0.35)
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.75))
	var full := clampf(_t / delay, 0.0, 1.0)
	draw_circle(Vector2.ZERO, reach, Color(0.75, 0.12, 0.08, 0.13))
	draw_circle(Vector2.ZERO, reach * full, Color(0.85, 0.16, 0.08, 0.2))
	draw_arc(Vector2.ZERO, reach, 0.0, TAU, 40, Color(1.0, 0.35, 0.2, 0.75), 1.5, true)
