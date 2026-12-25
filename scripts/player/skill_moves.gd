class_name SkillMoves
extends RefCounted
## Blink, and what the spells have in common. The spells of the Archmage and
## the Necromancer are in path_moves.gd.
## Names and numbers shown to the player are in data/progression/skills.json;
## keep the two in step. `pw` is the skill's strength from its rank.

const GOLD := Color(1.0, 0.85, 0.5)


## Returns false for a skill it does not know.
static func use(p: Player, id: String) -> bool:
	var pw := p._power
	var at := p.global_position
	match id:
		"blink":
			SkillFx.flash(p._fx_parent(), at)
			var far := 210.0 if Progression.is_awake("blink") else 140.0
			p.global_position = reachable(p, at + p.aim * far, far)
			p._invuln = maxf(p._invuln, 0.35)
			SkillFx.flash(p._fx_parent(), p.global_position)
			AudioManager.play_sfx(&"cast")
		_:
			return PathMoves.use(p, id)
	return true


# --- helpers ---------------------------------------------------------------------
## Runs something a moment later, if the hero is still standing. Stops while
## the game is paused.
static func later(p: Player, seconds: float, what: Callable) -> void:
	if seconds <= 0.0:
		what.call()
		return
	var id := p.get_instance_id()
	p.get_tree().create_timer(seconds, false, true).timeout.connect(func() -> void:
		var still: Player = instance_from_id(id) as Player
		if still != null and still.is_inside_tree() and still.is_alive():
			what.call())


static func around(p: Player, at: Vector2, reach: float) -> Array:
	return p.get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool:
		return e.is_alive() and e.global_position.distance_to(at) < reach + e.radius)


static func hit_around(p: Player, at: Vector2, reach: float, mult: float, opts: Dictionary) -> void:
	for e in around(p, at, reach):
		p.deal(e, mult, opts)


static func nearest(p: Player, at: Vector2, reach: float, not_these := []) -> Node:
	var best: Node = null
	for e in around(p, at, reach):
		if not not_these.has(e) and (best == null or e.global_position.distance_to(at) < best.global_position.distance_to(at)):
			best = e
	return best


## The furthest open ground towards `to`, so nobody lands in a wall or a lake.
static func reachable(p: Player, to: Vector2, limit: float) -> Vector2:
	var from := p.global_position
	var way := (to - from).limit_length(limit)
	var spot := from
	var steps := maxi(1, int(way.length() / 6.0))
	for i in range(1, steps + 1):
		var next := from + way * i / steps
		var query := PhysicsPointQueryParameters2D.new()
		query.position = next + Vector2(0, -4)
		query.collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER
		if not p.get_world_2d().direct_space_state.intersect_point(query, 1).is_empty():
			break
		spot = next
	return from + (spot - from).limit_length(maxf(0.0, (spot - from).length() - 6.0)) if spot != from + way else spot


static func area(p: Player, at: Vector2, reach: float, seconds: float, interval: float, color: Color, tick: Callable) -> SkillArea:
	var a := SkillArea.create(p._fx_parent(), at, reach, seconds, interval, color, tick)
	a.z_index = 0
	return a


static func scatter(reach: float) -> Vector2:
	return Vector2.from_angle(randf() * TAU) * sqrt(randf()) * reach * Vector2(1, 0.7)


static func shake(p: Player, amount: float) -> void:
	if p.world != null:
		p.world.shake(amount)


static func burst(p: Player, at: Vector2, reach: float, kind: String, count: int, size := 1.6, tint := Color.WHITE) -> void:
	for i in count:
		p._fx(kind, at + Vector2.from_angle(TAU * i / count) * Vector2(reach, reach * 0.65) * randf_range(0.5, 1.0), 0, size, tint)


static func _streak(p: Player, points: PackedVector2Array, width: float, color: Color, time: float) -> Line2D:
	var l := Line2D.new()
	l.points = points
	l.width = width
	l.default_color = color
	l.z_index = 6
	l.antialiased = true
	p._fx_parent().add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 0.0, time)
	tw.tween_callback(l.queue_free)
	return l


## Something dropping out of the sky.
static func fall(p: Player, at: Vector2, color: Color, width := 1.6) -> void:
	var l := _streak(p, PackedVector2Array([Vector2(-7, -26), Vector2.ZERO]), width, color, 0.5)
	l.position = at + Vector2(-34, -130)
	l.create_tween().tween_property(l, "position", at, 0.16)


## A shaft of light.
static func pillar(p: Player, at: Vector2, width: float, time := 0.6) -> void:
	for part in [[1.0, 0.25], [0.55, 0.45], [0.2, 0.8]]:
		var l := _streak(p, PackedVector2Array([at + Vector2(0, -230), at]), width * part[0], Color(1.0, 0.9, 0.6, part[1]), time)
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
	Fx.ring(p._fx_parent(), at, true, width / 16.0, time)
