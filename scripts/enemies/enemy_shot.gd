class_name EnemyShot
extends Node2D
## A stone thrown at the player. Rolls pass through it.

var dir := Vector2.RIGHT
var attack := 1.0
var target: Node
var _travelled := 0.0


static func create(from: Vector2, direction: Vector2, atk: float, player: Node) -> EnemyShot:
	var s := EnemyShot.new()
	s.position = from
	s.dir = direction.normalized()
	s.attack = atk
	s.target = player
	s.z_index = 3
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/fx/stone.png")
	Hd.fit(sprite)
	s.add_child(sprite)
	return s


func _physics_process(delta: float) -> void:
	var step := dir * 210.0 * delta
	position += step
	_travelled += step.length()
	if target != null and target.is_alive() and position.distance_to(target.global_position + Vector2(0, -16)) < 12.0:
		if not target.is_invulnerable():
			target.take_damage(attack, position - step * 4.0, true)
			queue_free()
			return
	if _travelled > 280.0:
		Fx.anim(get_parent(), "puff", global_position, 0, 0.6)
		queue_free()
