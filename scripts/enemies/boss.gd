class_name Boss
extends Enemy
## The Ancient Forest Beast (GDD section 10). Four attacks, each announced:
##   slam       a wide blow around itself
##   charge     a straight rush along the red line
##   shockwave  a roar whose ring rolls outward: roll through it or outrun it
##   summon     a howl that calls two wolves
## Below half health it is enraged: quicker warnings and shorter rests.
## Leaving the den, or falling, makes it recover fully.

const FLAG := &"boss_beast_defeated"
const WAVE_REACH := 190.0
const WAVE_SPEED := 230.0
const PATTERN := ["slam", "charge", "shockwave", "slam", "summon", "charge"]

var enraged := false
var move := ""
var engaged := false

var _next := 0
var _wave := -1.0
var _wave_hit := false
var _wave_ring: Line2D
var _minions: Array = []


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	respawns = false
	_bar.queue_free()
	_bar = Node2D.new()  # the HUD shows the boss's health instead
	_bar_fill = ColorRect.new()
	add_child(_bar)
	_bar.add_child(_bar_fill)
	_wave_ring = Line2D.new()
	_wave_ring.width = 7.0
	_wave_ring.default_color = Color(0.75, 0.95, 0.7, 0.8)
	_wave_ring.closed = true
	_wave_ring.visible = false
	add_child(_wave_ring)


func _physics_process(delta: float) -> void:
	_t += delta
	_state_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_flash = maxf(0.0, _flash - delta)
	_slow = maxf(0.0, _slow - delta)
	_stun = 0.0
	_tick_burn(delta)
	_tick_wave(delta)
	if state == State.DEAD:
		_dead(delta)
		return
	if state in [State.IDLE, State.PATROL] and world != null and not world.near(global_position):
		return  # nobody is there to see it
	var p := player()
	var alive: bool = p != null and p.is_alive()
	var to_player: Vector2 = p.global_position - global_position if alive else Vector2.ZERO
	var dist: float = to_player.length() if alive else INF
	if engaged and (not alive or home.distance_to(p.global_position) > float(data.leash)):
		reset_fight()
	match state:
		State.IDLE, State.PATROL:
			velocity = velocity.move_toward(Vector2.ZERO, 400 * delta)
			if alive and dist < float(data.detect):
				engaged = true
				cry("call", 0.92)
				_cooldown = 1.0
				_set_state(State.CHASE)
		State.CHASE:
			velocity = to_player.normalized() * float(data.chase_speed) * (1.25 if enraged else 1.0) * (0.6 if _slow > 0.0 else 1.0)
			if dist < float(data.attack_range) * 0.7:
				velocity = Vector2.ZERO
			if _cooldown <= 0.0:
				start_move(_choose(dist), to_player)
		State.WINDUP:
			velocity = Vector2.ZERO
			_telegraph_move(_state_time / windup_time())
			if _state_time >= windup_time():
				_telegraph.color.a = 0.0
				_set_state(State.ATTACK)
				_release()
		State.ATTACK:
			if move == "charge":
				velocity = _attack_dir * 340.0
				if not _hit_this_attack and alive and dist < radius + 14.0:
					_hit_this_attack = true
					p.take_damage(attack * 1.25, global_position)
				if _state_time > 0.75 or (get_slide_collision_count() > 0 and _state_time > 0.15):
					_rest()
			else:
				velocity = Vector2.ZERO
				if _state_time > (0.9 if move == "shockwave" else 0.35):
					_rest()
		State.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, 900 * delta)
			if _state_time > (0.6 if enraged else 1.0):
				_set_state(State.CHASE)
		State.RETURN:
			var back := home - global_position
			velocity = back.normalized() * 90.0
			if back.length() < 10.0:
				_set_state(State.IDLE)
	move_and_slide()
	if absf(velocity.x) > 5.0 and state != State.ATTACK:
		_facing = signf(velocity.x)
	elif state == State.WINDUP and absf(_attack_dir.x) > 0.05:
		_facing = signf(_attack_dir.x)
	_animate()
	if state != State.WINDUP and _flash <= 0.0:
		_sprite.modulate = Color(1.15, 0.82, 0.8) if enraged else Color.WHITE


func windup_time() -> float:
	return float(data.windup) * (0.7 if enraged else 1.0) * (1.3 if move == "summon" else 1.0)


## Sheet: idle 0-4, walk 5-12, roar 13-20, claw swipe 21-28 (tools/gen_boss.py).
func _animate() -> void:
	var f := 0
	var roaring := move == "shockwave" or move == "summon"
	match state:
		State.WINDUP:  # opens its jaws, or draws back a paw
			var t := clampf(_state_time / windup_time(), 0.0, 0.999)
			f = 13 + int(t * 4) if roaring else 21 + int(t * 3)
		State.ATTACK:
			if roaring:
				f = 17 + int(_state_time / 0.12) % 4
			elif move == "charge":
				f = 5 + int(_state_time / 0.06) % 8
			else:
				f = 24 + mini(4, int(_state_time / 0.06))
		State.IDLE, State.RECOVER:
			f = int(_t / 0.22) % 5
		_:
			f = 5 + int(_t / 0.11) % 8
	_sprite.frame = f
	_sprite.flip_h = _facing < 0
	if state != State.WINDUP:
		_sprite.modulate = Color(3, 3, 3) if _flash > 0.0 else (Color(0.7, 0.85, 1.0) if _slow > 0.0 else Color.WHITE)


