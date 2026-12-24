class_name Skeleton
extends Enemy
## A dead knight the Necromancer calls up. It climbs out of a grave, follows the
## hero, fights what comes near and draws blows onto itself, until its time or
## its strength is spent.
## Sheet: 8 drawings a row; idle, walk, attack (down, up, side each), rise, fall.

enum Act { RISE, SERVE, STRIKE, FALL }

const DATA := {
	"name": "Skeleton Knight", "title": "Skeleton Knight", "sheet": "res://assets/enemies/skeleton_knight.png", "frame": [160, 152], "foot": 138,
	"clips": ["idle_down", "idle_up", "idle_side", "walk_down", "walk_up", "walk_side", "hit_down", "hit_up", "hit_side", "rise", "fall"],
	"scale": 0.5, "tall": 50.0, "radius": 9.0, "hp": 1, "attack": 1, "defense": 0, "speed": 125.0, "behaviour": "slash", "voice": "", "voice_pitch": 1.0,
}
const COUNT := 2
const SECONDS := 20.0
const HEALTH := 0.6     # of the hero's
const DAMAGE := 0.4     # of the hero's spell strength, each blow
const SIGHT := 160.0    # how far from the hero it looks for a fight
const STRAY := 330.0    # farther than this, it comes up again beside the hero
const RISING := 1.15
const DIGS := 0.45      # the grave is open, and it starts to climb
const BLOW := 0.6
const LANDS := 0.27     # when in the blow the sword bites

var act := Act.RISE
var hero: Player
var foe: Enemy
var place := 0          # which side of the hero it keeps to
var power := 1.0
var life := SECONDS

var _look := Vector2.DOWN
var _search := 0.0
var _landed := false
var _back: Sprite2D     # the grave behind it, and the earth in front of it
var _front: Sprite2D


static func all(p: Player) -> Array:
	return p.get_tree().get_nodes_in_group("skeletons").filter(func(s: Skeleton) -> bool: return s.act != Act.FALL)


static func most() -> int:
	return COUNT + int(Progression.modifier("summon_count"))


## Raise Skeleton: those from before crumble, and new ones climb out in front of the hero.
static func call_up(p: Player, strength: float) -> void:
	for s: Skeleton in all(p):
		s.crumble()
	var many := most()
	for i in many:
		var side := (i - (many - 1) / 2.0) * 70.0
		var off := p.aim * 62.0 + p.aim.orthogonal() * side
		var at := SkillMoves.reachable(p, p.global_position + off * Vector2(1.25, 1.0), 190.0)  # a grave is wider than deep
		SkillMoves.later(p, 0.14 * i, func() -> void: raise(p, at, strength, i))


static func raise(p: Player, at: Vector2, strength: float, which := 0) -> Skeleton:
	var s := Skeleton.new()
	s.data = DATA
	s.id = "skeleton_knight"
	s.level = Progression.level()
	s.hero = p
	s.world = p.world
	s.position = at
	s.home = at
	s.power = strength
	s.place = which
	s.respawns = false
	s._look = p.aim
	p.get_parent().add_child(s)
	return s


func _ready() -> void:
	super._ready()
	remove_from_group("enemies")
	add_to_group("skeletons")
	collision_layer = 0
	collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER
	max_hp = maxi(1, int(hero.max_hp() * HEALTH * power * (1.0 + Progression.modifier("summon_health"))))
	hp = max_hp
	_bar_fill.color = Color(0.7, 0.45, 1.0)
	_bar.get_child(2).queue_free()  # its level says nothing: it is the hero's
	_shadow.visible = false
	_sprite.visible = false
	_dig()


