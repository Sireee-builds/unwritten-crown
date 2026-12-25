class_name PathMoves
extends RefCounted
## The skills of the two paths of the mage from level 15 up: the Archmage's
## elements and the Necromancer's dead. Names and numbers shown to the player
## are in data/progression/skills.json; keep the two in step.

const CURSE_SECONDS := 6.0
const CURSE_WEAK := 0.3    # how much weaker the cursed strike
const CURSE_HURTS := 0.25  # how much more every blow hurts them
const FROZEN := 2.0
const BURSTS := 5          # bodies that burst at once
const BURSTS_AWAKE := 8
const REACH := 200.0
const BONE := Color(0.93, 0.89, 0.78)
const VIOLET := Color(0.7, 0.36, 1.0)
const SOUL := Color(0.62, 1.0, 0.6)
const ICE := Color(0.72, 0.92, 1.0)
const GOLD := Color(1.0, 0.84, 0.43)
const BLUE := Color(0.47, 0.75, 1.0)
const EMBER := Color(1.0, 0.62, 0.26)
const EARTH := Color(0.29, 0.23, 0.21)
const ELEMENTS := {  # what an Astral Sage mixes
	"firebolt": "fire", "meteor": "fire", "wall_of_fire": "fire", "ice_shard": "ice", "frozen_ring": "ice", "chain_lightning": "lightning",
	"arcane_beam": "star", "starfall": "star",
}
const MIX_SECONDS := 6.0
const MIX_BONUS := 0.25
const SOUL_HEAL := 0.04    # of the hero's health for each kill of a Soul Sovereign
const SPLASH := 0.4        # of the basic attack, around what a star or a soul hits


## Returns false for a skill it does not know.
static func use(p: Player, id: String) -> bool:
	var pw := p._power
	match id:
		"chain_lightning":
			_chain(p, pw)
		"frozen_ring":
			_freeze(p, pw)
		"arcane_surge":
			_surge(p)
		"wall_of_fire":
			_wall(p, pw)
		"arcane_beam":
			ArcaneBeam.cast(p, pw)
		"starfall":
			p._invuln = maxf(p._invuln, 1.1)
			Starfall.call_down(p, pw)
		"life_drain":
			LifeDrain.cast(p, pw)
		"bone_spear":
			_spear(p, pw)
		"curse_of_decay":
			Reaper.call_up(p, SkillMoves.reachable(p, p._target_point(), REACH), pw)
		"corpse_explosion":
			_burst(p, pw)
		"wraith_form":
			WraithForm.take(p, pw)
		"army_of_the_dead":
			p._invuln = maxf(p._invuln, 1.1)
			DeadGate.open(p, pw)
		_:
			return false
	return true


# --- what the hero does from level 30 ------------------------------------------------
## The ball of light an Astral Sage or a Soul Sovereign throws instead.
static func ball(caster: bool) -> String:
	if caster and Progression.knows("astral_sage"):
		return "star"
	if caster and Progression.knows("soul_sovereign"):
		return "skull"
	return "light" if caster else "bolt"


## It bursts on what it hits, and those close by feel it too.
static func bursts(p: Player, b: Projectile, kind: String) -> void:
	b.hit_enemy.connect(func(e: Enemy, _b: Projectile) -> void:
		for other: Enemy in SkillMoves.around(p, e.global_position, 34.0):
			if other != e:
				p.deal(other, b.data.mult * SPLASH, {"basic": true, "knockback": 15.0}))
	b.finished.connect(func(at: Vector2) -> void:
		var air := p._fx_parent()
		var star := kind == "star"
		GreatFx.put(air, "zap" if star else "bone_shards", at).scale *= 0.9 if star else 0.75
		Sparks.on(air).spray(at, 18, 105.0, [GOLD, BLUE, Color.WHITE] if star else [VIOLET, SOUL, BONE], 0.6)
		GreatFx.glow(p.world, at, Color(0.6, 0.75, 1.0) if star else Color(0.7, 0.45, 1.0), 0.8, 0.7, 0.03, 0.3)
		if not star:  # the soul goes on its way
			var soul := Sprite2D.new()
			soul.texture = load("res://assets/fx/soul_skull.png")
			Hd.fit(soul, 1.0 / GreatFx.DOT)
			soul.position = at
			air.add_child(soul)
			var tw := soul.create_tween().set_parallel()
			tw.tween_property(soul, "position:y", at.y - 30.0, 0.7).set_ease(Tween.EASE_OUT)
			tw.tween_property(soul, "modulate:a", 0.0, 0.5).set_delay(0.2)
			tw.chain().tween_callback(soul.queue_free))


