class_name Enemy
extends CharacterBody2D
## A Greenfield enemy driven by a reusable state machine (GDD section 19):
## idle, patrol, chase, wind-up (it draws back: the only warning), attack,
## recover, return home, dead. Behaviour comes from data/enemies/enemies.json:
##   hop     slimes bounce at you
##   charge  boars lower their heads, then run in a straight line
##   lunge   wolves crouch, then leap
##   sling   goblin scouts keep their distance and throw stones
##   slash   goblin warriors step in and cut
##   slam    forest guardians strike the ground around them
## The regional boss extends this in boss.gd.

signal killed(enemy: Enemy)

enum State { IDLE, PATROL, CHASE, WINDUP, ATTACK, RECOVER, RETURN, DEAD }

const RESPAWN_TIME := 40.0
const GRUDGE := 6.0  # seconds it stays after whoever hurt it
const BODY_TIME := 2.2  # how long the fallen lie there before they fade
const LONG_LIE := 8.0  # and for a Necromancer who can make them burst
const CLOSE_FIT := 9.0  # broader than this, it keeps farther away from things
## How each attack's eight drawings are shared out: how many of them draw back
## and how many strike. The rest bring the creature back to its feet.
const STRIKES := {
	"hop": [4, 3], "charge": [6, 0], "lunge": [2, 3], "sling": [4, 2], "slash": [3, 3],
	"slam": [6, 1], "sweep": [4, 2],
}

var data: Dictionary = {}
var id := ""
var level := 1
var max_hp := 1
var hp := 1
var attack := 1.0
var defense := 0.0
var radius := 10.0
var home := Vector2.ZERO
var zone := Rect2()
var respawns := true
var tag := ""  # the name a quest knows it by
var tint := Color.WHITE
var pale := 0.0  # how white it has gone
var world: Node
var state := State.IDLE

var _t := 0.0
var _state_time := 0.0
var _wait := 1.0
var _target := Vector2.ZERO
var _attack_dir := Vector2.RIGHT
var _cooldown := 0.0
var _hit_this_attack := false
var _stun := 0.0
var _slow := 0.0
var _curse := 0.0  # decaying: it strikes weaker and suffers more
var _lies := BODY_TIME
var _tomb_tween: Tween
var _burn_ticks := 0
var _burn_timer := 0.0
var _burn_damage := 0
var _poisoned := false  # the burn is a poison
var _flash := 0.0
var _since_hurt := 99.0
var _facing := 1.0
var _sprite: Sprite2D
var _squash_tween: Tween
var _bar: Node2D
var _bar_fill: ColorRect
var _shadow: Sprite2D
var _rng := RandomNumberGenerator.new()
var by_player := true  # who struck last: the player earns nothing from others' kills
var met_the_hero := false  # struck by them at least once
var _clip := "attack"  # the drawings of the attack it is making
var _size := 0.5  # how large the sheet is drawn
var _way_around := PackedVector2Array()  # the way around whatever stands between it and where it is going
var _route_at := 0
var _plan_in := 0.0  # seconds until it looks for a new way
var _look_in := 0.0  # seconds until it looks again whether the way is open
var _is_open := true
var _held := 0.0  # seconds it has been trying to move without getting anywhere
var _moved := 0.0  # how fast it really goes
var helper := false  # called by a great one
var guarded := 0.0  # seconds it still holds up its shield
var gone := false  # vanished in smoke
var _walked := 0.0
var _rival: Node2D
var _rival_until := 0.0


static func create(enemy_id: String, lvl: int, at: Vector2, area: Rect2) -> Enemy:
	var e := Enemy.new()
	e.setup(enemy_id, lvl, at, area)
	return e


func setup(enemy_id: String, lvl: int, at: Vector2, area: Rect2) -> void:
	data = GameData.enemy(enemy_id)
	id = enemy_id
	level = lvl
	home = at
	position = at
	zone = area


