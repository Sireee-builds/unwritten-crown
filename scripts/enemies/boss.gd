class_name Boss
extends Enemy
## The bosses: the Ancient Forest Beast (GDD section 10) and the Goblin Lord.
## `pattern`, `minion`, `blows` and `flag` in enemies.json tell them apart. The
## body announces each attack:
##   slam       a heavy blow straight down, or a wide swing
##   charge     it opens its jaws and rushes straight ahead; the Goblin Lord
##              coils up first, and ends the run by bringing down his hammer
##   shockwave  a roar that rolls outward as dust: roll through it or outrun it
##   summon     a howl that calls two helpers
## Below half health it is enraged: quicker warnings and shorter rests.
## Leaving the den, or falling, makes it recover fully.

const FLAG := &"boss_beast_defeated"
const WAVE_REACH := 190.0
const WAVE_SPEED := 230.0
const CRASH_AT := 0.4  # the hammer lands this long after the run

var enraged := false
var move := ""
const HARDER := 0.35  # more health for everybody the hero has brought along

var engaged := false:
	set(on):
		if on != engaged:
			_brace(GuildLife.hired().size() if on else 0)
		engaged = on
var _alone := 0  # its health against the hero alone

var _next := 0
var _wave := -1.0
var _wave_hit := false
var _dust := 0.0  # how far out the roar last threw up dust
var _minions: Array = []
var _opened := false  # the first threat of this fight has been said
var _quiet := 0.0
var _trail := 0.0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	respawns = false
	_bar.queue_free()
	_bar = Node2D.new()  # the HUD shows the boss's health instead
	_bar_fill = ColorRect.new()
	add_child(_bar)
	_bar.add_child(_bar_fill)


func _physics_process(delta: float) -> void:
	_t += delta
	_state_time += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_flash = maxf(0.0, _flash - delta)
	_quiet = maxf(0.0, _quiet - delta)
	_slow = maxf(0.0, _slow - delta)
	_curse = maxf(0.0, _curse - delta)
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
				if not speak("sight", true):
					cry("call", 0.92)
				_cooldown = 1.0
				_set_state(State.CHASE)
		State.CHASE:
			velocity = (_way_to(p.global_position) if alive else Vector2.ZERO) * float(data.chase_speed) * (1.25 if enraged else 1.0) * (0.6 if _slow > 0.0 else 1.0)
			if dist < float(data.attack_range) * 0.7 and _is_open:
				velocity = Vector2.ZERO
			if _cooldown <= 0.0 and (_is_open or _held > 0.6):  # not into a rock
				start_move(_choose(dist), to_player)
		State.WINDUP:
			velocity = Vector2.ZERO
			if _state_time >= windup_time():
				_set_state(State.ATTACK)
				_release()
		State.ATTACK:
			if move == "charge":
				velocity = _attack_dir * _rush_speed()
				_rush_marks(delta)
				if not _hit_this_attack and alive and dist < radius + 14.0:
					_hit_this_attack = true
					p.take_damage(might() * 1.25, global_position)
				if _state_time > 0.75 or (get_slide_collision_count() > 0 and _state_time > 0.15) or (_crashes() and alive and _state_time > 0.2 and dist < 44.0):
					if _crashes():
						move = "crash"
						_set_state(State.ATTACK)
					else:
						_rest()
			elif move == "crash":  # still sliding while the hammer goes up
				velocity = _attack_dir * 340.0 * maxf(0.0, 0.4 - _state_time)
				if _state_time >= CRASH_AT and not _hit_this_attack:
					_hit_this_attack = true
					_impact(global_position + _attack_dir * 30.0, radius + 34.0)
				if _state_time > CRASH_AT + 0.1:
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
			velocity = _way_to(home) * 90.0
			if back.length() < 10.0:
				_set_state(State.IDLE)
	_go(delta)
	if absf(velocity.x) > 5.0 and state != State.ATTACK:
		_facing = signf(velocity.x)
	elif state == State.WINDUP and absf(_attack_dir.x) > 0.05:
		_facing = signf(_attack_dir.x)
	_animate()
	if _flash <= 0.0:
		_sprite.modulate = Color(1.15, 0.82, 0.8) * tint if enraged else Color(0.85, 1.15, 0.72) if _curse > 0.0 else tint


