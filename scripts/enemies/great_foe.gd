class_name GreatFoe
extends Boss
## The mini-bosses and bosses of the kingdom: a Boss that fights with moves of its own
## (blows.gd). A real boss begins the fight with a roar, and at certain wounds it falls
## into a rage: it gets quicker and shows moves it has kept back. Leaving it alone, or
## falling, heals it. Unlike Greenfield's they return after a while (foes.gd).

var blows: Blows
var _roaring := 0.0
var _stages_due := 0


func setup(enemy_id: String, lvl: int, at: Vector2, area: Rect2) -> void:
	super(enemy_id, lvl, at, area)
	blows = Blows.new(self)


func _measure() -> void:
	Foe.measure(self)


func exp_worth() -> float:
	return Foe.worth(self)


func _lay_out() -> void:
	Foe.lay_out(self)


func _show(clip: String, at: int) -> void:
	Foe.put(self, clip, at)


func stand() -> void:
	_show("stand", int(_t / 0.16) % data.clips.stand.size())


func _physics_process(delta: float) -> void:
	_t += delta
	_state_time += delta
	_since_hurt += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	_flash = maxf(0.0, _flash - delta)
	_slow = maxf(0.0, _slow - delta)
	_curse = maxf(0.0, _curse - delta)
	_stun = 0.0
	_tick_burn(delta)
	if state == State.DEAD:
		_dead(delta)
		return
	if state in [State.IDLE, State.PATROL] and world != null and not world.near(global_position):
		return  # nobody is there to see it
	blows.tick(delta)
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
				_roar(1.0)
				_facing = signf(to_player.x) if to_player.x != 0.0 else 1.0
				_cooldown = 1.0
				_roaring = data.clips.roar.size() * 0.09 if data.clips.has("roar") else 0.0
				_set_state(State.CHASE)
		State.CHASE:
			_roaring -= delta
			if _roaring > 0.0:
				velocity = Vector2.ZERO
			elif _stages_due > 0:
				_stages_due -= 1
				_attack_dir = to_player.normalized()
				blows.use(data.moves.size() - 1)
				_set_state(State.WINDUP)
			else:
				velocity = (_way_to(p.global_position) if alive else Vector2.ZERO) * float(data.chase_speed) * (1.2 if enraged else 1.0) * (0.6 if _slow > 0.0 else 1.0)
				if dist < radius + 30.0 and _is_open:
					velocity = Vector2.ZERO
				if _cooldown <= 0.0 and alive and (_is_open or _held > 0.6 or dist < radius + 50.0) and blows.pick(dist):
					_attack_dir = to_player.normalized()
					velocity = Vector2.ZERO
					_set_state(State.WINDUP)
					if randf() < 0.5:
						cry("call")
					blows.begin()
		State.WINDUP:
			velocity = Vector2.ZERO
			if alive and _state_time < blows.windup() * 0.6 and blows.now.kind != "slam":
				_attack_dir = to_player.normalized()
			if _state_time >= blows.windup():
				_set_state(State.ATTACK)
				blows.land(p if alive else null)
		State.ATTACK:
			if blows.step(p if alive else null, dist):
				_cooldown = 0.1 if blows._forced >= 0 else float(data.cooldown) * (0.6 if enraged else 1.0) * randf_range(0.85, 1.15)
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity = velocity.move_toward(Vector2.ZERO, 900 * delta)
			if _state_time > blows.rest_time() + 0.1:
				_set_state(State.CHASE)
		State.RETURN:
			velocity = _way_to(home) * 90.0
			if home.distance_to(global_position) < 10.0 or _state_time > 14.0:
				_set_state(State.IDLE)
	_go(delta)
	if absf(velocity.x) > 5.0 and not state in [State.ATTACK, State.WINDUP]:
		_facing = signf(velocity.x)
	elif state in [State.WINDUP, State.ATTACK] and absf(_attack_dir.x) > 0.05 and blows.now.kind != "dodge":
		_facing = signf(_attack_dir.x)
	_animate()


func _animate() -> void:
	match state:
		State.WINDUP, State.ATTACK, State.RECOVER:
			blows.show()
		State.CHASE when _roaring > 0.0:
			_show("roar", data.clips.roar.size() - int(_roaring / 0.09) - 1)
		State.IDLE, State.PATROL:
			stand()
		_ when _held > 0.12 or velocity.length() < 6.0:
			stand()
		_:
			_show("walk", Foe.walk_frame(self))
	_colour()
	if _flash <= 0.0 and enraged:
		_sprite.modulate = Color(1.14, 0.9, 0.86)


func take_hit(amount: int, crit: bool, from_pos: Vector2, knockback := 0.0, stun := 0.0, opts := {}) -> void:
	if not gone:
		super(amount, crit, from_pos, knockback, stun, opts)


## The next stage begins at each of these wounds.
func _check_rage() -> void:
	var marks: Array = data.get("stages", [])
	if blows.stage < marks.size() and hp <= max_hp * float(marks[blows.stage]):
		blows.stage += 1
		enraged = true
		blows.hurry = 0.85 if blows.stage == 1 else 0.75
		_stages_due += 1
		_roar(0.9)
		if world != null:
			world.hud.toast("%s is enraged!" % data.title, Palette.EMBER.lightened(0.3))


func reset_fight() -> void:
	blows.send_helpers_away()
	blows.begin_anew()
	_stages_due = 0
	_roaring = 0.0
	hide_away(false)
	super()


func _die() -> void:
	hide_away(false)
	blows.send_helpers_away()
	super()


## At the beginning of the fight, when it is enraged and when it falls. The greatest have a roar of their own.
func _roar(pitch: float) -> void:
	if data.has("roar"):
		AudioManager.play_take(data.roar, pitch, &"shockwave")
	else:
		cry("call", 0.92 * pitch)
