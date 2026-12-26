class_name GuildMoves
extends RefCounted
## What the adventurers' blows, skills and ultimates do, and when each of them is worth it
## (docs/GUILD_WORDS.md). Times are in ticks of 1/15 of a second, as everything was drawn;
## places in the drawings are in dots from the feet, the figure looking to the right.

const POWER := 0.85  # of the hero's own strength, a plain blow
const SHARE := 0.085  # of a foe's life, for those whom nobody has hired
const GREAT_REST := 90.0
const RESTS := {"cleave": 9.0, "war_cry": 22.0, "ground_breaker": 13.0, "shadow_step": 10.0, "poisoned_blades": 11.0, "smoke": 24.0, "mend": 7.0, "circle_of_light": 18.0, "second_breath": 30.0,
	"split_arrow": 8.0, "pinning_shot": 11.0, "arrow_rain": 16.0, "shield_wall": 18.0, "challenge": 13.0, "shield_bash": 9.0, "whirl": 9.0, "leap": 11.0, "flurry": 12.0,
	"chain_spark": 8.0, "storm_cloud": 15.0, "gust": 9.0, "fire_bottle": 9.0, "frost_bottle": 13.0, "brave_brew": 30.0}
const HEALS := ["mend", "circle_of_light", "second_breath"]
const TAUNTS := ["war_cry", "challenge"]
const SHELTERS := ["shield_wall", "smoke"]


# --- when ------------------------------------------------------------------------
## The first that fits: [skill, at whom], or nothing: then a plain blow.
static func choose(a: Adventurer) -> Array:
	var foe := a.foe
	var all := a.foes_near(190.0)
	var strong := all.any(func(e: Enemy) -> bool: return Adventurer.is_strong(e))
	var friends := a.friends()
	var great := _great(a, all, friends)
	if great != null and _may(a, "ultimate"):
		return _claim(a, "ultimate", great)
	var hard := all.size() >= 3 or strong
	if not hard and a.who != "liora" and all.size() < 2 and foe.hp < foe.max_hp * 0.4:
		return []  # not worth it
	var close := a.foes_near(48.0)
	match a.who:
		"garrick":
			if hard and _may(a, "war_cry"):
				return _claim(a, "war_cry", a)
			var hitting := all.filter(func(e: Enemy) -> bool: return e.state == Enemy.State.WINDUP and not e is Boss and e.global_position.distance_to(a.global_position) < 125.0)
			if not hitting.is_empty() and _may(a, "ground_breaker"):
				return _claim(a, "ground_breaker", hitting[0])
			if close.size() >= 2 and _may(a, "cleave"):
				return _claim(a, "cleave", foe)
		"nyra":
			if (friends.any(func(f: Node2D) -> bool: return Adventurer.health(f) < 0.35) or friends.any(func(f: Node2D) -> bool: return a.foes_near(50.0, f.global_position).size() >= 3)) and _may(a, "smoke"):
				return _claim(a, "smoke", a)
			if foe.global_position.distance_to(a.global_position) > 60.0 and _may(a, "shadow_step"):
				return _claim(a, "shadow_step", foe)
			if foe.hp > foe.max_hp * 0.55 and (hard or all.size() >= 2) and foe.global_position.distance_to(a.global_position) < 80.0 and _may(a, "poisoned_blades"):
				return _claim(a, "poisoned_blades", foe)
		"liora":
			var fallen := friends.filter(func(f: Node2D) -> bool: return not f.is_alive() and a.foes_near(34.0, f.global_position).is_empty())
			if not fallen.is_empty() and _may(a, "second_breath"):
				return _claim(a, "second_breath", fallen[0])
			var up := friends.filter(func(f: Node2D) -> bool: return f.is_alive())
			if up.filter(func(f: Node2D) -> bool: return Adventurer.health(f) < 0.6 and f.global_position.distance_to(a.global_position) < 85.0).size() >= 2 and _may(a, "circle_of_light"):
				return _claim(a, "circle_of_light", a)
			var worst: Node2D = null
			for f: Node2D in up:
				if Adventurer.health(f) < 0.65 and (worst == null or Adventurer.health(f) < Adventurer.health(worst)):
					worst = f
			if worst != null and _may(a, "mend"):
				return _claim(a, "mend", worst)
		"kestrel":
			var after := all.filter(func(e: Enemy) -> bool: return e.state == Enemy.State.CHASE and not e is Boss and e.prey() is Adventurer and Adventurer.CLOSE[e.prey().who] > 60.0)
			if not after.is_empty() and _may(a, "pinning_shot"):
				return _claim(a, "pinning_shot", after[0])
			var crowd := _crowd(a, all, 62.0)
			if crowd[1] >= 3 and _may(a, "arrow_rain"):
				return _claim(a, "arrow_rain", crowd[0])
			if all.size() >= 2 and _may(a, "split_arrow"):
				return _claim(a, "split_arrow", foe)
		"torren":
			var elsewhere := all.filter(func(e: Enemy) -> bool: return not e.state in [Enemy.State.IDLE, Enemy.State.PATROL] and e.prey() != a and e.global_position.distance_to(a.global_position) < 130.0)
			if not elsewhere.is_empty() and _may(a, "challenge"):
				return _claim(a, "challenge", elsewhere[0])
			if all.any(func(e: Enemy) -> bool: return e.state == Enemy.State.WINDUP and Adventurer.is_strong(e)) and _may(a, "shield_wall"):
				return _claim(a, "shield_wall", foe)
			var winds := close.filter(func(e: Enemy) -> bool: return e.state == Enemy.State.WINDUP and not e is Boss)
			if not winds.is_empty() and _may(a, "shield_bash"):
				return _claim(a, "shield_bash", winds[0])
		"halla":
			if foe._stun > 0.4 and close.has(foe) and _may(a, "flurry"):
				return _claim(a, "flurry", foe)
			if foe.global_position.distance_to(a.global_position) > 70.0 and foe.global_position.distance_to(a.global_position) < 165.0 and _may(a, "leap"):
				return _claim(a, "leap", foe)
			if close.size() >= 2 and _may(a, "whirl"):
				return _claim(a, "whirl", foe)
			if strong and close.has(foe) and _may(a, "flurry"):
				return _claim(a, "flurry", foe)
		"corvin":
			if not close.is_empty() and _may(a, "gust"):
				return _claim(a, "gust", close[0])
			var held := all.filter(func(e: Enemy) -> bool: return e._stun > 0.4 or e._slow > 0.5)
			var many := _crowd(a, all, 50.0)
			if (not held.is_empty() or many[1] >= 3 or strong) and _may(a, "storm_cloud"):
				return _claim(a, "storm_cloud", held[0] if not held.is_empty() else many[0])
			if many[1] >= 2 and _may(a, "chain_spark"):
				return _claim(a, "chain_spark", foe)
		"edda":
			if hard and a.life.now - a._began < 8.0 and _may(a, "brave_brew"):
				return _claim(a, "brave_brew", a)
			var pack := _crowd(a, all, 40.0)
			if pack[1] >= 2 or strong:
				var target: Enemy = pack[0]
				if target.state == Enemy.State.CHASE and not target is Boss and _may(a, "frost_bottle"):
					return _claim(a, "frost_bottle", target)
				if _may(a, "fire_bottle"):
					return _claim(a, "fire_bottle", target)
	return []