## A stronger or special one of its kind (the "spawns" of quests.json).
func dress(spec: Dictionary) -> void:
	data = data.duplicate()
	tag = spec.get("tag", "")
	data.name = spec.get("name", data.name)
	data.title = data.name
	var grown := float(spec.get("scale", 1.0))
	for key in ["scale", "tall", "radius"]:
		if data.has(key):
			data[key] = float(data[key]) * grown
	for key in ["hp", "attack", "exp"]:
		var more := float(spec.get(key, 1.0))
		if data.get(key) is Array:  # the kingdom's: at their lowest and highest level
			data[key] = data[key].map(func(n: float) -> float: return n * more)
		elif data.has(key):
			data[key] = float(data[key]) * more
	if spec.has("tint"):
		tint = Color(spec.tint[0], spec.tint[1], spec.tint[2])
	pale = float(spec.get("pale", 0.0))
	if spec.get("unique", false):
		respawns = false
		data.flag = ""
		data.loot = []
		data.fallen = ["%s is slain" % data.name, "Ashbrook will want to hear of this." if not data.has("moves") else "The people here will sleep better."]


func _ready() -> void:
	_rng.randomize()
	add_to_group("enemies")
	_measure()
	hp = max_hp
	radius = float(data.radius)
	collision_layer = Combat.LAYER_ENEMY
	collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER | Combat.LAYER_WARD
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius * 0.7
	shape.shape = c
	shape.position = Vector2(0, -3)
	add_child(shape)
	_shadow = Fx.shadow(radius / 11.0)
	add_child(_shadow)
	_sprite = Sprite2D.new()
	_sprite.texture = load(data.sheet)
	_sprite.centered = false
	_lay_out()
	_size = float(data.scale)
	Hd.fit(_sprite, 1.0 / _size)
	if pale > 0.0:
		_sprite.material = ShaderMaterial.new()
		_sprite.material.shader = preload("res://scripts/enemies/pale.gdshader")
		_sprite.material.set_shader_parameter("pale", pale)
	add_child(_sprite)
	_build_bar(tall())
	_wait = _rng.randf_range(0.2, 2.0)


## Its strength at its level.
func _measure() -> void:
	var table := GameData.enemy_table()
	max_hp = int(round(float(data.hp) * (1.0 + float(table.hp_per_level) * (level - 1))))
	attack = float(data.attack) * (1.0 + float(table.attack_per_level) * (level - 1))
	defense = float(data.defense) + (level - 1)


## What one learns from beating it.
func exp_worth() -> float:
	return float(data.exp) * (1.0 + float(GameData.enemy_table().exp_per_level) * (level - 1))


## How the drawings lie on its sheet: eight in a row, a row for each clip.
func _lay_out() -> void:
	_sprite.hframes = 8
	_sprite.vframes = data.clips.size()
	_sprite.offset = Vector2(-float(data.frame[0]) / 2.0, -float(data.foot))


func _build_bar(h: float) -> void:
	_bar = Node2D.new()
	_bar.position = Vector2(-12, -h - 2)
	_bar.visible = false
	_bar.z_index = 20
	var bg := ColorRect.new()
	bg.size = Vector2(24, 4)
	bg.color = Color(0.05, 0.05, 0.06, 0.85)
	_bar.add_child(bg)
	_bar_fill = ColorRect.new()
	_bar_fill.position = Vector2(1, 1)
	_bar_fill.size = Vector2(22, 2)
	_bar_fill.color = Palette.EMBER.lightened(0.2)
	_bar.add_child(_bar_fill)
	var lv := Label.new()
	lv.text = "Lv %d" % level
	lv.add_theme_font_size_override("font_size", 12)
	lv.add_theme_color_override("font_outline_color", Color.BLACK)
	lv.add_theme_constant_override("outline_size", 4)
	lv.scale = Vector2(0.5, 0.5)
	lv.position = Vector2(25, -5)
	_bar.add_child(lv)
	add_child(_bar)


## How high it stands above the ground.
func tall() -> float:
	return float(data.tall)


func is_alive() -> bool:
	return state != State.DEAD


func facing_vector() -> Vector2:
	return Vector2(_facing, 0)