## Two different elements one after the other: for a while everything hits harder.
static func mix(p: Player, id: String) -> void:
	if not ELEMENTS.has(id) or not Progression.knows("astral_sage"):
		return
	if p.element != "" and p.element != ELEMENTS[id] and p.cooldown_left("_element") > 0.0:
		p.buffs["elements"] = MIX_SECONDS
	p.element = ELEMENTS[id]
	p.cooldowns["_element"] = MIX_SECONDS + 2.0


## A kill of the Soul Sovereign, by their own hand or by that of the dead.
static func reap(p: Player, at: Vector2) -> void:
	if not Progression.knows("soul_sovereign"):
		return
	p.heal(p.max_hp() * SOUL_HEAL)
	for s: Skeleton in Skeleton.all(p):
		s.mend(0.1)
	var s := Sparks.on(p._fx_parent())
	for i in 7:
		s.send(at + SkillMoves.scatter(10.0) + Vector2(0, -12), p.global_position + Vector2(0, -20), randf_range(0.35, 0.6), SOUL)


## The bodies in reach, those nearest to where the hero points first.
static func bodies(p: Player) -> Array:
	var aim := p._target_point()
	var found := p.get_tree().get_nodes_in_group("enemies").filter(func(e: Enemy) -> bool: return e.is_body() and e.global_position.distance_to(p.global_position) < REACH + 20.0)
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(aim) < b.global_position.distance_squared_to(aim))
	return found.slice(0, BURSTS_AWAKE if Progression.is_awake("corpse_explosion") else BURSTS)


# --- the Archmage --------------------------------------------------------------------
## Lightning runs from one to the next and holds them, then goes off in all at once.
static func _chain(p: Player, pw: float) -> void:
	var struck := []
	var next := SkillMoves.nearest(p, p._target_point(), 240.0)
	if next != null and next.global_position.distance_to(p.global_position) > 260.0:
		next = null
	var hand := p.palm()
	if next == null:
		Bolt.strike(p._fx_parent(), hand, p.global_position + Player.CHEST + p.aim * 104.0, 0.35)
	while next != null and struck.size() < 4 + int(Progression.modifier("lightning_jumps")) + (2 if Progression.is_awake("chain_lightning") else 0):
		struck.append(next)
		next = SkillMoves.nearest(p, struck.back().global_position, 130.0, struck)
	AudioManager.play_take("lightning", 1.0, &"ice")
	GreatFx.glow(p.world, hand, Color(0.5, 0.7, 1.0), 1.4, 0.9, 0.04, 0.6)
	var links := struck.size()
	for i in links:
		var e: Enemy = struck[i]
		var from: Node2D = struck[i - 1] if i > 0 else p
		SkillMoves.later(p, 0.09 * i, func() -> void:
			if not is_instance_valid(e) or not is_instance_valid(from):
				return
			var link := Bolt.strike(p._fx_parent(), hand if from == p else from.global_position + Vector2(0, -16), e.global_position + Vector2(0, -14), 0.75 - 0.09 * i)
			link.from = from
			link.to = e
			_shock(p, e.global_position + Vector2(0, -14), 14)
			if e.is_alive():
				p.deal(e, 0.6 * pw, {"stun": 0.8, "knockback": 0.0}))
	SkillMoves.later(p, 0.78, func() -> void:
		for e: Variant in struck:
			if is_instance_valid(e) and (e.is_alive() or e.is_body()):
				_shock(p, e.global_position + Vector2(0, -14), 24)
				GreatFx.glow(p.world, e.global_position, Color(0.55, 0.75, 1.0), 1.1, 1.0, 0.03, 0.35)
				if e.is_alive():
					p.deal(e, 0.9 * pw, {"stun": 0.3, "knockback": 70.0})
		if not struck.is_empty():
			SkillMoves.shake(p, 0.5)
			AudioManager.play_take("lightning", 1.25, &"ice"))


static func _shock(p: Player, at: Vector2, count: int) -> void:
	GreatFx.put(p._fx_parent(), "zap", at)
	Sparks.on(p._fx_parent()).spray(at, count, 110.0, [Color(1.0, 0.94, 0.67), BLUE, Color.WHITE], 0.6, 20.0, 120.0)


