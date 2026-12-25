class_name FoeShot
extends Node2D
## What a monster of the kingdom throws, shoots or sends rolling over the ground.
## A roll passes through all of it. Waves go through everything they meet.

var move := {}
var dir := Vector2.RIGHT
var power := 1.0
var foe: Enemy
var _sprite: Sprite2D
var _life := 0.0
var _long := 1.0
var _struck := []
var _layer: Node
var _hero: Node


static func create(from_foe: Enemy, m: Dictionary, from: Vector2, way: Vector2) -> FoeShot:
	var s := FoeShot.new()
	s.move = m
	s.dir = way.normalized()
	s.foe = from_foe
	s.power = from_foe.might() * float(m.power)
	s.position = from
	s.z_index = 3
	s._layer = from_foe.world.fx_layer if from_foe.world != null else from_foe.get_parent()
	s._hero = from_foe.player()
	s._long = (float(m.range[1]) + 60.0) / float(m.speed)
	return s


func _ready() -> void:
	var wave: bool = move.kind == "wave"
	var width: float = {"arrow": 46.0, "knife": 34.0, "rock": 40.0, "shaman": 44.0, "dark": 48.0, "spit": 34.0, "burst": 60.0}.get(move.fx, 40.0)
	if wave:
		width = float(move.radius) * (3.0 if move.fx in ["wave", "shock", "trail"] else 2.6)
	else:
		width *= float(move.get("size", 1.0)) * (1.6 if move.fx == "burst" else 1.0)
	_sprite = Fx.still(move.fx, width, Color(move.tint) if move.has("tint") else Color.WHITE)
	if move.fx in ["arrow", "dark", "shaman"]:
		_sprite.rotation = dir.angle()
	elif move.fx in ["axe", "wing"]:
		_sprite.flip_h = dir.x < 0.0
		_sprite.rotation = dir.angle() - (PI if dir.x < 0.0 else 0.0)
	elif move.fx == "wave":
		_sprite.flip_h = dir.x < 0.0
	add_child(_sprite)


func _reach() -> float:
	return float(move.radius) if move.kind == "wave" else 13.0 * float(move.get("size", 1.0)) if move.fx != "burst" else 20.0


func _physics_process(delta: float) -> void:
	_life += delta
	position += dir * float(move.speed) * delta
	if move.kind == "wave" and move.fx != "trail":  # it rises and breaks on its way
		_sprite.frame = mini(_sprite.hframes - 1, int(_life / _long * _sprite.hframes))
	elif not move.has("still"):
		_sprite.frame = int(_life / 0.06) % _sprite.hframes
	var chest := Vector2.ZERO if move.kind == "wave" else Vector2(0, -16)
	for who: Node2D in ([_hero] if _hero != null and _hero.is_alive() else []) + get_tree().get_nodes_in_group("skeletons"):
		if who in _struck or position.distance_to(who.global_position + chest) > _reach():
			continue
		if who.has_method("is_invulnerable") and who.is_invulnerable():
			continue
		_struck.append(who)
		who.take_damage(power, position - dir * 12.0, move.kind == "shot" and not move.fx in ["arrow", "knife", "rock"])
		if move.kind == "shot":
			_end()
			return
	if _life >= _long or (move.kind == "shot" and foe_world_blocks()):
		_end()


## Arrows and stones stop at a wall or a house.
func foe_world_blocks() -> bool:
	if Engine.get_physics_frames() % 3 != 0:
		return false
	var q := PhysicsPointQueryParameters2D.new()
	q.position = position + Vector2(0, 14)
	q.collision_mask = Combat.LAYER_WORLD
	return not get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()


func _end() -> void:
	if move.has("leaves") and is_instance_valid(foe):
		_layer.add_child(FoeField.create(foe, {"fx": "spit", "radius": 26.0, "seconds": move.leaves, "power": 0.25}, position + Vector2(0, 14), 0.0))
	elif move.has("burst"):
		Fx.strip(_layer, move.burst, position + Vector2(0, 8), 70.0 * float(move.get("size", 1.0)) * (1.6 if move.burst == "burst" else 1.0))
	elif move.kind == "shot":
		Fx.anim(_layer, "puff", position, 0, 0.6)
	queue_free()