func player() -> Node:
	return world.player if world != null else null


## A raised skeleton struck it: for a while it wants nothing but that skeleton.
func provoke(by: Node2D, seconds := 3.0) -> void:
	if _rival != by and _t < _rival_until and seconds <= 3.0 and is_instance_valid(_rival) and _rival is Adventurer:
		return  # somebody holds its attention
	_rival = by
	_rival_until = _t + seconds


## Straight for the hero, from however far: an ambush.
func go_for_the_hero() -> void:
	_set_state(State.CHASE)


## Whoever fights on the hero's side: raised skeletons, and the guards of a gate.
static func friends_of_hero(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("skeletons") + tree.get_nodes_in_group("allies")


## Whom it is after: the player, or one of their friends that struck it or stands much closer.
func prey() -> Node:
	if _t < _rival_until and is_instance_valid(_rival) and _rival.fights():
		return _rival
	var best := player()
	var least: float = best.global_position.distance_to(global_position) * 0.75 if best != null and best.is_alive() else INF
	for s: Node2D in friends_of_hero(get_tree()):
		var far := s.global_position.distance_to(global_position)
		if far < least and s.fights():
			least = far
			best = s
	return best


## What its blows are worth now.
func might() -> float:
	return attack * (1.0 - PathMoves.CURSE_WEAK) if _curse > 0.0 else attack


func decay(seconds: float) -> void:
	_curse = maxf(_curse, seconds)


func is_decaying() -> bool:
	return _curse > 0.0


## Fallen, and still lying there.
func is_body() -> bool:
	return state == State.DEAD and _state_time < _lies and _sprite.visible


## Its body is used up by a spell.
func spend_body() -> void:
	if _tomb_tween != null:
		_tomb_tween.kill()
	_sprite.modulate.a = 0.0
	_shadow.modulate.a = 0.0
	_lies = 0.0


## Into the smoke, and out of it.
func hide_away(yes: bool) -> void:
	gone = yes
	_sprite.visible = not yes
	_shadow.visible = not yes


## Standing around, whatever its drawings are called.
func stand() -> void:
	_show("idle", int(_t / 0.16) % 8)


func _set_state(s: State) -> void:
	state = s
	_state_time = 0.0
	_hit_this_attack = false


func _physics_process(delta: float) -> void:
	_t += delta
	_state_time += delta
	_since_hurt += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_slow = maxf(0.0, _slow - delta)
	_curse = maxf(0.0, _curse - delta)
	_flash = maxf(0.0, _flash - delta)
	_tick_burn(delta)
	if state == State.DEAD:
		_dead(delta)
		return
	if state in [State.IDLE, State.PATROL] and world != null and not world.near(global_position):
		return  # nobody is there to see it
	var p := prey()
	var to_player := Vector2.ZERO
	var dist := INF
	if p != null and p.is_alive():
		to_player = p.global_position - global_position
		dist = to_player.length()
	var speed_mult := 0.5 if _slow > 0.0 else 1.0
	if _stun > 0.0:
		_stun -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 600 * delta)
		move_and_slide()
		_animate()
		return
	match state:
		State.IDLE:
			velocity = velocity.move_toward(Vector2.ZERO, 400 * delta)
			if _sees(dist):
				_set_state(State.CHASE)
			elif _state_time > _wait:
				_target = _patrol_point()
				_set_state(State.PATROL)
		State.PATROL:
			var to := _target - global_position
			velocity = _way_to(_target) * float(data.speed) * speed_mult if to.length() > 4 else Vector2.ZERO
			if _sees(dist):
				_set_state(State.CHASE)
			elif to.length() < 6 or _state_time > 6.0 or _held > 0.3:
				_wait = _rng.randf_range(1.0, 3.0)
				_set_state(State.IDLE)
		State.CHASE:
			if p == null or not p.is_alive() or home.distance_to(global_position) > float(data.leash) or (p == player() and _player_safe()):
				_set_state(State.RETURN)
			elif _backs_off(dist):
				velocity = _free_way(-to_player.normalized()) * float(data.chase_speed) * speed_mult  # back away
			elif dist < float(data.attack_range) and _cooldown <= 0.0 and _can_strike(dist, p.global_position) and _pick_blow(dist):
				_attack_dir = to_player.normalized()
				velocity = Vector2.ZERO
				_set_state(State.WINDUP)
				_draw_back()
			else:
				var keep := 0.0 if dist > float(data.attack_range) * 0.6 or not _is_open else 1.0
				velocity = _way_to(p.global_position) * float(data.chase_speed) * speed_mult * (1.0 - keep * 0.8)
		State.WINDUP:
			velocity = Vector2.ZERO
			if _follows_with_its_eyes() and p != null and p.is_alive():
				_attack_dir = to_player.normalized()  # slimes and wolves keep tracking until they commit
			if _state_time >= _windup_time():
				_set_state(State.ATTACK)
				_let_go(p)
		State.ATTACK:
			_carry_out(delta, p, dist)
		State.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, 900 * delta)
			if _state_time > _rest_time():
				_set_state(State.CHASE)
		State.RETURN:
			var back := home - global_position
			velocity = _way_to(home) * float(data.speed) * 1.6
			if back.length() < 10.0 or _state_time > 14.0:  # or something is in the way: here will do
				if _since_hurt > GRUDGE:
					hp = max_hp
					_update_bar()
				_set_state(State.IDLE)
	if state in [State.IDLE, State.PATROL, State.CHASE, State.RETURN]:
		velocity += _separation()
	_go(delta)
	if absf(velocity.x) > maxf(5.0, velocity.length() * 0.2) and state != State.ATTACK:
		_facing = signf(velocity.x)
	elif state == State.WINDUP or state == State.ATTACK:
		_facing = signf(_attack_dir.x) if absf(_attack_dir.x) > 0.05 else _facing
	_animate()