## Whom the ultimate is for, null while its moment has not come.
static func _great(a: Adventurer, all: Array, friends: Array) -> Node2D:
	var boss: Enemy = null
	for e: Enemy in all:
		if Adventurer.is_strong(e) and (boss == null or e.max_hp > boss.max_hp):
			boss = e
	match a.who:
		"garrick":
			return a.foe if a.foes_near(95.0).size() >= 4 or (boss != null and boss.hp < boss.max_hp * 0.5 and boss.global_position.distance_to(a.global_position) < 90.0) else null
		"nyra":
			return boss if boss != null and boss.hp > boss.max_hp * 0.5 and boss.global_position.distance_to(a.global_position) < 110.0 else null
		"liora":
			var low := friends.filter(func(f: Node2D) -> bool: return Adventurer.health(f) < 0.4)
			return a if friends.filter(func(f: Node2D) -> bool: return not f.is_alive()).size() >= 2 or low.size() >= mini(3, friends.size()) and low.size() >= 2 else null
		"kestrel":
			return a.foe if all.size() >= 5 or (boss != null and all.size() >= 2) else null
		"torren":
			return a if (boss is Boss and boss.state == Enemy.State.WINDUP and boss.hp < boss.max_hp * 0.8) or friends.filter(func(f: Node2D) -> bool: return Adventurer.health(f) < 0.3).size() >= 2 else null
		"halla":
			return boss if boss != null and (boss._stun > 0.3 or boss._slow > 0.0 or boss.state in [Enemy.State.WINDUP, Enemy.State.RECOVER]) and boss.global_position.distance_to(a.global_position) < 170.0 else null
		"corvin":
			return a if a.foes_near(105.0).size() >= 4 or (boss != null and boss.global_position.distance_to(a.global_position) < 95.0) else null
		"edda":
			return a.foe if all.size() >= 5 or (boss != null and a.friends(60.0).size() < 3) else null
	return null