## Frost runs out over the ground, and spires of ice shut in everyone it reaches.
static func _freeze(p: Player, pw: float) -> void:
	var at := p.global_position
	var ground := p.get_parent()
	var wide := 1.34 if Progression.is_awake("frozen_ring") else 1.0
	var caught := SkillMoves.around(p, at, 108.0 * wide)
	var frost := GreatFx.put(ground, "frost", at, FROZEN + 0.9)
	frost.z_index = GreatFx.UNDER
	frost.create_tween().tween_property(frost, "scale", Vector2.ONE * GreatFx.DOT * 1.75 * wide, 0.25).from(Vector2.ONE * GreatFx.DOT * 0.4).set_ease(Tween.EASE_OUT)
	Sparks.on(p._fx_parent()).ring(at, 18.0, 330.0, Color(0.93, 0.98, 1.0), 2.0, 0.35).ring(at, 10.0, 290.0, BLUE, 1.5, 0.35).spray(at, 40, 190.0, [ICE, Color.WHITE], 0.7)
	for e: Enemy in caught:
		IceSpire.grow(p, e, e.global_position, 1.0, at.distance_to(e.global_position) / 420.0)
	for i in 9:  # and some that stand empty, so that the ring closes
		var spot := at + Vector2.from_angle(TAU * i / 9.0 + 0.3) * Vector2(80, 54) * wide * randf_range(0.88, 1.06)
		if not caught.any(func(e: Enemy) -> bool: return e.global_position.distance_to(spot) < 26.0):
			IceSpire.grow(p, null, spot, randf_range(0.5, 0.72), 0.17 + randf() * 0.06)
	for e: Enemy in caught:
		p.deal(e, 1.8 * pw, {"stun": FROZEN, "slow": FROZEN + 2.0, "knockback": 0.0})
	GreatFx.flash(p, Color(0.88, 0.96, 1.0), 0.32, 0.22)
	GreatFx.glow(p.world, at, Color(0.5, 0.78, 1.0), 2.8, 0.9, 0.05, FROZEN)
	SkillMoves.shake(p, 0.6)
	AudioManager.play_take("frost_ring", 1.0, &"ice")
	SkillMoves.later(p, FROZEN + 0.1, func() -> void:
		SkillMoves.shake(p, 0.45)
		AudioManager.play_take("ice_shatter", 0.95, &"ice"))


static func _surge(p: Player) -> void:
	AudioManager.play_take("power_up")
	p._buff("arcane_surge", 12.0 if Progression.is_awake("arcane_surge") else 8.0)
	SurgeAura.wear(p)
	GreatFx.put(p.get_parent(), "star_circle", p.global_position, 1.3).z_index = GreatFx.UNDER
	GreatFx.glow(p.world, p.global_position, Color(0.55, 0.62, 1.0), 1.8, 1.0, 0.1, 1.2)
	Sparks.on(p._fx_parent()).ring(p.global_position, 6.0, 170.0, BLUE, 1.6, 0.4).spray(p.global_position, 34, 60.0, [GOLD, BLUE], 1.0, 90.0)


## Two dragons of fire rise and breathe over a line of old stones.
static func _wall(p: Player, pw: float) -> void:
	var at := SkillMoves.reachable(p, p._target_point(), 170.0)
	var ground := p.get_parent()
	var more := 2.0 if Progression.is_awake("wall_of_fire") else 0.0  # seconds
	var wall := GreatFx.put(ground, "fire_wall", at, 5.0 + more, 126.0)
	wall._shuts = true
	for i in 5:  # more flames between them
		var fire := GreatFx.put(ground, "meteor_fire", at + Vector2(-38 + 19 * i, -2.0 - 2.0 * (i % 2)), 4.6 + more, 66.0)
		fire._t = randf() * 0.4
	var burning := SkillMoves.area(p, at + Vector2(-60, 0), 21.0, 4.8 + more, 0.5, Color.WHITE, func(a: SkillArea) -> void:
		for e in a.enemies():
			p.deal(e, 0.6 * pw, {"burn": 2, "knockback": 20.0})
		Sparks.on(p._fx_parent()).spray(at + Vector2(randf_range(-50, 50), -14), 9, 26.0, [GOLD, EMBER, BLUE], 1.0, 60.0))
	burning.line = Vector2(120, 0)
	burning.visible = false
	burning._next = 0.3
	GreatFx.glow(p.world, at, Color(1.0, 0.55, 0.22), 2.4, 1.0, 0.3, 5.0 + more)
	Sparks.on(p._fx_parent()).spray(at, 60, 150.0, [GOLD, EMBER, EARTH], 0.9, 110.0, 260.0, 1.0, 0.2)
	SkillMoves.shake(p, 0.5)
	AudioManager.play_take("dragon_wall", 1.0, &"fire")


