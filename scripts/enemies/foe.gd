class_name Foe
extends Enemy
## A monster of the kingdom. It lives like the others (enemy.gd), but it is drawn from a
## packed sheet and fights with the moves of its own kind (blows.gd). Its strength comes
## from the level it has: data/enemies/kingdom.json gives the numbers at both ends.

var blows: Blows


func setup(enemy_id: String, lvl: int, at: Vector2, area: Rect2) -> void:
	super(enemy_id, lvl, at, area)
	blows = Blows.new(self)


func _measure() -> void:
	measure(self)


static func measure(e: Enemy) -> void:
	var d := e.data
	var span := maxf(1.0, float(d.level[1]) - float(d.level[0]))
	var at := (e.level - float(d.level[0])) / span if d.level[1] != d.level[0] else 0.0
	var scale := 1.0 if d.level[1] != d.level[0] else 1.0 + 0.02 * (e.level - float(d.level[0]))
	e.max_hp = int(round(maxf(50.0, lerpf(d.hp[0], d.hp[1], at)) * scale))
	e.attack = maxf(10.0, lerpf(d.attack[0], d.attack[1], at)) * scale
	e.defense = float(d.defense)
	var pay: float = {"light": 0.5, "normal": 0.7, "strong": 1.0, "caster": 0.7, "elite": 8.0, "boss": 20.0}[d.kind] * e.level
	d = d.duplicate()
	d.gold = [int(pay * 0.85), int(pay * 1.15)] if not e.helper else [0, 1]
	e.data = d


## A share of what the hero needs for a level at the creature's own level.
func exp_worth() -> float:
	return worth(self)


static func worth(e: Enemy) -> float:
	var many: float = {"light": 52.0, "normal": 38.0, "strong": 28.0, "caster": 38.0, "elite": 7.0, "boss": 2.5}[e.data.kind]
	return Progression.exp_to_next(e.level) / many * (0.2 if e.helper else 1.0)


func _lay_out() -> void:
	lay_out(self)


static func lay_out(e: Enemy) -> void:
	e._sprite.region_enabled = true
	put(e, "stand", 0)


## Cuts one drawing out of the packed sheet and stands it on its feet.
static func put(e: Enemy, clip: String, at: int) -> void:
	var frames: Array = e.data.clips[clip]
	var f: Array = frames[clampi(at, 0, frames.size() - 1)]
	e._sprite.region_rect = Rect2(f[0], f[1], f[2], f[3])
	e._sprite.flip_h = e._facing < 0
	e._sprite.offset = Vector2(f[4] if e._facing >= 0 else -f[4] - f[2], f[5])


func _show(clip: String, at: int) -> void:
	put(self, clip, at)


func stand() -> void:
	_show("stand", int(_t / 0.15) % data.clips.stand.size())


func _physics_process(delta: float) -> void:
	guarded = maxf(0.0, guarded - delta)
	blows.tick(delta)
	super(delta)


## Farther away the walls and stones are not there yet, only the map knows of them.
func _open(at: Vector2) -> bool:
	if world != null and world.player != null and global_position.distance_squared_to(world.player.position) > 122500.0 and not world._clear_between(global_position, at):
		return false
	return super(at)


func _backs_off(dist: float) -> bool:
	return data.has("keeps") and dist < float(data.keeps) and _cooldown > 0.0


func _pick_blow(dist: float) -> bool:
	return blows.pick(dist)


func _can_strike(dist: float, at: Vector2) -> bool:
	return blows.reaches(dist) and (dist < radius + 40.0 or super(dist, at))


func _draw_back() -> void:
	if randf() < 0.6:
		cry("call")
	blows.begin()


func _follows_with_its_eyes() -> bool:
	return _state_time < blows.windup() * 0.7


func _windup_time() -> float:
	return blows.windup()


func _let_go(p: Node) -> void:
	blows.land(p)


func _carry_out(_delta: float, p: Node, dist: float) -> void:
	if blows.step(p, dist):
		_cooldown = 0.1 if blows._forced >= 0 else float(data.cooldown) * randf_range(0.8, 1.2)
		_set_state(State.RECOVER)


func _rest_time() -> float:
	return blows.rest_time()


func _animate() -> void:
	match state:
		State.WINDUP, State.ATTACK, State.RECOVER:
			blows.show()
		State.IDLE:
			stand()
		_ when _held > 0.12 or velocity.length() < 6.0:
			stand()
		_:
			_show("walk", walk_frame(self))
	_colour()


## Which drawing of its walk: the legs keep up with how fast it goes and how large it is.
static func walk_frame(e: Enemy) -> int:
	var n: int = e.data.clips.walk.size()
	e._walked += e.velocity.length() * e.get_physics_process_delta_time()
	var stride := float(e.data.tall) * 0.95  # both steps together
	return int(e._walked / stride * n) % n


func take_hit(amount: int, crit: bool, from_pos: Vector2, knockback := 40.0, stun := 0.0, opts := {}) -> void:
	if gone:
		return
	if guarded > 0.0:
		amount = maxi(1, int(amount * 0.2))
		knockback *= 0.3
		stun = 0.0
		Fx.strip(world.fx_layer if world != null else get_parent(), "spark", global_position + Vector2(_facing * 14.0, -tall() * 0.45), 46.0)
	if data.kind == "strong":
		knockback *= 0.35
	super(amount, crit, from_pos, knockback, stun, opts)


func _die() -> void:
	hide_away(false)
	blows.ends()
	super()