## Does its run end in a blow with the hammer?
func _crashes() -> bool:
	return data.clips.has("crash")


## Off the mark slowly, then faster and faster.
func _rush_speed() -> float:
	return lerpf(200.0, 400.0, clampf(_state_time / 0.3, 0.0, 1.0)) if _crashes() else 340.0


## Dust under the feet and a fading shape of itself behind.
func _rush_marks(delta: float) -> void:
	if world == null or not _crashes():
		return
	_trail -= delta
	if _trail > 0.0:
		return
	_trail = 0.07
	Fx.anim(world.fx_layer, "puff", global_position - _attack_dir * 16.0, 0, 1.3)
	var ghost := Sprite2D.new()
	ghost.texture = _sprite.texture
	ghost.hframes = _sprite.hframes
	ghost.vframes = _sprite.vframes
	ghost.frame = _sprite.frame
	ghost.centered = false
	ghost.offset = _sprite.offset
	ghost.scale = _sprite.scale
	ghost.flip_h = _sprite.flip_h
	ghost.texture_filter = _sprite.texture_filter
	ghost.modulate = Color(0.75, 0.35, 0.25, 0.4)
	ghost.position = position - Vector2(0, 1)
	get_parent().add_child(ghost)
	ghost.create_tween().tween_property(ghost, "modulate:a", 0.0, 0.3)
	get_tree().create_timer(0.3, false).timeout.connect(ghost.queue_free)
	if int(_state_time / 0.07) % 3 == 0:
		world.shake(0.2)


func windup_time() -> float:
	return float(data.windup) * (0.7 if enraged else 1.0) * (1.3 if move == "summon" else 1.0)


func _strikes() -> Array:
	return data.blows[_clip]


func _animate() -> void:
	var roaring := move == "shockwave" or move == "summon"
	var share := _strikes()
	match state:
		State.WINDUP:
			var t := clampf(_state_time / windup_time(), 0.0, 0.999)
			if roaring:
				_show("roar", int(t * 2))
			elif move == "charge" and data.clips.has("ready"):
				_show("ready", int(t * 6))
			elif move == "charge":
				_show("charge", int(t * 3))
			else:
				_show(_clip, int(t * share[0]))
		State.ATTACK:
			if roaring:
				_show("roar", 2 + int(_state_time / 0.11) % 4)
			elif move == "crash":
				_show("crash", int(clampf(_state_time / CRASH_AT, 0.0, 1.0) * 4.0))
			elif move == "charge" and _crashes():
				_show("charge", int(_state_time / 0.06) % 8)
			elif move == "charge":
				_show("charge", 2 + int(_state_time / 0.065) % 6)
			else:
				_show(_clip, share[0] + mini(share[1] - 1, int(_state_time / 0.1)))
		State.RECOVER:
			if roaring and _state_time < 0.24:
				_show("roar", 6 + int(_state_time / 0.12))
			elif move == "crash" and _state_time < 0.55:
				_show("crash", 4 + int(_state_time / 0.14))
			elif not roaring and move != "charge" and move != "crash" and _state_time < (8 - share[0] - share[1]) * 0.14:
				_show(_clip, share[0] + share[1] + int(_state_time / 0.14))
			else:
				_show("idle", int(_t / 0.17) % 8)
		State.IDLE, State.PATROL:
			_show("idle", int(_t / 0.17) % 8)
		_:
			_show("move", int(_t / 0.12) % 8)
	_sprite.flip_h = _facing < 0
	_colour()


## The next attack in the pattern; far away it prefers to close the gap.
func _choose(dist: float) -> String:
	var pick: String = data.pattern[_next % data.pattern.size()]
	_next += 1
	if pick == "slam" and dist > 110.0:
		pick = "charge"
	if pick == "summon" and _living_minions() > 0:
		pick = "shockwave"
	return pick