func _dig() -> void:
	act = Act.RISE
	_state_time = 0.0
	GreatFx.put(get_parent(), "soul_circle", position, RISING + 0.35).z_index = GreatFx.UNDER
	GreatFx.glow(world, position, Color(0.7, 0.4, 1.0), 1.0, 0.8, 0.5, 0.9)
	for front in [false, true]:
		var g := Sprite2D.new()
		g.texture = load("res://assets/fx/grave.png")
		g.region_enabled = true
		g.centered = false
		Hd.fit(g, 2.0)
		add_child(g)
		if front:
			_front = g
		else:
			_back = g
			move_child(g, _sprite.get_index())
	_draw_grave()
	AudioManager.play_sfx(&"slam", 0.15)


func is_alive() -> bool:
	return act != Act.FALL


## Up and about, so that blows can reach it.
func fights() -> bool:
	return act == Act.SERVE or act == Act.STRIKE


func is_invulnerable() -> bool:
	return not fights()


func crumble() -> void:
	if act == Act.FALL:
		return
	act = Act.FALL
	_state_time = 0.0
	foe = null
	_bar.visible = false
	_sprite.position = Vector2.ZERO
	_sprite.visible = true
	_drop_grave()
	_sprite.z_index = -1
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(self, "modulate:a", 0.0, 0.5)
	tw.tween_callback(queue_free)


## An enemy strikes it, as it would the player.
func take_damage(blow: float, from_pos: Vector2, _spell := false) -> int:
	if not fights():
		return 0
	var r := Combat.roll(blow, 1.0, Equipment.stat("defense") * 0.6, 0.0, 1.5, _rng)
	hp -= r.amount
	_flash = 0.1
	_update_bar()
	velocity = (global_position - from_pos).normalized() * 90.0
	Fx.text(hero._fx_parent(), global_position + Vector2(0, -tall()), str(r.amount), Color("b99ae0"))
	AudioManager.play_sfx(&"hit", 0.2)
	if hp <= 0:
		hp = 0
		crumble()
	return r.amount


func _physics_process(delta: float) -> void:
	_t += delta
	_state_time += delta
	_flash = maxf(0.0, _flash - delta)
	_cooldown = maxf(0.0, _cooldown - delta)
	if act == Act.FALL:
		_draw_row(10, int(_state_time * 11.0))
		return
	if not is_instance_valid(hero) or not hero.is_alive() or (world != null and world.indoors != ""):
		crumble()
		return
	if act == Act.RISE:
		_climb()
		return
	life -= delta
	if life <= 0.0:
		crumble()
		return
	if act == Act.STRIKE:
		_strike(delta)
	else:
		_serve(delta)
	_draw_self()


func _climb() -> void:
	_draw_grave()
	var up := _state_time - DIGS
	_sprite.visible = up > 0.0
	_sprite.position.y = -23.0 * (1.0 - clampf((up - 0.4) / 0.28, 0.0, 1.0))
	_draw_row(9, int(up * 16.0))
	if _state_time >= RISING:
		_drop_grave()
		_shadow.visible = true
		_sprite.position = Vector2.ZERO
		act = Act.SERVE


## The mound breaks open, burns, and sinks again; its near half hides the legs.
func _draw_grave() -> void:
	if _back == null:
		return
	var left := RISING + 0.06 - _state_time
	var at := mini(7, int(_state_time * 18.0)) if _state_time < 0.45 else 8 + int(_state_time * 12.0) % 8
	if left < 0.4:
		at = clampi(int(left * 20.0), 0, 7)
	var cut := clampf(120.0 + _sprite.position.y * 2.0, 60.0, 160.0)
	_back.region_rect = Rect2(at * 160, 0, 160, 160)
	_back.position = Vector2(-40, -58)
	_front.visible = _sprite.visible
	_front.region_rect = Rect2(at * 160, cut, 160, 160 - cut)
	_front.position = Vector2(-40, -58 + cut / 2.0)


func _drop_grave() -> void:
	for g: Sprite2D in [_back, _front]:
		if g != null:
			g.queue_free()
	_back = null
	_front = null


