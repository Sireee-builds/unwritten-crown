class_name Blows
extends RefCounted
## How the monsters of the kingdom fight. Each has a list of moves (tools/monster_moves.py,
## packed into data/enemies/kingdom.json); this picks one, shows its drawings and makes it
## land. Foe and GreatFoe own one each. The kinds:
##   cut     strikes in front of it                 leap   springs at the hero
##   slam    strikes the ground, or all around it   shot   something flies at the hero
##   wave    something rolls through everything     field  ground that hurts for a while
##   rain    marks on the ground, then it falls     call   helpers come
##   heal    mends those around it                  guard  holds up its shield
##   vanish  is gone, and comes back behind you     dodge  springs back
##   rage    a great one's next stage

const FRAME := 0.07  # seconds for each drawing after the blow has landed
const AFTER := 0.085  # and while it straightens up again
const LIT := Color(1.0, 1.0, 1.0)

var foe: Enemy
var now := {}  # the move it is making
var hurry := 1.0  # below 1 when enraged
var stage := 0

var _rests := {}  # move -> seconds until it may be used again
var _forced := -1  # the move that has to follow
var _last := -1
var _done := 0
var _loop_from := 0.0
var _seen := 0  # the drawing shown when the blow was over
var _minions: Array = []
var _trail := 0.0


func _init(f: Enemy) -> void:
	foe = f
	begin_anew()


func begin_anew() -> void:
	stage = 0
	hurry = 1.0
	_rests.clear()
	_forced = -1
	for i in foe.data.moves.size():
		if foe.data.moves[i].kind == "call":
			_rests[i] = 6.0  # not as its very first deed


## Picks a move for this distance; false when none fits yet.
func pick(dist: float) -> bool:
	var fit: Array[int] = []
	for i in foe.data.moves.size():
		if i == _forced:
			fit = [i]
			break
		if _fits(foe.data.moves[i], i, dist):
			fit.append(i)
	_forced = -1
	if fit.size() > 1:
		fit.erase(_last)
	if fit.is_empty():
		return false
	use(fit[randi() % fit.size()])
	return true


func use(i: int) -> void:
	_last = i
	now = foe.data.moves[i]
	if now.has("rest"):
		_rests[i] = float(now.rest)
	_done = 0


## Is there any move that fits this distance?
func reaches(dist: float) -> bool:
	if _forced >= 0:
		return true
	for i in foe.data.moves.size():
		if _fits(foe.data.moves[i], i, dist):
			return true
	return false


func _fits(m: Dictionary, i: int, dist: float) -> bool:
	if m.kind == "rage" or dist < _least(m) or dist > float(m.range[1]) or _rests.get(i, 0.0) > 0.0 or int(m.get("stage", 0)) > stage:
		return false
	match m.kind:
		"call":
			return helpers() == 0
		"heal":
			return not _wounded(float(m.radius)).is_empty()
		"guard", "dodge":
			return foe._since_hurt < 1.2
	return true


func _least(m: Dictionary) -> float:
	return float(m.get("least", m.range[0]))


func helpers() -> int:
	_minions = _minions.filter(func(m) -> bool: return is_instance_valid(m) and m.is_alive())
	return _minions.size()


func send_helpers_away() -> void:
	for m in _minions:
		if is_instance_valid(m) and m.is_alive():
			m.fade()
	_minions.clear()


func _wounded(reach: float) -> Array:
	return foe.get_tree().get_nodes_in_group("enemies").filter(func(e: Enemy) -> bool:
		return e.is_alive() and e.data.has("moves") and e.hp < e.max_hp * 0.8 and e.global_position.distance_to(foe.global_position) < reach)


func tick(delta: float) -> void:
	for i: int in _rests:
		_rests[i] -= delta
	var t: Dictionary = foe.data.get("trail", {})
	if not t.is_empty() and foe.state == Enemy.State.CHASE and foe.velocity.length() > 30.0:
		_trail -= delta
		if _trail <= 0.0:
			_trail = float(t.every)
			_ground(t, foe.global_position, 0.0)


# --- the three parts of a move ------------------------------------------------------
## What is heard when an effect strikes or flies: a sound of AudioManager.FOE_SOUNDS.
const HEARD := {"sweep": "heavy_axe", "axe": "heavy_axe", "quake": "stone_slam", "rock": "stone_slam", "shock": "stone_slam",
	"burst": "fire_breath", "wing": "fire_breath", "wave": "fire_breath", "fireslash": "fire_breath", "trail": "fire_breath",
	"spit": "acid_spit", "poison": "acid_spit", "dark": "dark_spell", "shaman": "dark_spell", "curse": "dark_spell",
	"hands": "dark_spell", "portal": "dark_spell", "shadow": "dark_spell", "wraith": "dark_spell", "shadowcut": "dark_spell",
	"seal": "dark_spell", "judgment": "dark_spell", "greenfire": "dark_spell", "violetfire": "dark_spell",
	"lava": "lava_blast", "meteor": "lava_blast"}


