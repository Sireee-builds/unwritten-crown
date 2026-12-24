class_name SurgeAura
extends Node2D
## The spiral of light around the mage while Arcane Surge lasts.

var _t := 0.0
var _p: Player
var _parts: Array[Sprite2D] = []


static func wear(p: Player) -> void:
	for old in p.get_children():
		if old is SurgeAura:
			old.queue_free()
	var a := SurgeAura.new()
	a._p = p
	p.add_child(a)


func _ready() -> void:
	for behind in [true, false]:
		var s := Sprite2D.new()
		s.texture = load("res://assets/fx/surge_aura.png")
		s.hframes = 8
		Hd.fit(s, 1.0 / GreatFx.DOT)
		s.position = Vector2(0, -36)
		s.show_behind_parent = behind
		s.modulate.a = 1.0 if behind else 0.35
		add_child(s)
		_parts.append(s)
	show_behind_parent = false
	_parts[0].z_index = -1


func _process(delta: float) -> void:
	_t += delta
	var left := float(_p.buffs.get("arcane_surge", 0.0))
	if left <= 0.0 or not _p.is_alive():
		queue_free()
		return
	modulate.a = minf(clampf(_t / 0.25, 0.0, 1.0), clampf(left / 0.4, 0.0, 1.0)) * (0.55 + 0.45 * sin(_t * 14.0) if left < 1.5 else 1.0) * _p.rig.modulate.a
	for s in _parts:
		s.frame = int(_t * 10.0) % 8
	if randf() < delta * 22.0:
		Sparks.on(_p._fx_parent()).spray(_p.global_position + Vector2(randf_range(-20, 20), 0), 1, 2.0, [PathMoves.GOLD, PathMoves.BLUE], 0.9, 46.0)