## Casters step back from whoever comes too close.
func _backs_off(dist: float) -> bool:
	return data.behaviour == "sling" and dist < float(data.attack_range) * 0.45 and _cooldown > 0.0


## Decides how to strike; false when nothing fits.
func _pick_blow(_dist: float) -> bool:
	_clip = "sweep" if data.clips.has("sweep") and _rng.randf() < 0.5 else "attack"
	return true


func _draw_back() -> void:
	cry("call")


## Slimes and wolves keep tracking until they commit.
func _follows_with_its_eyes() -> bool:
	return data.behaviour != "charge"


func _windup_time() -> float:
	return float(data.windup)


func _let_go(_p: Node) -> void:
	AudioManager.play_sfx(&"swing" if data.behaviour != "charge" else &"dodge", 0.2)


func _rest_time() -> float:
	return 0.55


## The blow itself, for as long as it takes.
func _carry_out(_delta: float, p: Node, dist: float) -> void:
	var spd: float = {"hop": 190.0, "charge": 300.0, "lunge": 330.0, "sling": 0.0, "slash": 200.0, "slam": 0.0}[data.behaviour]
	var dur := _attack_time()
	velocity = _attack_dir * spd
	if data.behaviour == "sling":
		if not _hit_this_attack and p != null:
			_hit_this_attack = true
			var from := global_position + Vector2(0, -20)
			get_parent().add_child(EnemyShot.create(from, p.global_position + Vector2(0, -16) - from, might(), p))
	elif data.behaviour == "slam":
		if not _hit_this_attack:
			_hit_this_attack = true
			_impact(global_position, radius + 34.0)
	elif not _hit_this_attack and p != null and p.is_alive() and dist < radius + (18.0 if data.behaviour == "slash" else 10.0):
		_hit_this_attack = true
		p.take_damage(might(), global_position)
	if _state_time >= dur or (data.behaviour == "charge" and get_slide_collision_count() > 0 and _state_time > 0.1):
		_cooldown = float(data.cooldown)
		_set_state(State.RECOVER)