# --- the Necromancer -----------------------------------------------------------------
## Bones gather into a spear beside the hero, and it goes through everyone in its way.
static func _spear(p: Player, pw: float) -> void:
	var wait := Sprite2D.new()
	wait.texture = load("res://assets/fx/bone_spear.png")
	wait.hframes = 8
	Hd.fit(wait, 1.0 / GreatFx.DOT)
	wait.position = p.palm() - p.global_position + p.aim * 15.0
	wait.rotation = p.aim.angle()
	wait.z_index = 5
	p.add_child(wait)
	var tw := wait.create_tween()
	tw.tween_property(wait, "scale:x", GreatFx.DOT, 0.26).from(0.02).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(wait, "frame", 5, 0.26)
	var air := p._fx_parent()
	var s := Sparks.on(air)
	for i in 20:
		var off := Vector2.from_angle(randf() * TAU) * randf_range(18, 40)
		s.send(p.global_position + wait.position + off, p.global_position + wait.position, randf_range(0.15, 0.28), [BONE, VIOLET, SOUL].pick_random())
	SkillMoves.later(p, 0.3, func() -> void:
		wait.queue_free()
		var spear := p.shoot("spear", p.aim, 0.0, {"knockback": 90.0, "stun": 0.3})
		spear.data.mult = 2.3 * pw  # of the moment it was cast
		spear._sprite.position.x += 15.0  # where it was waiting, before the palm
		spear.pierce = true
		spear.max_range = 380.0
		spear.hit_enemy.connect(func(e: Enemy, _b: Projectile) -> void:
			var at := e.global_position + Vector2(0, -14)
			GreatFx.put(air, "bone_shards", at)
			Sparks.on(air).spray(at, 22, 140.0, [BONE, VIOLET, BONE], 0.8, 40.0, 220.0, 1.4)
			SkillMoves.shake(p, 0.3))
		spear.finished.connect(func(at: Vector2) -> void: GreatFx.put(air, "bone_shards", at))
		if Progression.is_awake("bone_spear"):  # two smaller ones beside it
			for turn: float in [-0.2, 0.2]:
				var small := p.shoot("spear", p.aim.rotated(turn), 0.0, {"knockback": 40.0})
				small.data.mult = 0.9 * pw
				small._sprite.scale *= 0.66
				small.pierce = true
				small.max_range = 320.0
		GreatFx.glow(p.world, p.global_position, Color(0.7, 0.45, 1.0), 1.0, 0.8, 0.03, 0.4)
		AudioManager.play_take("bone_snap", 1.0, &"bow")
		AudioManager.play_swing())


## The fallen swell with stolen souls and burst; whoever dies of it bursts as well.
static func _burst(p: Player, pw: float) -> void:
	var found := bodies(p)
	for i in found.size():
		swell(p, found[i], pw, 0.45 + 0.13 * i, 1)


static func swell(p: Player, e: Enemy, pw: float, seconds: float, again: int) -> void:
	var at := e.global_position
	GreatFx.put(p.get_parent(), "soul_circle", at, seconds + 0.25).z_index = GreatFx.UNDER
	GreatFx.glow(p.world, at, Color(0.7, 0.45, 1.0), 0.9, 1.1, seconds, 0.2)
	var s := Sparks.on(p._fx_parent())
	for i in 16:
		s.send(at + Vector2.from_angle(randf() * TAU) * randf_range(26, 48), at + Vector2(0, -5), randf_range(0.2, seconds), [VIOLET, SOUL].pick_random())
	var tw := e.create_tween()
	tw.tween_property(e._sprite, "scale", Vector2.ONE * e._size * 1.18, seconds).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(e._sprite, "modulate", Color(1.7, 1.3, 2.1), seconds)
	SkillMoves.later(p, seconds, func() -> void:
		if is_instance_valid(e) and e.is_body():
			e._sprite.scale = Vector2.ONE * e._size
			e.spend_body()
			_explode(p, at, pw, again))


static func _explode(p: Player, at: Vector2, pw: float, again: int) -> void:
	var air := p._fx_parent()
	var stain := GreatFx.put(p.get_parent(), "stain", at, 4.0)
	stain.z_index = GreatFx.UNDER
	var bones := GreatFx.put(air, "bone_shards", at + Vector2(0, -15))
	bones.scale *= 1.5
	GreatFx.put(air, "soul_burst", at + Vector2(0, -40)).scale *= 1.05
	Sparks.on(air).ring(at, 10.0, 260.0, Color(0.93, 0.82, 1.0), 2.0, 0.42).ring(at, 5.0, 235.0, SOUL, 1.2, 0.42) \
		.spray(at + Vector2(0, -10), 70, 165.0, [BONE, VIOLET, SOUL, Color(0.47, 0.06, 0.09)], 1.2, 85.0, 260.0, 1.3)
	GreatFx.glow(p.world, at, Color(0.74, 0.47, 1.0), 2.0, 1.2, 0.03, 0.7)
	SkillMoves.shake(p, 0.7)
	AudioManager.play_take("soul_burst", 1.0, &"slam")
	AudioManager.play_take("bone_snap", 0.85)
	for e: Enemy in SkillMoves.around(p, at, 66.0):
		p.deal(e, 2.2 * pw, {"knockback": 130.0, "stun": 0.4})
		if again > 0 and not e.is_alive():
			SkillMoves.later(p, 0.35, func() -> void:
				if is_instance_valid(e) and e.is_body():
					swell(p, e, pw, 0.35, again - 1))