## The foe with most others around it, and how many they are together.
static func _crowd(a: Adventurer, all: Array, reach: float) -> Array:
	var best: Enemy = a.foe
	var most := 0
	for e: Enemy in all:
		var n := all.filter(func(o: Enemy) -> bool: return o.global_position.distance_to(e.global_position) < reach).size()
		if n > most:
			most = n
			best = e
	return [best, most]


static func _kind(skill: String) -> String:
	return "heal" if skill in HEALS else "taunt" if skill in TAUNTS else "shelter" if skill in SHELTERS else "great" if skill == "ultimate" else skill


## Rested, and nobody else of theirs is just doing the same.
static func _may(a: Adventurer, skill: String) -> bool:
	return a.life.now >= float(a.rests.get(skill, 0.0)) and a.life.is_free(_kind(skill), a)


static func _claim(a: Adventurer, skill: String, at: Node2D) -> Array:
	a.life.claim(_kind(skill), a, 8.0 if skill == "ultimate" else 2.5)
	return [skill, at]


# --- what ------------------------------------------------------------------------
static func start(a: Adventurer, what: String, at: Node2D) -> void:
	if what == "attack":
		_attack(a, at)
	elif what == "ultimate":
		_ultimate(a, at)
	else:
		_skill(a, what, at)


static func _attack(a: Adventurer, e: Enemy) -> void:
	match a.who:
		"garrick":
			_take(a, 6, "heavy_axe")
			a.later(8, func() -> void: _hit(a, _ahead(a, 24.0), 24.0, 1.0))
		"nyra":
			for t: int in [5, 9]:
				_own(a, t, "dagger")
				a.later(t + 1, func() -> void: _stab(a, e, 44.0, 0.52))
		"torren":
			_own(a, 6, "shield_blow")
			a.later(7, func() -> void: _hit(a, _ahead(a, 22.0), 22.0, 1.0, {"push": 30.0, "angers": 4.0}))
		"halla":
			a.later(6, func() -> void:
				AudioManager.play_swing()
				_hit(a, _ahead(a, 34.0), 18.0, 1.0))
		"liora":
			a.later(6, func() -> void: AudioManager.play_sfx(&"cast", 0.1))
			a.later(8, func() -> void: _spark(a, e))
		"kestrel":
			a.later(10, func() -> void:
				AudioManager.play_sfx(&"bow", 0.1)
				_shoot(a, "arrow", Vector2(10, -146), e, 5.0, func() -> void: a.strike(e, 1.0)))
		"corvin":
			_own(a, 7, "wind_shot")
			a.later(7, func() -> void: _shoot(a, "cold_star", Vector2(94, -118), e, 6.0, func() -> void:
				fx(a, "cold_star_hit", _chest(e))
				a.strike(e, 1.0)))
		"edda":
			_throw(a, e, 9, 6.0, func(spot: Vector2) -> void:
				AudioManager.play_guild("bottle")
				fx(a, "alchemy_burst", spot + Vector2(0, -90) * GuildArt.DOT)
				_hit(a, spot, 24.0, 0.85))


