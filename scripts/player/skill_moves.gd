class_name SkillMoves
extends RefCounted
## The skills learned in the tree from level 15 on, and the ultimates.
## Names and numbers shown to the player are in data/progression/skills.json;
## keep the two in step. `pw` is the skill's strength from its rank.

const GOLD := Color(1.0, 0.85, 0.5)
const SHADE := Color(0.65, 0.55, 0.95)
const POISON := Color(0.55, 0.85, 0.4)


## Returns false for a skill it does not know.
static func use(p: Player, id: String) -> bool:
	var pw := p._power
	var at := p.global_position
	match id:
		# --- warrior
		"ground_slam":
			AudioManager.play_sfx(&"slam")
			var hit := []
			var dir := p.aim
			for i in 5:
				later(p, 0.06 * i, func() -> void:
					var spot := at + dir * (24.0 + 26.0 * i)
					for e in around(p, spot, 24.0):
						if not hit.has(e):
							hit.append(e)
							p.deal(e, 1.7 * pw, {"stun": 1.0})
					p._fx("puff", spot, 0, 2.2, Color(0.8, 0.7, 0.55)))
			shake(p, 0.5)
		"war_cry":
			p._buff("war_cry", 8.0)
			for e in around(p, at, 180.0):
				if not e is Boss:
					e._set_state(Enemy.State.CHASE)
		"iron_will":
			p._buff("iron_will", 6.0)
		"executioner":
			p.melee(58.0, 200.0, 2.2, {"execute": true, "knockback": 120.0}, 1.4, Color(1, 0.7, 0.6))
		"leaping_cleave":
			p.leap(reachable(p, p._target_point(), 160.0), 0.32, 34.0, func() -> void:
				hit_around(p, p.global_position, 58.0, 2.6 * pw, {"knockback": 140.0, "stun": 0.4})
				p._fx("slash", p.global_position + Vector2(0, -8), p.aim.angle(), 1.7)
				burst(p, p.global_position, 40.0, "puff", 6)
				AudioManager.play_sfx(&"slam")
				shake(p, 0.6))
		"sword_wave":
			var w := p.shoot("wave", p.aim, 2.3)
			w.pierce = true
			w.radius = 20.0
			w.speed = 340.0
			w.max_range = 300.0
			AudioManager.play_swing()
		"kingbreaker":
			p._invuln = maxf(p._invuln, 1.0)
			for blow in [[0.0, 2.5], [0.32, 2.5], [0.75, 4.0]]:
				var last: bool = blow[0] > 0.5
				later(p, blow[0], func() -> void:
					p._power = pw
					p.melee(96.0, 200.0, blow[1], {"knockback": 160.0, "stun": 1.5 if last else 0.3}, 1.3, GOLD if last else Color.WHITE)
					p._power = 1.0
					if last:
						for i in 5:
							p._fx("puff", p.global_position + p.aim * (24.0 + 22.0 * i), 0, 3.0, Color(0.9, 0.75, 0.5))
						AudioManager.play_sfx(&"slam")
					shake(p, 0.9 if last else 0.4))
		# --- archer
		"fan_shot":
			for i in 5:
				p.shoot("arrow", p.aim.rotated((i - 2) * 0.15), 0.9)
			AudioManager.play_sfx(&"bow")
		"snare_trap":
			var trap := area(p, reachable(p, at + p.aim * 26.0, 26.0), 18.0, 20.0, 0.1, Color(0.75, 0.6, 0.4), func(a: SkillArea) -> void:
				var caught := a.enemies()
				if not caught.is_empty():
					p.deal(caught[0], 1.2 * pw, {"stun": 2.5, "knockback": 0.0})
					AudioManager.play_sfx(&"slam")
					p._fx("spark", a.global_position, 0, 2.0)
					a.queue_free())
			trap.solid = 0.35
			AudioManager.play_sfx(&"dodge")
		"hawk_eye":
			p._buff("hawk_eye", 8.0)
		"tumbling_shot":
			var way := p._move_input()
			p._dodge_dir = way.normalized() if way != Vector2.ZERO else -p.aim
			p.state = Player.State.DODGE
			p._state_time = 0.0
			AudioManager.play_sfx(&"dodge")
			var dir := p.aim
			for i in 3:
				later(p, 0.05 + 0.1 * i, func() -> void:
					p.shoot("arrow", dir, 0.9 * pw)
					AudioManager.play_sfx(&"bow"))
		"bursting_arrow":
			var b := p.shoot("arrow", p.aim, 0.0)
			b.data.silent = true
			b._sprite.modulate = Color(1.6, 0.9, 0.5)
			b._sprite.scale *= 1.5
			b.finished.connect(func(spot: Vector2) -> void:
				hit_around(p, spot, 60.0, 2.4 * pw, {"knockback": 120.0, "burn": 2})
				burst(p, spot, 34.0, "fire", 7)
				AudioManager.play_sfx(&"fire")
				shake(p, 0.5))
			AudioManager.play_sfx(&"bow")
		"heartseeker":
			var h := p.shoot("arrow", p.aim, 3.2)
			h.seek = nearest(p, p._target_point(), 260.0)
			h._sprite.modulate = Color(1.7, 0.7, 0.7)
			h.max_range = 620.0
			h.speed = 330.0
			AudioManager.play_sfx(&"bow")
		"storm_of_arrows":
			var over := p._target_point()
			area(p, over, 100.0, 4.0, 0.4, Color(0.95, 0.88, 0.65), func(a: SkillArea) -> void:
				for e in a.enemies():
					p.deal(e, 0.9 * pw, {"knockback": 10.0, "slow": 1.0})
				for i in 9:
					fall(p, a.global_position + scatter(95.0), Color(0.95, 0.9, 0.75))
				AudioManager.play_sfx(&"bow", 0.2))
		# --- mage
		"chain_lightning":
			var from := at + Player.CHEST
			var struck := []
			var next := nearest(p, p._target_point(), 240.0)
			if next == null or next.global_position.distance_to(at) > 260.0:
				bolt(p, from, from + p.aim * 90.0)
			while next != null and struck.size() < 4:
				var chest: Vector2 = next.global_position + Vector2(0, -10)
				bolt(p, from, chest)
				struck.append(next)
				var here: Vector2 = next.global_position
				p.deal(next, 1.5 * pw, {"stun": 0.3})
				from = chest
				next = nearest(p, here, 130.0, struck)
			AudioManager.play_sfx(&"ice")
		"blink":
			p._fx("puff", at, 0, 1.6, Color(0.6, 0.7, 1.0))
			p.global_position = reachable(p, at + p.aim * 140.0, 140.0)
			p._invuln = maxf(p._invuln, 0.35)
			Fx.ring(p._fx_parent(), p.global_position, false, 1.8, 0.35)
			AudioManager.play_sfx(&"cast")
		"wall_of_fire":
			var side := p.aim.orthogonal() * 150.0
			var wall := area(p, at + p.aim * 64.0 - side / 2.0, 14.0, 5.0, 0.5, Color(1.0, 0.45, 0.15), func(a: SkillArea) -> void:
				for e in a.enemies():
					p.deal(e, 0.6 * pw, {"burn": 2, "knockback": 20.0})
				for i in 8:
					var f := Fx.anim(p._fx_parent(), "fire", a.global_position + a.line * (i + 0.5) / 8.0, -PI / 2, 1.8, Color.WHITE, 9.0)
					f.z_index = 2)
			wall.line = side
			AudioManager.play_sfx(&"fire")
		"arcane_surge":
			p._buff("arcane_surge", 8.0)
		"frozen_ring":
			hit_around(p, at, 92.0, 1.8 * pw, {"stun": 2.0, "slow": 4.0, "knockback": 0.0})
			for i in 10:
				p._fx("ice", at + Vector2.from_angle(TAU * i / 10) * Vector2(62, 44), 0, 0.9)
			AudioManager.play_sfx(&"ice")
			shake(p, 0.4)
		"arcane_beam":
			var beam := area(p, at, 9.0, 3.0, 0.3, Color(0.55, 0.6, 1.0), func(a: SkillArea) -> void:
				for e in a.enemies():
					p.deal(e, 0.3 * pw, {"knockback": 6.0}))
			beam.solid = 0.5
			beam.line = p.aim * 240.0
			beam.z_index = 4
			beam.on_draw = func(a: SkillArea, _delta: float) -> void:
				if not p.is_alive():
					a.queue_free()
					return
				if not p.use_test_input:
					p._face_attack(p._mouse_aim())
				a.global_position = p.global_position + Vector2(0, -16)
				a.line = p.aim * 240.0
			AudioManager.play_sfx(&"cast")
		"starfall":
			for i in 7:
				later(p, 0.28 * i, func() -> void:
					var near := around(p, p.global_position, 190.0)
					var spot: Vector2 = near.pick_random().global_position if not near.is_empty() else p.global_position + scatter(130.0)
					fall(p, spot, Color(1.0, 0.6, 0.3), 5.0)
					later(p, 0.16, func() -> void:
						hit_around(p, spot, 60.0, 10.0 / 7.0 * pw, {"burn": 2, "knockback": 60.0})
						burst(p, spot, 30.0, "fire", 6)
						AudioManager.play_sfx(&"fire", 0.1)
						shake(p, 0.5)))
		# --- assassin
		"throwing_knives":
			for i in 3:
				var k := p.shoot("arrow", p.aim.rotated((i - 1) * 0.16), 0.8)
				k._sprite.scale *= Vector2(0.65, 1.2)
				k._sprite.modulate = Color(1.2, 1.2, 1.35)
				k.speed = 520.0
				k.max_range = 230.0
			AudioManager.play_swing()
		"smoke_bomb":
			p.buffs["hidden"] = 3.0
			p._guaranteed_crit = 3.0
			burst(p, at, 26.0, "puff", 10, 2.6, Color(0.55, 0.55, 0.6))
			for e in around(p, at, 400.0):
				if not e is Boss:
					e._set_state(Enemy.State.RETURN)
			AudioManager.play_sfx(&"dodge")
		"death_mark":
			var marked := nearest(p, p._target_point(), 220.0)
			if marked != null:
				p.mark = {"enemy": marked, "damage": 0.0, "left": 4.0}
				Fx.ring(p._fx_parent(), marked.global_position, false, 1.6, 0.6)
			AudioManager.play_sfx(&"cast")
		"phantom_rush":
			var end := reachable(p, at + p.aim * 170.0, 170.0)
			for e in p.get_tree().get_nodes_in_group("enemies"):
				if e.is_alive() and Geometry2D.get_closest_point_to_segment(e.global_position, at, end).distance_to(e.global_position) < 24.0 + e.radius:
					p.deal(e, 2.0 * pw, {})
			p._invuln = maxf(p._invuln, 0.35)
			for i in 5:
				p._fx("slash", at.lerp(end, i / 4.0) + Vector2(0, -12), p.aim.angle(), 0.8, SHADE)
			p.leap(end, 0.14, 0.0)
			AudioManager.play_swing()
		"poisoned_blades":
			p._buff("poisoned_blades", 8.0)
		"shadow_double":
			p._buff("shadow_double", 6.0)
			p.show_double()
		"thousand_cuts":
			p._invuln = 1.5
			p.buffs["vanished"] = 1.25
			for i in 10:
				later(p, 0.12 * i, func() -> void:
					hit_around(p, p.global_position, 130.0, 0.95 * pw, {"knockback": 0.0, "stun": 0.25})
					for j in 4:
						p._fx("slash", p.global_position + scatter(80.0), randf() * TAU, 0.8, SHADE)
					AudioManager.play_swing())
		# --- paladin
		"hammer_of_light":
			var m := p.shoot("hammer", p.aim, 1.5, {"holy": true})
			m.pierce = true
			m.radius = 12.0
			m.speed = 330.0
			m.max_range = 190.0
			m.home = p
			AudioManager.play_swing()
		"judgement":
			var spot := p._target_point()
			hit_around(p, spot, 60.0, 1.9 * pw, {"stun": 1.0, "holy": true})
			pillar(p, spot, 34.0)
			shake(p, 0.4)
			AudioManager.play_sfx(&"cast")
		"renewal":
			p.heal(p.max_hp() * 0.4 * pw)
			Fx.ring(p._fx_parent(), at, true, 2.4, 0.7)
			AudioManager.play_sfx(&"heal")
		"retribution":
			p._buff("retribution", 6.0)
		"blessed_charge":
			var stop := reachable(p, at + p.aim * 150.0, 150.0)
			for e in p.get_tree().get_nodes_in_group("enemies"):
				if e.is_alive() and Geometry2D.get_closest_point_to_segment(e.global_position, at, stop).distance_to(e.global_position) < 28.0 + e.radius:
					p.deal(e, 2.2 * pw, {"knockback": 200.0, "stun": 0.4, "holy": true})
			p._invuln = maxf(p._invuln, 0.3)
			for i in 4:
				Fx.ring(p._fx_parent(), at.lerp(stop, i / 3.0), true, 1.4, 0.45)
			p.leap(stop, 0.24, 0.0)
			AudioManager.play_sfx(&"dodge")
		"sanctuary":
			var dome := area(p, at, 70.0, 5.0, 0.05, GOLD, func(a: SkillArea) -> void:
				for e in a.enemies():
					if not e is Boss:
						e.velocity = (e.global_position - a.global_position).normalized() * 260.0
						e._stun = maxf(e._stun, 0.1))
			dome.add_to_group("sanctuary")
			Fx.ring(p._fx_parent(), at, true, 3.0, 0.7)
			AudioManager.play_sfx(&"heal")
		"verdict_of_dawn":
			p._invuln = maxf(p._invuln, 1.0)
			pillar(p, at, 70.0, 0.9)
			later(p, 0.35, func() -> void:
				hit_around(p, p.global_position, 140.0, 8.0 * pw, {"stun": 1.5, "knockback": 140.0, "holy": true})
				p.heal(p.max_hp() * 0.3)
				for i in 3:
					Fx.ring(p._fx_parent(), p.global_position, true, 3.0 + i * 1.6, 0.6 + i * 0.15)
				AudioManager.play_sfx(&"slam")
				shake(p, 1.0))
		_:
			return false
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


## A jagged flash of lightning.
static func bolt(p: Player, from: Vector2, to: Vector2) -> void:
	var pts := PackedVector2Array([from])
	var side := (to - from).orthogonal().normalized()
	for i in range(1, 7):
		pts.append(from.lerp(to, i / 7.0) + side * randf_range(-7, 7))
	pts.append(to)
	_streak(p, pts, 5.0, Color(0.5, 0.65, 1.0, 0.5), 0.3)
	_streak(p, pts, 1.6, Color(0.92, 0.96, 1.0), 0.3)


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