## The next attack in the pattern; far away it prefers to close the gap.
func _choose(dist: float) -> String:
	var pick: String = PATTERN[_next % PATTERN.size()]
	_next += 1
	if pick == "slam" and dist > 110.0:
		pick = "charge"
	if pick == "summon" and _living_minions() > 0:
		pick = "shockwave"
	return pick


func start_move(which: String, to_player: Vector2) -> void:
	move = which
	_attack_dir = to_player.normalized() if to_player != Vector2.ZERO else Vector2.RIGHT
	_set_state(State.WINDUP)
	if which == "shockwave" or which == "summon":
		cry("call")


func _telegraph_move(t: float) -> void:
	var pulse := 0.2 + 0.2 * sin(t * 22.0)
	var color := Color(0.85, 0.2, 0.15)
	match move:
		"slam":
			_telegraph.polygon = _ellipse(radius + 62.0)
		"charge":
			var n := _attack_dir.orthogonal() * 24.0
			_telegraph.polygon = PackedVector2Array([n, _attack_dir * 250.0 + n, _attack_dir * 250.0 - n, -n])
		"shockwave":
			color = Color(0.55, 0.85, 0.5)
			_telegraph.polygon = _ellipse(radius + 10.0 + 30.0 * t)
		"summon":
			color = Color(0.5, 0.4, 0.8)
			_telegraph.polygon = _ellipse(radius + 24.0)
	_telegraph.color = Color(color, 0.2 + pulse * t)
	_sprite.modulate = Color(1.0, 0.75, 0.75)


func _release() -> void:
	match move:
		"slam":
			_impact(global_position, radius + 62.0)
		"charge":
			AudioManager.play_sfx(&"charge")
		"shockwave":
			_wave = radius
			_wave_hit = false
			AudioManager.play_sfx(&"shockwave")
			if world != null:
				world.shake(0.6)
		"summon":
			summon()


func summon() -> void:
	if world == null:
		return
	for side in [-1, 1]:
		var at: Vector2 = global_position + Vector2(side * 70, 30)
		if not world.is_walkable(at):
			at = global_position
		var wolf: Enemy = world.spawn_enemy("forest_wolf", 4, at, Rect2(at - Vector2(60, 60), Vector2(120, 120)))
		wolf.respawns = false
		_minions.append(wolf)


func _living_minions() -> int:
	_minions = _minions.filter(func(m): return is_instance_valid(m) and m.is_alive())
	return _minions.size()


func _tick_wave(delta: float) -> void:
	if _wave < 0.0:
		return
	_wave += WAVE_SPEED * delta
	_wave_ring.points = _ellipse(_wave)
	_wave_ring.visible = true
	_wave_ring.default_color.a = clampf(1.2 - _wave / WAVE_REACH, 0.0, 0.85)
	var p := player()
	if p != null and p.is_alive() and not _wave_hit:
		var off: Vector2 = p.global_position - global_position
		var d := Vector2(off.x, off.y / 0.7).length()
		if absf(d - _wave) < 10.0:
			_wave_hit = true
			p.take_damage(attack, global_position)  # a roll's invulnerability avoids it
	if _wave >= WAVE_REACH:
		_wave = -1.0
		_wave_ring.visible = false


func _rest() -> void:
	_cooldown = float(data.cooldown) * (0.55 if enraged else 1.0)
	_set_state(State.RECOVER)


## Back to the den at full strength.
func reset_fight() -> void:
	engaged = false
	enraged = false
	_next = 0
	_wave = -1.0
	_wave_ring.visible = false
	_telegraph.color.a = 0.0
	hp = max_hp
	_burn_ticks = 0
	for m in _minions:
		if is_instance_valid(m):
			m.queue_free()
	_minions.clear()
	_set_state(State.RETURN)


## The beast cannot be knocked back or stunned.
func take_hit(amount: int, crit: bool, from_pos: Vector2, _knockback := 0.0, _stun_time := 0.0, opts := {}) -> void:
	if state == State.DEAD:
		return
	engaged = true
	var kept := state
	var time := _state_time
	var hit := _hit_this_attack
	super.take_hit(amount, crit, from_pos, 0.0, 0.0, opts)
	_stun = 0.0
	if state != State.DEAD:
		state = State.CHASE if kept in [State.IDLE, State.PATROL, State.RETURN] else kept
		_state_time = time
		_hit_this_attack = hit
		if state == State.WINDUP:
			_telegraph.color.a = 0.25
		if not enraged and hp <= max_hp / 2:
			enraged = true
			cry("call", 0.92)
			if world != null:
				world.hud.toast("The beast is enraged!", Palette.EMBER.lightened(0.3))


func _die() -> void:
	engaged = false
	_wave = -1.0
	_wave_ring.visible = false
	EventManager.set_flag(FLAG)
	cry("call", 0.8)
	for m in _minions:
		if is_instance_valid(m) and m.is_alive():
			m.queue_free()
	super._die()