## A blow of fist or weapon on the ground sounds of who strikes it.
func _sound(fx: String, instead: StringName) -> void:
	var key: String = HEARD.get(fx, "")
	if fx == "blow":
		key = {"stone": "stone_slam", "troll": "stone_slam", "men": "heavy_axe"}.get(foe.data.voice, "")
	elif fx == "shock" and foe.data.voice != "stone":
		key = "dark_spell"
	elif fx == "trail" and now.kind == "slam":
		key = "lava_blast"
	if key == "":
		AudioManager.play_sfx(instead, 0.15)
	else:
		AudioManager.play_take(key, 0.88 if foe is GreatFoe else 1.0, instead)


func windup() -> float:
	return float(now.get("windup", 0.5)) * hurry


## It draws back. What strikes a wide piece of ground shows it beforehand.
func begin() -> void:
	if now.kind == "slam" and float(now.radius) >= 40.0:
		_mark(_spot(), float(now.radius), windup())


func _spot() -> Vector2:
	return foe.global_position + foe._attack_dir * float(now.get("far", 0.0)) * Vector2(1.0, 0.75)


func _way() -> float:
	return foe._attack_dir.angle()


func _left() -> bool:
	return foe._attack_dir.x < 0.0


func _layer() -> Node:
	return foe.world.fx_layer if foe.world != null else foe.get_parent()


func _tint() -> Color:
	return Color(now.tint) if now.has("tint") else LIT


## The blow lands, or whatever it is leaves the hand.
func land(p: Node) -> void:
	var at := foe.global_position
	var dir := foe._attack_dir
	var chest := at + Vector2(0, -foe.tall() * 0.4)
	match now.kind:
		"cut":
			_cut(p)
		"slam":
			var spot := _spot()
			hurt_around(spot, float(now.radius))
			_boom(now.fx, spot, float(now.radius))
		"leap":
			AudioManager.play_sfx(&"dodge", 0.2)
			if now.fx == "rush":
				Fx.strip(_layer(), "rush", chest + dir * 60.0, 170.0, _way() - (PI if _left() else 0.0), _left(), LIT, 12.0)
			elif now.fx != "blow":
				Fx.strip(_layer(), now.fx, at - dir * 14.0 + Vector2(0, -8), 60.0, 0.0, _left())
		"shot", "wave":
			var count := int(now.get("count", 1))
			for i in count:
				var turn := (i - (count - 1) / 2.0) * float(now.get("spread", 0.0))
				var from := chest + dir * 14.0 if now.kind == "shot" else at + dir * 18.0
				var to: Vector2 = p.global_position if p != null else at + dir * 100.0
				var straight := (to + Vector2(0, -16) - from).normalized() if now.kind == "shot" else dir
				foe.get_parent().add_child(FoeShot.create(foe, now, from, straight.rotated(turn)))
			_sound(now.fx, &"swing")
		"field":
			_sound(now.fx, &"cast")
			var spot := _spot()
			if now.has("there") and p != null:
				spot = p.global_position
			_ground(now, spot, 0.7 if now.has("there") else 0.0)
		"rain":
			for i in int(now.count):
				var spot: Vector2 = p.global_position if p != null else at
				if i > 0:
					spot += Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.75) * randf_range(50.0, 130.0)
				_mark(spot, float(now.radius), 0.85 + i * 0.16, now)
		"call":
			_call()
		"heal":
			for e: Enemy in _wounded(float(now.radius)):
				e.hp = mini(e.max_hp, e.hp + int(e.max_hp * float(now.power) * (0.4 if e is Boss else 1.0)))
				e._update_bar()
				Fx.strip(_layer(), "heal", e.global_position + Vector2(0, -e.tall() * 0.4), maxf(56.0, e.tall()))
		"vanish":
			foe.hide_away(true)
			Fx.strip(_layer(), "smoke", chest, foe.tall() * 1.1)
		"dodge":
			Fx.strip(_layer(), "smoke", at + Vector2(0, -10), 44.0)
		"rage":
			_sound(now.fx, &"fire")
			Fx.flames(foe.get_parent(), now.fx, at, foe.tall() * 0.85, 1.1)
			if foe.world != null:
				foe.world.shake(0.7)