## Speaks in this creature's own voice.
func cry(kind: String, pitch := 1.0) -> void:
	AudioManager.play_creature(str(data.voice), kind, float(data.voice_pitch) * pitch)


## A blow that lands on everything within `reach` of `at`.
func _impact(at: Vector2, reach: float) -> void:
	var p := player()
	if p != null and p.is_alive() and p.global_position.distance_to(at) < reach:
		p.take_damage(might(), at)
	for s: Node2D in friends_of_hero(get_tree()):
		if s.global_position.distance_to(at) < reach:
			s.take_damage(might(), at)
	AudioManager.play_sfx(&"slam", 0.1)
	if world != null:
		world.shake(0.4)
		for i in 8:
			Fx.anim(world.fx_layer, "puff", at + Vector2.from_angle(TAU * i / 8) * Vector2(reach, reach * 0.6), 0, 1.2)


## Moves, and notices when something holds it up.
func _go(delta: float) -> void:
	var from := global_position
	var wanted := velocity.length()
	move_and_slide()
	_moved = lerpf(_moved, global_position.distance_to(from) / delta, 0.35)
	_held = _held + delta if wanted > 8.0 and _moved < wanted * 0.3 else 0.0


## Which way to run to get to `at`: straight there, or around what is in between.
func _way_to(at: Vector2) -> Vector2:
	var straight := (at - global_position).normalized()
	if world == null or not world.has_method("trail"):
		return straight
	var delta := get_physics_process_delta_time()
	_look_in -= delta
	_plan_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.08
		_is_open = _open(at)
	if _is_open and _held < 0.2:
		_way_around.clear()
		return straight
	if (_plan_in <= 0.0 or (_way_around.is_empty() and _held > 0.2)) and world.may_plan():
		_way_around = world.trail(global_position, at, _breadth() > CLOSE_FIT)
		_route_at = 1 if _way_around.size() > 1 else 0
		_plan_in = _rng.randf_range(0.4, 0.6) if not _way_around.is_empty() else 2.0
	if _way_around.is_empty():
		return _free_way(straight)
	while _route_at < _way_around.size() - 1 and (_way_around[_route_at].distance_to(global_position) < 9.0 or (_held < 0.2 and _open(_way_around[_route_at + 1]))):
		_route_at += 1
	return (_way_around[_route_at] - global_position).normalized()


## How far its body reaches from its middle.
func _breadth() -> float:
	return radius * 0.7


## Could it run straight to `at` without bumping into anything?
func _open(at: Vector2) -> bool:
	var to := at - global_position
	var side := to.normalized().orthogonal() * (_breadth() + 2.0)
	var reach := to.limit_length(maxf(1.0, to.length() - 6.0))
	return _sees_past(reach, side) and _sees_past(reach, -side) and _sees_past(reach, Vector2.ZERO)


func _sees_past(reach: Vector2, side: Vector2) -> bool:
	var from := global_position + Vector2(0, -3) + side
	var ray := PhysicsRayQueryParameters2D.create(from, from + reach, collision_mask, [get_rid()])
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## The nearest direction to `dir` with nothing right in front of it.
func _free_way(dir: Vector2) -> Vector2:
	for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		if _open(global_position + dir.rotated(turn) * (_breadth() + 24.0)):
			return dir.rotated(turn)
	return Vector2.ZERO


## Is there nothing between it and the one it wants to hit?
func _can_strike(dist: float, at: Vector2) -> bool:
	if dist < radius + 20.0 or _held > 0.6:
		return true
	return _open(at) if data.behaviour in ["charge", "lunge"] else _sees_past(at - global_position, Vector2.ZERO)


func _sees(dist: float) -> bool:
	return dist < float(data.detect) and home.distance_to(global_position) < float(data.leash) and not _player_safe()


## Beasts leave people alone in the village and on the farm. But nobody can stand
## on the farm and hurt them in peace: only the wall keeps an angry one out.
func _player_safe() -> bool:
	if world == null or world.player == null:
		return false
	var at: Vector2 = world.player.global_position
	return world.in_safe_zone(at) and (_since_hurt > GRUDGE or world.village.has_point(at))