func _serve(delta: float) -> void:
	_search -= delta
	if foe != null and (not is_instance_valid(foe) or not foe.is_alive()):
		foe = null
		_search = 0.0
	if _search <= 0.0:
		_search = 0.3
		foe = _nearest_foe()
	if global_position.distance_to(hero.global_position) > STRAY:
		_come_along()
		return
	if foe != null:
		var to := foe.global_position - global_position
		_look = to
		if to.length() < foe.radius + 24.0:
			velocity = Vector2.ZERO
			if _cooldown <= 0.0:
				act = Act.STRIKE
				_state_time = 0.0
				_landed = false
		else:
			velocity = _way_to(foe.global_position) * float(data.speed)
	else:
		var side := (place - (most() - 1) / 2.0) * 34.0
		var spot := hero.global_position - hero._heading * 26.0 + hero._heading.orthogonal() * (side if absf(side) > 1.0 else 30.0)
		var to := spot - global_position
		if to.length() < 9.0 or (velocity == Vector2.ZERO and to.length() < 26.0):
			velocity = Vector2.ZERO
		else:
			velocity = _way_to(spot) * minf(float(data.speed), 40.0 + to.length() * 2.0)
			_look = velocity if velocity.length() > 4.0 else _look
	var going := velocity
	velocity += _apart()
	_go(delta)
	velocity = going


func _strike(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	_go(delta)
	if not _landed and _state_time >= LANDS:
		_landed = true
		AudioManager.play_sfx(&"swing", 0.2)
		if is_instance_valid(foe) and foe.is_alive() and foe.global_position.distance_to(global_position) < foe.radius + 38.0:
			var might := Equipment.stat("magic_attack") + Equipment.stat("intelligence") * 0.5
			var worth := DAMAGE * power * (1.0 + Progression.modifier("summon_damage") + Progression.modifier("damage_bonus") + Progression.modifier("skill_damage"))
			var r := Combat.roll(might, worth, float(foe.defense), 0.05, 1.5, _rng)
			foe.take_hit(r.amount, r.crit, global_position, 24.0, 0.0, {"minion": true})
			foe.provoke(self)
	if _state_time >= BLOW:
		act = Act.SERVE
		_cooldown = 0.55


## What is nearest to it among all that is close to the hero.
func _nearest_foe() -> Enemy:
	var best: Enemy = null
	var least := INF
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if not e.is_alive() or e.global_position.distance_to(hero.global_position) > SIGHT + e.radius or (e is Boss and not e.engaged):
			continue
		var far := e.global_position.distance_to(global_position) - (30.0 if e == foe else 0.0)
		if far < least:
			least = far
			best = e
	return best


func _come_along() -> void:
	position = SkillMoves.reachable(hero, hero.global_position + Vector2(-34 if place % 2 == 0 else 34, 12), 60.0)
	velocity = Vector2.ZERO
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.35)
	GreatFx.put(get_parent(), "soul_circle", position, 0.8).z_index = GreatFx.UNDER


## They keep out of each other's way.
func _apart() -> Vector2:
	var push := Vector2.ZERO
	for s: Skeleton in all(hero):
		var off := global_position - s.global_position
		if s != self and off.length() < 26.0:
			push += (off.normalized() if off.length() > 0.1 else Vector2.RIGHT.rotated(place)) * (26.0 - off.length()) * 5.0
	return push


func _draw_self() -> void:
	var row := 2 if absf(_look.x) > absf(_look.y) * 0.8 else 0 if _look.y >= 0.0 else 1
	if act == Act.STRIKE:
		_draw_row(6 + row, int(_state_time / BLOW * 8.0))
	elif velocity.length() > 12.0 and _held < 0.15:
		_draw_row(3 + row, int(_t / 0.08) % 8)
	else:
		_draw_row(row, int(_t / 0.13) % 8)
	_sprite.flip_h = row == 2 and _look.x < 0.0


func _draw_row(row: int, at: int) -> void:
	_sprite.frame = row * 8 + clampi(at, 0, 7)
	_sprite.modulate = Color(3, 3, 3) if _flash > 0.0 else Color(0.62, 0.6, 0.75) if fights() and life < 2.0 and int(life * 8.0) % 2 == 0 else Color.WHITE