## Runs while the blow lasts. True when it is over.
func step(p: Node, dist: float) -> bool:
	var t := foe._state_time
	foe.velocity = Vector2.ZERO
	match now.kind:
		"cut":
			if now.has("again") and _done == 0 and t > float(now.again) * hurry:
				_done = 1
				_cut(p)
		"leap":
			var time := float(now.get("seconds", 0.32))
			foe.velocity = foe._attack_dir * float(now.speed) * (1.0 if t < time * 0.75 else 0.5)
			if now.has("lands"):
				if t >= time:
					var fx: String = now.get("after", "blow")
					hurt_around(foe.global_position, float(now.lands))
					_boom(fx, foe.global_position, float(now.lands))
					return true
				return false
			if _done == 0 and p != null and p.is_alive() and dist < foe.radius + 16.0:
				_done = 1
				strike(p)
				_hit_mark(p)
			return t >= time or (foe.get_slide_collision_count() > 0 and t > 0.1)
		"guard":
			foe.guarded = 0.1
			return t >= float(now.seconds)
		"dodge":
			foe.velocity = -foe._attack_dir * float(now.speed)
			return t >= 0.24
		"vanish":
			if t >= 0.5:
				_come_back(p)
				return true
			return false
		"rage":
			return t >= 1.0
		"call", "heal", "field":
			return t >= 0.5
	return t >= 0.3 + float(now.get("again", 0.0)) * hurry


## Shows the drawing for this moment.
func show() -> void:
	var frames: Array = foe.data.clips[now.clip]
	var hit := int(now.hit)
	var t := foe._state_time
	match foe.state:
		Enemy.State.WINDUP:
			_seen = int(clampf(t / windup(), 0.0, 0.999) * maxi(1, hit))
		Enemy.State.ATTACK:
			_seen = hit + int(t / FRAME)
			if now.has("loop"):
				_seen = int(now.loop[0]) + int(t / FRAME) % (int(now.loop[1]) - int(now.loop[0]) + 1)
			elif now.kind == "guard":
				_seen = mini(_seen, frames.size() - 4)
			_seen = mini(_seen, frames.size() - 1)
		Enemy.State.RECOVER:
			var back: String = now.clip + "-back"
			if foe.data.clips.has(back):
				if t < foe.data.clips[back].size() * 0.1:
					foe._show(back, int(t / 0.1))
				else:
					foe.stand()
				return
			var i := _seen + 1 + int(t / AFTER)
			if i >= frames.size():
				foe.stand()
				return
			foe._show(now.clip, i)
			return
	foe._show(now.clip, _seen)


## How long it needs to straighten up.
func rest_time() -> float:
	var left: int = foe.data.clips[now.clip].size() - _seen
	return clampf(left * AFTER, 0.25, 0.7) * hurry


# --- what lands ------------------------------------------------------------------------
func strike(p: Node, power := -1.0) -> void:
	p.take_damage(foe.might() * (float(now.power) if power < 0.0 else power), foe.global_position)


func _cut(p: Node) -> void:
	var at := foe.global_position
	var dir := foe._attack_dir
	var reach := float(now.reach)
	var size := float(now.get("size", 1.0))
	var chest := at + Vector2(0, -minf(foe.tall() * 0.4, 34.0))
	AudioManager.play_sfx(&"swing", 0.2)
	if HEARD.has(now.fx):
		_sound(now.fx, &"swing")
	match now.fx:
		"bite":
			Fx.strip(_layer(), "bite", chest + dir * reach * 0.75, 40.0, 0.0, false, LIT, 24.0)
		"thrust":
			Fx.strip(_layer(), "thrust", chest + dir * reach * 0.7, reach * 1.3, _way() - (PI if _left() else 0.0), _left(), _tint(), 14.0)
		"claw", "shadowcut":
			Fx.strip(_layer(), now.fx, chest + dir * reach * 0.6, reach * 1.1, 0.0, _left(), _tint())
		"blow":
			Fx.strip(_layer(), "spark", chest + dir * reach * 0.7, 40.0)
		_:
			Fx.strip(_layer(), now.fx, chest + dir * reach * 0.3 * Vector2(1, 0.7), reach * 1.9 * minf(size, 1.15), 0.0, _left(), _tint(), 20.0)
	var hit := false
	for who: Node2D in _victims():
		if Combat.in_arc(at, dir, who.global_position, reach + 6.0, float(now.arc)):
			strike(who)
			hit = true
			if now.has("push") and who == p and "velocity" in who:
				who.velocity = dir * float(now.push)
	if hit and now.has("drinks"):
		foe.hp = mini(foe.max_hp, foe.hp + int(foe.might() * float(now.drinks)))
		foe._update_bar()