func _patrol_point() -> Vector2:
	for i in 8:
		var p := home + Vector2(_rng.randf_range(-110, 110), _rng.randf_range(-80, 80))
		if world == null or (zone.grow(48).has_point(p) and world.is_walkable(p) and not world.in_safe_zone(p) and _open(p)):
			return p
	return home


func _separation() -> Vector2:
	var push := Vector2.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not e.is_alive():
			continue
		var d: Vector2 = global_position - e.global_position
		var min_d: float = radius + e.radius
		if d.length() < min_d and d.length() > 0.01:
			push += d.normalized() * (min_d - d.length()) * 6.0
	return push


## Shows drawing `at` (0-7) of a clip.
func _show(clip: String, at: int) -> void:
	_sprite.frame = int(data.clips.get(clip, 0)) * 8 + clampi(at, 0, 7)


func _strikes() -> Array:
	return STRIKES["sweep" if _clip == "sweep" else data.behaviour]


func _attack_time() -> float:
	return {"hop": 0.32, "charge": 0.6, "lunge": 0.24, "sling": 0.25, "slash": 0.18, "slam": 0.3}[data.behaviour]


func _animate() -> void:
	var share := _strikes()
	match state:
		State.WINDUP:
			_show(_clip, int(clampf(_state_time / float(data.windup), 0.0, 0.999) * share[0]))
		State.ATTACK:
			if data.behaviour == "charge":
				_show("charge", int(_state_time / 0.055) % 8)
			else:
				_show(_clip, share[0] + int(clampf(_state_time / _attack_time(), 0.0, 0.999) * share[1]))
		State.RECOVER:
			var rest: int = 8 - share[0] - share[1]
			if _state_time < rest * 0.12:
				_show(_clip, share[0] + share[1] + int(_state_time / 0.12))
			else:
				_show("idle", int(_t / 0.16) % 8)
		State.IDLE:
			_show("idle", int(_t / 0.16) % 8)
		_ when _held > 0.12:  # nobody runs on the spot
			_show("idle", int(_t / 0.16) % 8)
		_:
			_show("move", int(_t / _pace()) % 8)
	_sprite.flip_h = _facing < 0
	_colour()


## Seconds for each drawing of its walk: quicker when it runs.
func _pace() -> float:
	return clampf(4.6 / maxf(20.0, velocity.length()), 0.07, 0.16)


func _colour() -> void:
	_sprite.modulate = Color(3, 3, 3) if _flash > 0.0 else Color(0.85, 1.15, 0.72) if _curse > 0.0 else Color(0.7, 0.85, 1.0) if _slow > 0.0 else tint


## A player's hit lands. Knockback pushes away from `from_pos`.
func take_hit(amount: int, crit: bool, from_pos: Vector2, knockback := 40.0, stun := 0.0, opts := {}) -> void:
	if state == State.DEAD:
		return
	if _curse > 0.0:
		amount = int(ceil(amount * (1.0 + PathMoves.CURSE_HURTS)))
	hp -= amount
	_since_hurt = 0.0
	by_player = not opts.has("ally")
	met_the_hero = met_the_hero or by_player
	_flash = 0.1
	_update_bar()
	_squash()
	if world != null and not opts.has("minion"):
		world.shake(0.35 if crit else 0.15)
		if crit or stun > 0.0 or hp <= 0:
			world.hit_stop(0.07 if crit else 0.045)
	var fxp: Node = world.fx_layer if world != null else get_parent()
	Fx.text(fxp, global_position + Vector2(0, -tall() - 2), str(amount) + ("!" if crit else ""),
		Color("f2d58a") if crit else Palette.BONE, crit)
	Fx.anim(fxp, "spark", global_position + Vector2(0, -10), randf() * TAU, 0.8)
	if hp > 0:
		cry("hurt")
	AudioManager.play_sfx(&"hit", 0.1)
	velocity = (global_position - from_pos).normalized() * knockback * 3.0
	if stun > 0.0:
		_stun = stun
	elif state != State.ATTACK:
		_stun = 0.12  # a flinch
	if opts.has("slow"):
		_slow = float(opts.slow)
	if opts.has("burn"):
		_burn_ticks = int(opts.burn)
		_poisoned = opts.has("poison")
		_burn_damage = maxi(1, int(amount * 0.15))
		_burn_timer = 1.0
	if by_player and state in [State.IDLE, State.PATROL, State.RETURN]:
		_set_state(State.CHASE)
	if state == State.WINDUP and stun > 0.0:
		_set_state(State.RECOVER)  # a heavy hit interrupts the wind-up
	if hp <= 0:
		_die()