static func _skill(a: Adventurer, what: String, at: Node2D) -> void:
	var here := a.global_position
	var spot := at.global_position
	match what:
		# --- Garrick
		"cleave":
			_take(a, 4, "heavy_axe")
			a.later(3, func() -> void:
				fx(a, "cleave_behind", here, -1)
				fx(a, "cleave", here, 1))
			a.later(8, func() -> void:
				AudioManager.play_swing()
				_hit(a, here, 56.0, 1.8, {"push": 40.0}))
		"war_cry":
			_take(a, 6, "power_up")
			a.later(3, func() -> void: fx(a, "war_cry", here, -1))
			a.later(7, func() -> void:
				_anger(a, 150.0, 5.0)
				_cheer(a, 0.2, 9.0)
				a.world.shake(0.2))
		"ground_breaker":
			a.later(6, func() -> void: fx(a, "ground_breaker", here, 1))
			for i in 3:
				_take(a, [6, 10, 13][i], "stone_slam")
				a.later([13, 16, 19][i], func() -> void:
					_hit(a, here + Vector2(a.fig.side() * [40.0, 80.0, 120.0][i], 0), 30.0, 0.95, {"stun": 1.0, "push": 10.0})
					a.world.shake(0.2))
		# --- Nyra
		"shadow_step":
			_take(a, 1, "dark_spell")
			a.later(1, func() -> void: fx(a, "shadow_step", here, 1))
			a.later(5, func() -> void:
				a.safe = true
				a.fig.visible = false)
			a.later(8, func() -> void:
				a.safe = false
				a.fig.visible = true
				if is_instance_valid(at):
					var behind: Vector2 = at.global_position - Vector2(at.facing_vector().x if at.facing_vector().x != 0.0 else 1.0, 0) * (at.radius + 18.0)
					if a.world.is_walkable(behind) or a.world.indoors != "":
						a.global_position = behind
					a.fig.look(at.global_position - a.global_position)
				fx(a, "shadow_step", a.global_position, 1))
			_own(a, 10, "dagger")
			a.later(11, func() -> void: _stab(a, at, 60.0, 2.1))
		"poisoned_blades":
			for t: int in [13, 15]:
				_own(a, t, "dagger")
			a.later(13, func() -> void:
				if is_instance_valid(at):
					fx(a, "poisoned_blades", at.global_position, 1)
					a.strike(at, 1.2, {"burn": 6, "poison": true}))
		"smoke":
			_take(a, 5, "ghost_whisper")
			a.later(3, func() -> void: fx(a, "smoke", here, 1))
			a.later(6, func() -> void:
				GuildLife.raise_shelter(here, 80.0, 0.5, 5.0)
				for e: Enemy in a.foes_near(70.0):
					e.take_hit(1, false, here, 0.0, 0.0 if e is Boss else 0.8, {"minion": true, "slow": 3.0} if a.hired or e.met_the_hero else {"minion": true, "slow": 3.0, "ally": true}))
		# --- Liora
		"mend":
			a.later(2, func() -> void: fx(a, "mend", _where(at, spot), 1))
			a.later(6, func() -> void: _heal(at, 0.3))
		"circle_of_light":
			a.later(3, func() -> void: fx(a, "circle_of_light", here, -1))
			for t: int in [6, 14, 22]:
				a.later(t, func() -> void: _heal_all(a, here, 90.0, 0.12))
		"second_breath":
			a.later(4, func() -> void: fx(a, "second_breath", _where(at, spot), 1))
			a.later(16, func() -> void:
				AudioManager.play_take("power_up")
				if is_instance_valid(at) and at is Adventurer and not at.is_alive():
					at.get_up(0.5))
		# --- Kestrel
		"split_arrow":
			a.later(12, func() -> void:
				AudioManager.play_sfx(&"bow", 0.05)
				fx(a, "split_arrow", here, 1)
				var mine := a.foes_near(210.0).filter(func(e: Enemy) -> bool: return signf(e.global_position.x - here.x) == a.fig.side())
				mine.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.global_position.distance_to(here) < y.global_position.distance_to(here))
				for e: Enemy in mine.slice(0, 3):
					_shoot(a, "magic_arrow", Vector2(66, -142), e, 6.0, func() -> void:
						fx(a, "split_arrow_hit", _chest(e))
						a.strike(e, 1.1)))
		"pinning_shot":
			a.later(15, func() -> void:
				AudioManager.play_sfx(&"bow", 0.05)
				_shoot(a, "magic_arrow", Vector2(10, -146), at, 3.0, func() -> void:
					fx(a, "pinning_shot", at.global_position, 1)
					fx(a, "split_arrow_hit", _chest(at), 2, 0.8)
					AudioManager.play_take("stone_slam", 1.3)
					a.strike(at, 1.4, {"stun": 2.6, "push": 0.0})))
		"arrow_rain":
			for t: int in [8, 13, 18]:
				a.later(t, func() -> void:
					AudioManager.play_sfx(&"bow", 0.1)
					_arrow_up(a))
			a.later(13, func() -> void: fx(a, "arrow_rain", spot, 1))
			for i in 4:
				a.later(22 + i * 6, func() -> void: _hit(a, spot, 72.0, 0.6, {"push": 0.0}))
		# --- Torren
		"shield_wall":
			for t: int in [3, 5]:
				_own(a, t, "shield_blow")
			a.later(3, func() -> void: fx(a, "shield_wall", here, 1))
			a.later(4, func() -> void: GuildLife.raise_shelter(here, 105.0, 0.65, 4.0))
		"challenge":
			for t: int in [3, 7, 11]:
				_own(a, t, "shield_blow")
			a.later(2, func() -> void: fx(a, "challenge", here, -1))
			a.later(5, func() -> void:
				_anger(a, 145.0, 6.0)
				a.rests["_guard"] = a.life.now + 6.0)
		"shield_bash":
			_own(a, 6, "shield_blow")
			a.later(3, func() -> void: fx(a, "shield_bash", here, 1))
			a.later(6, func() -> void: _hit(a, _ahead(a, 24.0), 24.0, 1.4, {"stun": 1.8, "push": 90.0}))
		# --- Halla
		"whirl":
			a.later(2, func() -> void: fx(a, "whirl", here, 1))
			for t: int in [4, 8, 12]:
				a.later(t, func() -> void:
					AudioManager.play_swing()
					_hit(a, here, 46.0, 0.75))
		"leap":
			a.later(3, func() -> void:
				AudioManager.play_swing()
				a.safe = true
				var to := spot - (spot - here).normalized() * 26.0
				if not a.world.is_walkable(to) and a.world.indoors == "":
					to = here
				var t := a.create_tween().set_parallel()
				t.tween_property(a, "global_position", to, 0.5)
				t.tween_method(func(u: float) -> void: a.fig.position.y = -sin(u * PI) * 34.0, 0.0, 1.0, 0.5))
			a.later(11, func() -> void:
				a.safe = false
				a.fig.position.y = 0.0
				fx(a, "leap", a.global_position, 1)
				AudioManager.play_take("stone_slam", 1.15)
				a.world.shake(0.2)
				_hit(a, a.global_position, 44.0, 1.6, {"stun": 0.7, "push": 60.0}))
		"flurry":
			fx(a, "flurry", here, 1)
			for i in 5:
				a.later(3 + i * 3, func() -> void:
					AudioManager.play_swing()
					_stab(a, at, 75.0, 0.62 if i < 4 else 1.1, {"push": 4.0}))
		# --- Corvin
		"chain_spark":
			_take(a, 7, "lightning")
			a.later(7, func() -> void: _chain(a, at))
		"storm_cloud":
			a.later(3, func() -> void: fx(a, "storm_cloud", spot, 1))
			for t: int in [12, 17, 22]:
				_take(a, t, "lightning")
				a.later(t, func() -> void: _hit(a, spot, 52.0, 0.95, {"push": 4.0}))
		"gust":
			a.later(7, func() -> void:
				AudioManager.play_sfx(&"dodge")
				fx(a, "gust", here, 1))
			for i in 3:
				a.later(9 + i * 2, func() -> void: _hit(a, here + Vector2(a.fig.side() * [30.0, 75.0, 120.0][i], 0), 30.0, 0.7, {"push": 130.0, "slow": 2.0}))
		# --- Edda
		"fire_bottle":
			_throw(a, at, 3, 5.0, func(there: Vector2) -> void:
				AudioManager.play_guild("bottle")
				AudioManager.play_sfx(&"fire")
				fx(a, "fire_bottle", there, 1)
				_hit(a, there, 38.0, 1.5, {"burn": 4}))
		"frost_bottle":
			_throw(a, at, 3, 5.0, func(there: Vector2) -> void:
				AudioManager.play_guild("bottle")
				AudioManager.play_sfx(&"ice")
				fx(a, "frost_bottle", there, 1)
				_hit(a, there, 42.0, 1.0, {"stun": 1.4, "slow": 4.0, "push": 0.0}))
		"brave_brew":
			_take(a, 5, "power_up")
			a.later(3, func() -> void: fx(a, "brave_brew", here, -1))
			a.later(7, func() -> void:
				_cheer(a, 0.25, 11.0)
				_heal_all(a, here, 130.0, 0.08))