func _hit_mark(p: Node2D) -> void:
	Fx.strip(_layer(), "spark", p.global_position + Vector2(0, -18), 44.0)


func _victims() -> Array:
	var out: Array = []
	var hero := foe.player()
	if hero != null and hero.is_alive():
		out.append(hero)
	out.append_array(foe.get_tree().get_nodes_in_group("skeletons"))
	return out


func hurt_around(at: Vector2, reach: float, power := -1.0) -> void:
	for who: Node2D in _victims():
		var off := who.global_position - at
		if Vector2(off.x, off.y / 0.75).length() < reach + 6.0:
			who.take_damage(foe.might() * (float(now.get("power", 1.0)) if power < 0.0 else power), at)


func _boom(fx: String, at: Vector2, reach: float) -> void:
	var lift := Vector2(0, -foe.tall() * 0.35) if fx == "sweep" else Vector2.ZERO
	if fx == "trail":
		Fx.flames(foe.get_parent(), fx, at, reach)
		_sound(fx, &"slam")
		if foe.world != null:
			foe.world.shake(0.6)
		return
	var s := Fx.strip(_layer(), fx, at + lift, reach * 2.3, 0.0, _left() and fx == "sweep", _tint(), 15.0)
	if not fx in ["sweep", "burst"]:
		_lay(s)
	_sound(fx, &"slam")
	if foe.world != null:
		foe.world.shake(0.3 if reach < 60.0 else 0.6)


## On the ground, under everyone's feet.
func _lay(s: Sprite2D) -> void:
	s.z_as_relative = false
	s.z_index = -1


func _mark(at: Vector2, reach: float, delay: float, lands := {}) -> void:
	_layer().add_child(FoeMark.create(foe, at, reach, delay, lands))


func _ground(spec: Dictionary, at: Vector2, delay: float) -> void:
	_layer().add_child(FoeField.create(foe, spec, at, delay))


func _call() -> void:
	foe.cry("call", 0.9)
	if HEARD.has(now.fx):
		_sound(now.fx, &"cast")
	if now.fx != now.at:
		_lay(Fx.strip(_layer(), now.fx, foe.global_position, 150.0, 0.0, false, LIT, 10.0))
	if foe.world == null:
		return
	for i in int(now.count):
		var at := foe.global_position
		for k in 12:
			var to := foe.global_position + Vector2.from_angle(TAU * i / int(now.count) + k * 0.5) * Vector2(foe.radius + 74.0, foe.radius + 50.0)
			if foe.world.is_walkable(to) and foe._open(to):
				at = to
				break
		var ally: Enemy = foe.world.spawn_enemy(now.who, maxi(1, foe.level - 3), at, Rect2(at - Vector2(60, 60), Vector2(120, 120)))
		ally.respawns = false
		ally.helper = true
		ally._since_hurt = 0.0
		ally._sprite.modulate.a = 0.0
		ally._stun = 0.7
		ally.create_tween().tween_property(ally._sprite, "modulate:a", 1.0, 0.6)
		Fx.strip(_layer(), now.at, at + (Vector2(0, -20) if now.at != "portal" else Vector2.ZERO), 78.0, 0.0, false, LIT, 11.0)
		_minions.append(ally)


## Out of the smoke again, behind the hero when there is room.
func _come_back(p: Node) -> void:
	var at := foe.global_position
	if p != null and p.is_alive() and foe.world != null:
		var away: Vector2 = (p.global_position - at).normalized()
		for turn in [0.0, 0.7, -0.7, 1.4, -1.4]:
			var to: Vector2 = p.global_position + away.rotated(turn) * (foe.radius + 28.0)
			if foe.world.is_walkable(to) and foe.world.is_walkable(to + Vector2(0, -8)) and not foe.world.in_safe_zone(to):
				foe.global_position = to
				break
		foe._attack_dir = (p.global_position - foe.global_position).normalized()
		foe._facing = signf(foe._attack_dir.x) if foe._attack_dir.x != 0.0 else 1.0
	foe.hide_away(false)
	Fx.strip(_layer(), "smoke", foe.global_position + Vector2(0, -foe.tall() * 0.4), foe.tall())
	for i in foe.data.moves.size():
		if foe.data.moves[i].clip == now.get("then", ""):
			_forced = i


## Some burst when they fall.
func ends() -> void:
	var e: Dictionary = foe.data.get("ends", {})
	if not e.is_empty():
		_mark(foe.global_position, float(e.radius), float(e.wait), {"fx": e.fx, "power": e.power})
