class_name FoeField
extends Node2D
## Ground that hurts whoever stands in it: poison, a curse, burning tracks.

const EVERY := 0.65

var reach := 30.0
var seconds := 3.0
var power := 1.0
var delay := 0.0
var _t := 0.0
var _next := 0.0
var _sprite: Sprite2D
var _hero: Node
var _tall := false


static func create(by: Enemy, spec: Dictionary, at: Vector2, wait: float) -> FoeField:
	var f := FoeField.new()
	f.position = at
	f.reach = float(spec.radius)
	f.seconds = float(spec.seconds)
	f.power = by.might() * float(spec.power)
	f.delay = wait
	f._hero = by.player()
	f._tall = spec.fx in ["poison", "trail"]
	f._sprite = Fx.still(spec.fx, f.reach * 2.3)
	f._sprite.modulate.a = 0.0
	f.z_as_relative = false
	f.z_index = 2 if f._tall else -1
	return f


func _ready() -> void:
	if _tall:
		_sprite.position.y = -reach * 0.45
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	_t += delta
	var fade := minf(1.0, minf(_t / maxf(0.25, delay), (delay + seconds - _t) / 0.5))
	_sprite.modulate.a = clampf(fade, 0.0, 1.0) * (0.85 if _tall else 1.0) * (0.45 if _t < delay else 1.0)
	_sprite.frame = int(_t / 0.12) % _sprite.hframes if _sprite.hframes != 8 or not _sprite.texture.resource_path.ends_with("spit.png") else mini(7, 1 + int(_t / seconds * 6.0))
	if _t < delay:
		return
	_next -= delta
	if _next <= 0.0:
		_next = EVERY
		for who: Node2D in ([_hero] if is_instance_valid(_hero) and _hero.is_alive() else []) + get_tree().get_nodes_in_group("skeletons"):
			var off := who.global_position - global_position
			if Vector2(off.x, off.y / 0.75).length() < reach:
				who.take_damage(power, global_position + Vector2(0, 1), true)
	if _t >= delay + seconds:
		queue_free()
