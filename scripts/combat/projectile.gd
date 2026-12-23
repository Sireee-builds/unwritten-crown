class_name Projectile
extends Node2D
## Arrows and magic bolts fired by the player. Moves in a straight line,
## damages enemies it touches (once each), and stops at walls and trees
## unless it pierces.

signal hit_enemy(enemy: Node, projectile: Projectile)
signal finished(at: Vector2)

var dir := Vector2.RIGHT
var speed := 400.0
var max_range := 360.0
var pierce := false
var radius := 6.0
var seek: Node  # an enemy to turn towards
var home: Node2D  # comes back to this thrower once it has flown its range
var data: Dictionary = {}  # whatever the shooter needs back in hit_enemy

var _travelled := 0.0
var _returning := false
var _hit: Array = []
var _sprite: Sprite2D
var _end := ["puff", 0.7]  # the effect where it stops, and its size


static func create(kind: String, from: Vector2, direction: Vector2) -> Projectile:
	var p := Projectile.new()
	p.position = from
	p.dir = direction.normalized()
	p.rotation = p.dir.angle()
	p._sprite = Sprite2D.new()
	match kind:
		"arrow":
			p._sprite.texture = load("res://assets/fx/arrow.png")
		"wave":
			p._sprite.texture = load("res://assets/fx/slash.png")
			p._sprite.hframes = 4
			p._sprite.modulate = Color(0.8, 0.9, 1.0, 0.9)
		"hammer":
			p._sprite.texture = Art.item_icon("temple_hammer")
		"fire":
			p._sprite.texture = load("res://assets/fx/mage_firebolt.png")
			p._sprite.hframes = 8
			p._end = ["blast", 1.0]
			p.speed = 300.0
			p.radius = 8.0
		"light":  # the mage's ball of light
			p._sprite.texture = load("res://assets/fx/light_ball.png")
			p._sprite.hframes = 6
			p.speed = 300.0
			p.radius = 8.0
			p._end = ["light", 1.0]
		_:
			p._sprite.texture = load("res://assets/fx/arcane_bolt.png")
			p._sprite.hframes = 4
			p.speed = 300.0
			p.radius = 8.0
			p._end = ["arcane", 1.0]
	Hd.fit(p._sprite)
	p.add_child(p._sprite)
	p.z_index = 3
	return p


func _physics_process(delta: float) -> void:
	if is_instance_valid(seek) and seek.is_alive():
		dir = dir.slerp((seek.global_position + Vector2(0, -10) - global_position).normalized(), minf(1.0, delta * 7.0)).normalized()
		rotation = dir.angle()
	if home != null and _travelled >= max_range and is_instance_valid(home):
		var back: Vector2 = home.global_position + Vector2(0, -18) - global_position
		if not _returning:
			_returning = true
			_hit.clear()
		dir = back.normalized()
		if back.length() < 14.0:
			queue_free()
			return
	if home != null:
		_sprite.rotation += delta * 14.0
	var step := dir * speed * delta
	position += step
	_travelled += step.length()
	if _sprite.hframes > 1:
		_sprite.frame = int(_travelled / 14.0) % _sprite.hframes
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive() or _hit.has(e):
			continue
		if global_position.distance_to(e.global_position + Vector2(0, -8)) < radius + e.radius:
			_hit.append(e)
			hit_enemy.emit(e, self)
			if not pierce:
				_finish()
				return
	if home != null:
		if _travelled > max_range * 6.0:
			queue_free()
		return
	if _travelled >= max_range or _blocked():
		_finish()


func _blocked() -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position + Vector2(0, 6)  # roughly the height of a trunk's base
	q.collision_mask = Combat.LAYER_WORLD
	return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _finish() -> void:
	Fx.anim(get_parent(), _end[0], global_position, 0, _end[1])
	finished.emit(global_position)
	queue_free()
