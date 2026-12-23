class_name Combat
extends RefCounted
## Damage rolls shared by the player and enemies.
## damage = attack x multiplier x 100 / (100 + defense x 4), +-10%, x crit damage on a crit.

## Collision layers (see the godot-scene-design guidance): world geometry and
## NPCs on 1, the player on 2, enemies on 3, water on 5.
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
## Water blocks walking but not arrows.
const LAYER_WATER := 16
## The open gates of a village: only monsters are stopped by it.
const LAYER_WARD := 32


static func roll(attack: float, mult: float, defense: float, crit_rate := 0.0, crit_damage := 1.5,
		rng: RandomNumberGenerator = null) -> Dictionary:
	var r := rng if rng != null else RandomNumberGenerator.new()
	var crit := r.randf() < crit_rate
	var base := attack * mult * 100.0 / (100.0 + maxf(0.0, defense) * 4.0)
	var amount := maxf(1.0, base * r.randf_range(0.9, 1.1) * (crit_damage if crit else 1.0))
	return {"amount": int(round(amount)), "crit": crit}


## Is `point` within `radius` of `origin` and inside a cone of `arc_degrees` around `dir`?
static func in_arc(origin: Vector2, dir: Vector2, point: Vector2, radius: float, arc_degrees: float) -> bool:
	var to := point - origin
	if to.length() > radius:
		return false
	if to.length() < 6.0:
		return true
	return absf(rad_to_deg(dir.angle_to(to))) <= arc_degrees / 2.0