func start_move(which: String, to_player: Vector2) -> void:
	move = which
	_attack_dir = to_player.normalized() if to_player != Vector2.ZERO else Vector2.RIGHT
	_clip = data.blows.keys()[1 if which == "slam" and _next % 2 == 0 else 0]
	_set_state(State.WINDUP)
	if which == "summon" and speak("summon", true):
		return
	if which == "shockwave" or which == "summon":
		cry("call")
	elif not _opened and AudioManager.is_quiet():
		_opened = speak("start")
	elif which == "slam" and _quiet <= 0.0 and randf() < 0.5:
		speak("slam")


## Those who can talk say it aloud (spoken.json). False when there is no such line.
func speak(line: String, now := false) -> bool:
	var who := tag if GameData.spoken(tag, "sight") != "" else id
	var words := GameData.spoken(who, line)
	if words == "":
		return false
	var p := player()
	var time := AudioManager.say_aloud(who + "_" + line, p.global_position.distance_to(global_position) if p != null else INF, now, 700.0)
	if time <= 0.0:
		return false
	world.hud.caption(words, time + 0.6)
	_quiet = time + 9.0
	return true


func _release() -> void:
	match move:
		"slam":
			_impact(global_position, radius + 62.0)
		"charge":
			AudioManager.play_sfx(&"charge")
		"shockwave":
			_wave = radius
			_dust = radius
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
		var ally: Enemy = world.spawn_enemy(data.minion, maxi(4, level - 4), at, Rect2(at - Vector2(60, 60), Vector2(120, 120)))
		ally.respawns = false
		_minions.append(ally)


func _living_minions() -> int:
	_minions = _minions.filter(func(m): return is_instance_valid(m) and m.is_alive())
	return _minions.size()


func _tick_wave(delta: float) -> void:
	if _wave < 0.0:
		return
	_wave += WAVE_SPEED * delta
	if _wave - _dust > 34.0 and world != null:  # the ground jumps where the roar passes
		_dust = _wave
		for i in 12:
			Fx.anim(world.fx_layer, "puff", global_position + Vector2.from_angle(TAU * i / 12.0 + _wave) * Vector2(_wave, _wave * 0.7), 0, 1.0)
	var p := player()
	if p != null and p.is_alive() and not _wave_hit:
		var off: Vector2 = p.global_position - global_position
		var d := Vector2(off.x, off.y / 0.7).length()
		if absf(d - _wave) < 10.0:
			_wave_hit = true
			p.take_damage(might(), global_position)  # a roll's invulnerability avoids it
	if _wave >= WAVE_REACH:
		_wave = -1.0


func _rest() -> void:
	_cooldown = float(data.cooldown) * (0.55 if enraged else 1.0)
	_set_state(State.RECOVER)


## Back to the den at full strength.
func reset_fight() -> void:
	_opened = false
	if player() != null and not player().is_alive():
		speak("win", true)
	engaged = false
	enraged = false
	_next = 0
	_wave = -1.0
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
	if not engaged:
		speak("sight", true)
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
		_check_rage()


func _check_rage() -> void:
	if not enraged and hp <= max_hp / 2:
		enraged = true
		if not speak("rage", true):
			cry("call", 0.92)
		if world != null:
			world.hud.show_area("The %s is enraged!" % data.title, "", "alarm")


func _die() -> void:
	engaged = false
	_wave = -1.0
	if data.flag != "":
		EventManager.set_flag(StringName(data.flag))
	if not speak("fall", true):
		cry("call", 0.8)
	for m in _minions:
		if is_instance_valid(m) and m.is_alive():
			m.queue_free()
	super._die()


## Against more of them it has more health. `with` are those beside the hero.
func _brace(with: int) -> void:
	if _alone == 0:
		_alone = max_hp
	var part := float(hp) / max_hp
	max_hp = int(_alone * (1.0 + HARDER * with))
	hp = int(ceil(max_hp * part)) if hp > 0 else hp