static func _ultimate(a: Adventurer, at: Node2D) -> void:
	var here := a.global_position
	var spot := at.global_position
	var side := a.fig.side()
	if a.hired:
		a.world.hud.caption("%s: %s" % [a.display_name(), a.about().ultimate.name], 2.2)
	match a.who:
		"garrick":
			spot = here + Vector2(235.0 * GuildArt.DOT * side, 0)
			a.later(3, func() -> void: AudioManager.play_sfx(&"charge"))
			a.later(4, func() -> void: fx(a, "crownbreaker", spot, 1))
			a.later(13, func() -> void:
				AudioManager.play_take("star_blast")
				AudioManager.play_take("stone_slam")
				a.world.shake(0.55)
				_hit(a, spot, 82.0, 5.5, {"stun": 1.6, "push": 70.0}))
		"nyra":
			_take(a, 2, "dark_spell")
			a.later(2, func() -> void: fx(a, "thousand_cuts", spot, 1))
			a.later(4, func() -> void: a.safe = true)
			for i in 6:
				_own(a, 7 + i * 2, "dagger")
				a.later(8 + i * 2, func() -> void: a.strike(at, 0.6, {"push": 0.0}))
			a.later(20, func() -> void:
				a.safe = false
				var beside := spot + Vector2(185.0 * GuildArt.DOT * side, 0)
				if a.world.is_walkable(beside):
					a.global_position = beside)
			a.later(25, func() -> void:
				AudioManager.play_take("star_blast", 1.2)
				AudioManager.play_guild("dagger")
				a.world.shake(0.45)
				a.strike(at, 3.6, {"stun": 1.0}))
		"liora":
			_own(a, 6, "dawnlight")
			a.later(8, func() -> void:
				fx(a, "dawnlight", here, -1, 1.0)
				fx(a, "dawnlight", here, 1, 1.0).modulate.a = 0.3)
			a.later(24, func() -> void:
				for f: Node2D in a.friends(400.0):
					if not f.is_alive() and f is Adventurer:
						f.get_up(0.6)
				_heal_all(a, here, 400.0, 0.7))
		"kestrel":
			_own(a, 2, "falcon_cry")
			for i in 2:
				var way := side if i == 0 else -side
				_own(a, 14 + i * 26, "falcon_dive")
				a.later(14 + i * 26, func() -> void: _falcon(a, spot, way))
				a.later(26 + i * 26, func() -> void:
					fx(a, "great_hunt_claws", spot + Vector2(-30.0 * way, -78.0) * GuildArt.DOT, 2)
					AudioManager.play_guild("dagger")
					a.world.shake(0.4)
					_hit(a, spot, 100.0, 2.7, {"push": 40.0}))
		"torren":
			_own(a, 9, "shield_blow")
			_own(a, 9, "lion_dome")
			a.later(9, func() -> void:
				fx(a, "lions_bastion", here, 1, 1.0, 5.0)
				GuildLife.raise_shelter(here, 115.0, 0.92, 5.0)
				_anger(a, 170.0, 5.0)
				a.world.shake(0.3))
		"halla":
			a.later(11, func() -> void:
				AudioManager.play_swing()
				var s := fx(a, "sun_spear_flies", here + Vector2(70.0 * side, -230.0) * GuildArt.DOT, 2, 1.0, 0.45)
				s.flip_v = true
				s.create_tween().tween_property(s, "position:y", s.position.y - 260.0, 0.45).set_ease(Tween.EASE_IN))
			a.later(13, func() -> void: fx(a, "sun_spear", _where(at, spot), 1))
			a.later(24, func() -> void:
				AudioManager.play_take("star_blast")
				AudioManager.play_take("beam")
				a.world.shake(0.55)
				_hit(a, _where(at, spot), 62.0, 5.8, {"stun": 1.2, "push": 40.0}))
		"corvin":
			a.later(4, func() -> void: fx(a, "eye_of_the_storm", here, 1))
			for i in 6:
				_take(a, 9 + i * 4, "lightning")
				a.later(10 + i * 4, func() -> void:
					a.world.shake(0.12)
					_hit(a, here, 100.0, 0.65, {"push": 0.0}))
			a.later(36, func() -> void:
				AudioManager.play_take("star_blast")
				a.world.shake(0.5)
				_hit(a, here, 105.0, 2.4, {"stun": 1.0, "push": 60.0}))
		"edda":
			spot = here + Vector2(265.0 * GuildArt.DOT * side, 2)
			_own(a, 5, "barrel_fuse")
			a.later(6, func() -> void: _barrel(a, here + Vector2(60.0 * GuildArt.DOT * side, 2), spot))
			a.later(22, func() -> void:
				AudioManager.play_guild("barrel_bang")
				AudioManager.play_sfx(&"slam")
				a.world.shake(0.6)
				fx(a, "the_big_one", spot, 1)
				_hit(a, spot, 88.0, 5.4, {"push": 90.0, "burn": 3}))