## A quick squash and spring back on the sprite only (collision is untouched).
func _squash() -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_sprite.scale = Vector2(1.12, 0.9) * _size
	_squash_tween = create_tween()
	_squash_tween.tween_property(_sprite, "scale", Vector2.ONE * _size, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _tick_burn(delta: float) -> void:
	if _burn_ticks <= 0 or state == State.DEAD:
		return
	_burn_timer -= delta
	if _burn_timer <= 0.0:
		_burn_timer = 1.0
		_burn_ticks -= 1
		hp -= _burn_damage
		_update_bar()
		var fxp: Node = world.fx_layer if world != null else get_parent()
		Fx.text(fxp, global_position + Vector2(0, -tall()), str(_burn_damage), Color("8fd07a") if _poisoned else Color("e8904a"))
		if hp <= 0:
			_die()


func _update_bar() -> void:
	_bar.visible = hp < max_hp and state != State.DEAD
	_bar_fill.size.x = 22.0 * clampf(float(hp) / max_hp, 0.0, 1.0)


func _die() -> void:
	hp = 0
	_set_state(State.DEAD)
	_bar.visible = false
	collision_layer = 0
	cry("hurt", 0.78)  # lower and longer than a hurt cry
	AudioManager.play_sfx(&"enemy_die", 0.1)
	_sprite.modulate = tint
	_sprite.z_index = -1  # the living walk over it
	_lies = LONG_LIE if Progression.knows("corpse_explosion") else BODY_TIME
	var tw := create_tween()
	_tomb_tween = tw
	tw.tween_interval(_lies)
	tw.tween_property(_sprite, "modulate:a", 0.0, 0.6)
	tw.parallel().tween_property(_shadow, "modulate:a", 0.0, 0.6)
	killed.emit(self)


## Gone with the night, whether anybody beat it or not.
func fade() -> void:
	respawns = false
	if state == State.DEAD:
		return
	_set_state(State.DEAD)
	_lies = 0.0
	_state_time = BODY_TIME  # no fall: it slips away
	_bar.visible = false
	collision_layer = 0
	var tw := create_tween().set_parallel()
	tw.tween_property(_sprite, "modulate:a", 0.0, 0.6)
	tw.tween_property(_shadow, "modulate:a", 0.0, 0.6)


func _dead(_delta: float) -> void:
	velocity = Vector2.ZERO
	if _state_time < maxf(_lies, BODY_TIME) + 0.7:
		_show("death", int(_state_time / 0.1))
	if not respawns:
		if _state_time > maxf(_lies, BODY_TIME) + 0.7:
			queue_free()
		return
	if _state_time < RESPAWN_TIME:
		return
	var p := player()
	var spot := home
	if world != null:
		spot = world.random_point_in(zone)
	if p != null and p.global_position.distance_to(spot) < 320.0:
		_state_time = RESPAWN_TIME - 3.0  # wait until the player is out of sight
		return
	global_position = spot
	home = spot
	hp = max_hp
	_burn_ticks = 0
	_slow = 0.0
	_curse = 0.0
	collision_layer = Combat.LAYER_ENEMY
	_sprite.modulate = Color(tint, 0.0)
	_sprite.z_index = 0
	_shadow.modulate.a = 1.0
	create_tween().tween_property(_sprite, "modulate:a", 1.0, 0.6)
	_set_state(State.IDLE)