# --- pieces ----------------------------------------------------------------------
## Puts an effect at a spot: behind those who stand there (-1), in front of them (1), or in the air (2).
static func fx(a: Adventurer, what: String, at: Vector2, depth := 2, size := 1.0, lasts := 0.0) -> GuildArt.Effect:
	var e := GuildArt.Effect.new(what, a.fig.side() < 0.0, size)
	e.lasts = lasts
	if depth == 2:
		e.position = at
		a.world.fx_layer.add_child(e)
		return e
	e.position = at + Vector2(0, depth * 1.5)  # sorted by where it stands
	a.world.entities.add_child(e)
	return e


static func _dot(a: Adventurer, at: Vector2) -> Vector2:
	return a.global_position + Vector2(at.x * a.fig.side(), at.y) * GuildArt.DOT


static func _ahead(a: Adventurer, far: float) -> Vector2:
	if a.foe != null and is_instance_valid(a.foe):
		return a.global_position + (a.foe.global_position - a.global_position).limit_length(far)
	return a.global_position + Vector2(a.fig.side() * far, 0)


static func _chest(e: Enemy) -> Vector2:
	return e.global_position + Vector2(0, -minf(e.tall() * 0.45, 26.0))


static func _where(at: Variant, else_there: Vector2) -> Vector2:
	return at.global_position if is_instance_valid(at) else else_there


## Hits one foe, if it is still there and near enough.
static func _stab(a: Adventurer, e: Variant, reach: float, mult: float, opts := {}) -> void:
	if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(a.global_position) < reach + e.radius:
		a.strike(e, mult, opts)


static func _hit(a: Adventurer, at: Vector2, reach: float, mult: float, opts := {}) -> void:
	for e: Enemy in a.foes_near(reach, at):
		if not a.life.stands_back(e):
			a.strike(e, mult, opts)


static func _heal(f: Variant, part: float) -> void:
	if not is_instance_valid(f) or not f.is_alive():
		return
	AudioManager.play_sfx(&"heal")
	if f is Player:
		f.heal(f.max_hp() * part)
		Fx.text(f._fx_parent(), f.global_position + Vector2(0, -44), "+%d" % int(f.max_hp() * part), Color("9fdc8a"))
	else:
		f.mend(part)


static func _heal_all(a: Adventurer, at: Vector2, reach: float, part: float) -> void:
	for f: Node2D in a.friends(400.0):
		if f.global_position.distance_to(at) < reach:
			_heal(f, part)


static func _anger(a: Adventurer, reach: float, seconds: float) -> void:
	for e: Enemy in a.foes_near(reach):
		if not a.life.stands_back(e):
			e.provoke(a, seconds)
			if e.state in [Enemy.State.IDLE, Enemy.State.PATROL]:
				e.go_for_the_hero()


static func _cheer(a: Adventurer, more: float, seconds: float) -> void:
	for f: Node2D in a.friends():
		GuildLife.give_cheer("hero" if f is Player else f.who, more, seconds)


static func _take(a: Adventurer, tick: int, key: String) -> void:
	a.later(tick, func() -> void: AudioManager.play_take(key))


static func _own(a: Adventurer, tick: int, key: String) -> void:
	a.later(tick, func() -> void: AudioManager.play_guild(key))


## Something flies to a foe, `ticks` long at the usual distance, and then `lands`.
static func _shoot(a: Adventurer, what: String, from: Vector2, e: Variant, ticks: float, lands: Callable) -> void:
	if not is_instance_valid(e):
		return
	var start := _dot(a, from)
	var to := _chest(e)
	var time := clampf(ticks * GuildArt.TICK * start.distance_to(to) / 110.0, 0.08, 0.5)
	var s := GuildArt.Effect.new(what)
	s.lasts = 2.0
	s.position = start
	s.rotation = (to - start).angle()
	a.world.fx_layer.add_child(s)
	s.create_tween().tween_method(func(u: float) -> void:
		if is_instance_valid(e):
			to = _chest(e)
		s.position = start.lerp(to, u), 0.0, 1.0, time)
	s.get_tree().create_timer(time, false, true).timeout.connect(func() -> void:
		if is_instance_valid(s):
			s.queue_free()
		if is_instance_valid(a) and is_instance_valid(e) and e.is_alive():
			lands.call())


## A bottle in an arc; `lands` is told where it breaks.
static func _throw(a: Adventurer, at: Variant, tick: int, ticks: float, lands: Callable) -> void:
	a.later(tick, func() -> void:
		var start := _dot(a, Vector2(62, -186))
		var to := _where(at, a.global_position + Vector2(a.fig.side() * 60.0, 0))
		var time := clampf(ticks * GuildArt.TICK * start.distance_to(to) / 80.0, 0.2, 0.6)
		var s := fx(a, "flask", start, 2, 1.0, 2.0)
		s.create_tween().tween_method(func(u: float) -> void: s.position = start.lerp(to, u) - Vector2(0, sin(u * PI) * 14.0), 0.0, 1.0, time)
		a.later(time / GuildArt.TICK, func() -> void:
			if is_instance_valid(s):
				s.queue_free()
			lands.call(to)))


static func _arrow_up(a: Adventurer) -> void:
	var s := fx(a, "arrow", _dot(a, Vector2(10, -170)), 2, 1.0, 0.35)
	s.turned = false
	s.rotation = -PI / 2.0 + 0.12 * a.fig.side()
	s.create_tween().tween_property(s, "position", s.position + Vector2(30.0 * a.fig.side(), -250.0), 0.35)


## Liora's plain blow: a small golden light.
static func _spark(a: Adventurer, e: Variant) -> void:
	if not is_instance_valid(e):
		return
	var ball := Sprite2D.new()
	ball.texture = a.world.glow_texture()
	ball.scale = Vector2.ONE * 14.0 / ball.texture.get_width()
	ball.modulate = Color(1.0, 0.86, 0.45, 1.0)
	var lit := CanvasItemMaterial.new()
	lit.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ball.material = lit
	ball.position = _dot(a, Vector2(70, -112))
	a.world.fx_layer.add_child(ball)
	var time := clampf(ball.position.distance_to(e.global_position) / 260.0, 0.1, 0.6)
	var from := ball.position
	ball.create_tween().tween_method(func(u: float) -> void:
		if is_instance_valid(e):
			ball.position = from.lerp(_chest(e), u), 0.0, 1.0, time)
	ball.get_tree().create_timer(time, false, true).timeout.connect(func() -> void:
		if is_instance_valid(ball):
			ball.queue_free()
		if is_instance_valid(a) and is_instance_valid(e) and e.is_alive():
			Sparks.on(a.world.fx_layer).spray(_chest(e), 10, 60.0, [Color(1.0, 0.86, 0.45), Color(1.0, 0.97, 0.8)], 0.4)
			a.strike(e, 0.8))


## From one to the next, up to four.
static func _chain(a: Adventurer, first: Variant) -> void:
	if not is_instance_valid(first):
		return
	var hit := []
	var next: Enemy = first
	while next != null and hit.size() < 4:
		hit.append(next)
		var best: Enemy = null
		for e: Enemy in a.foes_near(85.0, next.global_position):
			if not e in hit and not a.life.stands_back(e) and (best == null or e.global_position.distance_to(next.global_position) < best.global_position.distance_to(next.global_position)):
				best = e
		next = best
	for i in hit.size():
		a.later(i * 3 + 0.1, func() -> void:
			var e: Variant = hit[i]
			if not is_instance_valid(e):
				return
			var from := _dot(a, Vector2(88, -128)) if i == 0 or not is_instance_valid(hit[i - 1]) else _chest(hit[i - 1])
			var to := _chest(e)
			var bolt := fx(a, "spark_bolt", (from + to) / 2.0)
			bolt.turned = false
			bolt.rotation = (to - from).angle()
			bolt.scale.x = from.distance_to(to) / (260.0 * GuildArt.DOT) * bolt.scale.x
			fx(a, "spark_node", to)
			AudioManager.play_take("lightning", 1.2)
			a.strike(e, 1.25 * pow(0.88, i), {"stun": 0.3}))


## The great falcon dives through, from one side of the sky to the other.
static func _falcon(a: Adventurer, over: Vector2, way: float) -> void:
	var s := GuildArt.Effect.new("great_hunt", way < 0.0)
	s.lasts = 1.6
	a.world.fx_layer.add_child(s)
	var height := func(x: float) -> float: return -78.0 - 300.0 * (1.0 - exp(-pow(x / 215.0, 2.0)))
	var fly := func(u: float) -> void:
		var x := -1000.0 + u * 1700.0 + 150.0
		s.position = over + Vector2(x * way, height.call(x)) * GuildArt.DOT
		s.rotation = atan2(height.call(x + 40.0) - height.call(x), 40.0) * 0.62 * way
	fly.call(0.0)
	s.create_tween().tween_method(fly, 0.0, 1.0, 1.6)


static func _barrel(a: Adventurer, from: Vector2, to: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/environments/greenfield/props/barrel.png")
	Hd.fit(s)
	var tall := s.texture.get_height() / Hd.PX
	a.world.entities.add_child(s)
	var t := s.create_tween()
	t.tween_method(func(u: float) -> void:
		s.position = from.lerp(to, u) - Vector2(0, tall / 2.0 + absf(sin(u * 9.0)) * 2.5)
		s.rotation = u * TAU * 2.0 * signf(to.x - from.x), 0.0, 1.0, 16.0 * GuildArt.TICK)
	t.tween_callback(s.queue_free)
