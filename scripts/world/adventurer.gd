class_name Adventurer
extends CharacterBody2D
## One of the eight of the guild, near enough to be seen. Who is where, who has hired whom
## and how they fare out of sight is the business of GuildLife; what their blows and skills
## do is in GuildMoves. Here they walk, talk, and decide what to do in a fight.
## Monsters strike at them as at everybody in the group "allies".

enum Task { HALL, LINE, HUNT, WITH }  # in the guild's hall; walking in a party; on their hunting ground; beside the hero

const PACE := 64.0
const RADIUS := 7.0
const SIGHT := 175.0  # how far from where they belong they go for a foe
const LOST := 330.0  # farther behind than this they come up beside the hero again
const CLOSE := {"garrick": 27.0, "nyra": 21.0, "torren": 25.0, "halla": 38.0, "liora": 125.0, "kestrel": 150.0, "corvin": 135.0, "edda": 112.0}
const TOO_CLOSE := 52.0  # whoever shoots steps back from a foe as near as this
const CALLED := 145.0  # farther than this from the hero whom they walk with, they leave a fight and catch up
const NEAR_AGAIN := 85.0
const TOUGH := [0.5, 0.65]  # so much of a blow reaches somebody who is hired, who cannot dodge like the hero: in front, at a distance
const MENDS := 0.02  # of their health in a second, once a fight is over
const REST := 0.55
const CALM := Vector2(3.0, 5.0)  # after a skill only plain blows for so long
const KNEELS := 10.0  # so long there is time to help up whom the hero has hired
const BADLY := 0.3

var who := ""
var life: GuildLife
var world: Node
var task := Task.HALL
var hired := false
var hp := 1
var max_hp := 1
var fig: GuildArt.Figure
var foe: Enemy
var anchor := Vector2.ZERO  # where they belong now
var facing := Vector2.DOWN  # how they stand once they are there
var path: Array[Vector2] = []  # in the hall
var acting := ""  # the blow or skill under way
var down := 0.0  # how long they have knelt
var safe := false  # out of reach: in a leap, or gone
var rests := {}  # skill -> when it may be used again (GuildLife.now)
var next_skill := 0.0
var place := 0  # which side of the hero
var _plans: Array = []  # [seconds left, what then]
var _rest := 0.0
var _search := 0.0
var _began := -100.0  # when this fight began
var _fought := -100.0  # when there was last a foe
var _walk_to := Vector2.INF
var _roam_in := 0.0
var _stuck := 0.0
var _way: PackedVector2Array = []
var _way_in := 0.0
var _mending := 0.0
var _called := false  # the hero has walked on
var _bar: ColorRect
var _bubble: PanelContainer
var _bubble_for := 0.0
var _rng := RandomNumberGenerator.new()


static func create(id: String, of: GuildLife, at: Vector2, how: Task) -> Adventurer:
	var a := Adventurer.new()
	a.name = "Adventurer_" + id
	a.who = id
	a.life = of
	a.world = of.world
	a.position = at
	a.anchor = at
	a.task = how
	a.hired = how == Task.WITH
	a._rng.randomize()
	return a


func _ready() -> void:
	add_to_group("allies")
	add_to_group("adventurers")
	if not hired:  # those who walk beside the hero would always be nearer than anybody else
		add_to_group("interactable")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER
	var shape := CollisionShape2D.new()
	var round := CircleShape2D.new()
	round.radius = RADIUS
	shape.shape = round
	shape.position = Vector2(0, -3)
	add_child(shape)
	add_child(Fx.shadow(0.75))
	fig = GuildArt.Figure.new(who)
	add_child(fig)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.06, 0.85)
	back.position = Vector2(-13, -56)
	back.size = Vector2(26, 4)
	back.z_index = 20
	add_child(back)
	_bar = ColorRect.new()
	_bar.color = Color("6fa8dc") if hired else Color("7fae6a")
	_bar.position = Vector2(1, 1)
	back.add_child(_bar)
	_bubble = Npc.make_bubble()
	add_child(_bubble)
	max_hp = life.health_of(who, hired)
	hp = maxi(1, int(max_hp * life.share_of(who)))
	_show_health()


func about() -> Dictionary:
	return GuildLife.people()[who]


func display_name() -> String:
	return about().name


func share() -> float:
	return float(hp) / max_hp


func is_alive() -> bool:
	return hp > 0


func fights() -> bool:
	return hp > 0 and not safe and visible and task != Task.HALL


func is_invulnerable() -> bool:
	return not fights()


func is_busy() -> bool:
	return acting != "" or foe != null


# --- talking ----------------------------------------------------------------------
func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return display_name()


func can_interact() -> bool:
	return visible and hp > 0 and not is_busy() and _bubble_for <= 0.0


func interact(_w: Node) -> void:
	fig.look(world.player.global_position - global_position)
	_roam_in = maxf(_roam_in, 4.0)
	chat(true)


## One of their thoughts, aloud.
func chat(asked := false) -> void:
	var i := life.next_word(who)
	var line: String = about().walk[i]
	say(line, "%s_walk_%d" % [who, i + 1], asked)


func say(line: String, clip: String, now := false) -> bool:
	if not now and not life.may_speak():
		return false
	var time := AudioManager.say_aloud("guild_%s" % clip, global_position.distance_to(world.player.global_position), now, 260.0, true)
	(_bubble.get_child(0) as Label).text = line
	_bubble.size = Vector2.ZERO
	_bubble_for = maxf(2.4, time + 0.5)
	life.spoke(_bubble_for)
	return true


## One of two lines for the same moment.
func _say_one(of: String) -> void:
	var i := _rng.randi() % 2
	say(about()[of][i], "%s_%s_%d" % [who, of, i + 1])


func cry(what := "cry") -> void:
	AudioManager.play_guild("%s_%s" % [who, what])


# --- being hurt and helped --------------------------------------------------------
func take_damage(blow: float, from: Vector2, _spell := false) -> int:
	if not fights():
		return 0
	var sheltered := GuildLife.shelter(global_position)
	var r := Combat.roll(blow, 1.0, (Equipment.stat("defense") * 0.7 if hired else 0.0) * float(life.trade(who).defence) / 100.0, 0.0, 1.5, _rng)
	var amount := maxi(1, int(r.amount * (1.0 - sheltered) * (0.55 if life.now < float(rests.get("_guard", 0.0)) else 1.0) * (TOUGH[int(CLOSE[who] > 60.0)] if hired else 1.0)))
	hp = maxi(0, hp - amount)
	_show_health()
	Fx.text(world.fx_layer, global_position + Vector2(0, -52), str(amount), Color("d8c9a0"))
	AudioManager.play_sfx(&"hit", 0.2)
	fig.modulate = Color(2.2, 2.0, 2.0)
	create_tween().tween_property(fig, "modulate", Color.WHITE, 0.16)
	if hp == 0:
		_fall()
	elif share() < 0.35 and life.now > float(rests.get("_hurt", 0.0)):
		rests["_hurt"] = life.now + 14.0
		if not say(about().hurt, who + "_ouch"):
			cry("hurt")
	return amount


func _fall() -> void:
	_plans.clear()
	acting = ""
	foe = null
	safe = false
	velocity = Vector2.ZERO
	down = 0.0
	fig.visible = true
	fig.play("kneel")
	cry("hurt")
	say(about().kneel, who + "_kneel", hired)


func mend(part: float) -> void:
	if hp <= 0:
		return
	var before := hp
	hp = mini(max_hp, hp + int(max_hp * part))
	_show_health()
	if hp > before:
		Fx.text(world.fx_layer, global_position + Vector2(0, -52), "+%d" % (hp - before), Color("9fdc8a"))


func get_up(part: float) -> void:
	hp = maxi(1, int(max_hp * part))
	down = 0.0
	fig.play("stand")
	_show_health()


func _show_health() -> void:
	_bar.size = Vector2(24.0 * hp / max_hp, 2)
	life.note_health(who, share())


# --- every step -------------------------------------------------------------------
func later(ticks: float, what: Callable) -> void:
	_plans.append([ticks * GuildArt.TICK, what])


func _physics_process(delta: float) -> void:
	_bubble_for -= delta
	_bubble.visible = _bubble_for > 0.0
	if _bubble.visible:
		_bubble.position = Vector2(-_bubble.size.x * 0.25, -60.0 - _bubble.size.y * 0.5)
	var due := []
	for p: Array in _plans:
		p[0] -= delta
		if p[0] <= 0.0:
			due.append(p)
	for p: Array in due:
		_plans.erase(p)
		p[1].call()
	_bar.get_parent().visible = hp > 0 and (hp < max_hp or foe != null) and task != Task.HALL and not safe
	_rest -= delta
	if hp <= 0:
		_kneel(delta)
		return
	if hired:
		var far := position.distance_to(world.player.position)
		if far > LOST:  # through a door or a portal, or left behind in the middle of a blow
			come_along()
			return
		_called = far > (NEAR_AGAIN if _called else CALLED)
		if _called and not safe and (acting == "attack" or far > CALLED + 30.0):
			_stop()
	if acting != "":
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
		if not safe:
			move_and_slide()
		if fig.is_over():
			acting = ""
			_rest = REST * _rng.randf_range(0.8, 1.25)
			fig.play("stand")
		return
	if task == Task.HALL:
		_in_the_hall(delta)
		return
	if _called:
		foe = null
	else:
		_look_for_foes(delta)
	if hired and hp < max_hp and foe == null and life.now - _fought > 5.0:
		_mending += max_hp * MENDS * delta
		if _mending >= 1.0:
			hp = mini(max_hp, hp + int(_mending))
			_mending = fmod(_mending, 1.0)
			_show_health()
	if foe != null:
		_fight(delta)
	else:
		_go_where_they_belong(delta)


## Breaks off what is under way.
func _stop() -> void:
	acting = ""
	_plans.clear()
	safe = false
	fig.visible = true
	fig.position.y = 0.0
	fig.play("stand")


func _kneel(delta: float) -> void:
	down += delta
	velocity = Vector2.ZERO
	if hired:
		if down > KNEELS:
			life.lose(who)
	elif down > 5.0 and foes_near(150.0).is_empty():
		get_up(0.3)


# --- where to ---------------------------------------------------------------------
func _in_the_hall(delta: float) -> void:
	if path.is_empty():
		velocity = Vector2.ZERO
		if fig.clip != "stand":
			fig.play("stand")
			fig.look(facing)
		return
	var to := path[0] - position
	var step := PACE * 0.9 * delta
	if to.length() <= step:
		position = path.pop_front()
		return
	position += to.normalized() * step
	_show_walk(to, PACE * 0.9)


func _go_where_they_belong(delta: float) -> void:
	var fast := PACE
	match task:
		Task.WITH:
			var hero: Player = world.player
			var far := position.distance_to(hero.position)
			if far > LOST or _stuck > 2.5:
				come_along()
				return
			var way := hero._heading
			anchor = hero.position - way * 24.0 + way.orthogonal() * (26.0 if place == 0 else -26.0)
			if far < 46.0 and hero.velocity.length() < 10.0:
				anchor = position  # close enough: nobody shuffles about behind a hero who stands
			fast = clampf(40.0 + position.distance_to(anchor) * 2.2, PACE, hero.speed() * (2.0 if _called else 1.5))
		Task.HUNT:
			_roam_in -= delta
			if _roam_in <= 0.0:
				_roam_in = _rng.randf_range(3.0, 7.0)
				var to: Vector2 = anchor + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(20.0, 90.0)
				if world.is_walkable(to):
					_walk_to = to
			_step(_walk_to if _walk_to != Vector2.INF else position, PACE * 0.6, delta, 6.0)
			return
		Task.LINE:
			fast = PACE * 1.5 if position.distance_to(anchor) > 14.0 else PACE
	_step(anchor, fast, delta, 9.0 if task == Task.WITH else 3.0)


## One step to there, around what is in between.
func _step(to: Vector2, fast: float, delta: float, near: float) -> void:
	var off := to - position
	if off.length() <= near:
		velocity = Vector2.ZERO
		_stuck = 0.0
		_stand()
		return
	var dir := _way_to(to)
	velocity = dir * minf(fast, off.length() / delta) + life.apart(self)
	var from := position
	move_and_slide()
	var moved := position.distance_to(from) / delta
	_stuck = _stuck + delta if moved < fast * 0.25 else 0.0
	if moved > 9.0:
		_show_walk(velocity, moved)
	else:
		_stand()


func _stand() -> void:
	if fig.clip != "stand":
		fig.play("stand")


func _show_walk(dir: Vector2, fast: float) -> void:
	fig.play("walk")
	fig.pace = clampf(fast / PACE, 0.6, 2.0)
	fig.look(dir)


func _way_to(to: Vector2) -> Vector2:
	var straight := (to - position).normalized()
	_way_in -= get_physics_process_delta_time()
	if open_to(to):
		_way.clear()
		return straight
	if _way_in <= 0.0:
		_way_in = 0.7
		_way = life.way_for(self, to)
	while _way.size() > 1 and (_way[0].distance_to(position) < 8.0 or open_to(_way[1])):
		_way.remove_at(0)
	if not _way.is_empty() and _way[0].distance_to(position) > 3.0:
		return (_way[0] - position).normalized()
	for turn: float in [0.7, -0.7, 1.4, -1.4]:
		if open_to(position + straight.rotated(turn) * 30.0):
			return straight.rotated(turn)
	return straight


## Is there nothing solid between here and there?
func open_to(to: Vector2) -> bool:
	var reach := to - position
	reach = reach.limit_length(maxf(1.0, reach.length() - 4.0))
	var side := reach.normalized().orthogonal() * (RADIUS + 1.0)
	var space := get_world_2d().direct_space_state
	for s: Vector2 in [side, -side]:
		var from := global_position + Vector2(0, -3) + s
		if not space.intersect_ray(PhysicsRayQueryParameters2D.create(from, from + reach, collision_mask)).is_empty():
			return false
	return true


## Beside the hero again, wherever that is now.
func come_along() -> void:
	_stuck = 0.0
	_way.clear()
	_stop()
	var hero: Player = world.player
	position = SkillMoves.reachable(hero, hero.position + Vector2(-26 if place == 0 else 26, -6), 40.0)
	velocity = Vector2.ZERO
	foe = null
	fig.modulate.a = 0.0
	create_tween().tween_property(fig, "modulate:a", 1.0, 0.3)


# --- fighting ---------------------------------------------------------------------
func foes_near(reach: float, at := Vector2.INF) -> Array:
	var from := global_position if at == Vector2.INF else at
	return get_tree().get_nodes_in_group("enemies").filter(func(e: Enemy) -> bool:
		return e.is_alive() and not e.gone and e.global_position.distance_to(from) < reach + e.radius)


## Whom they stand by: the hero and whoever else is hired, or their own party.
func friends(reach := 240.0) -> Array:
	var out: Array = life.party_of(who).filter(func(a: Adventurer) -> bool: return a.global_position.distance_to(global_position) < reach)
	if hired and world.player.is_alive():
		out.append(world.player)
	return out


static func health(f: Node2D) -> float:
	return float(f.hp()) / maxf(1.0, f.max_hp()) if f is Player else f.share()


static func is_strong(e: Enemy) -> bool:
	return e is Boss or e.data.get("kind", "") in ["elite", "boss"]


func _look_for_foes(delta: float) -> void:
	if foe != null and (not is_instance_valid(foe) or not foe.is_alive() or foe.gone):
		foe = null
		_search = 0.0
		if foes_near(SIGHT, _centre()).is_empty() and life.now - _began > 5.0 and _rng.randf() < 0.5:
			_say_one("won")
	_search -= delta
	if _search > 0.0:
		return
	_search = 0.3
	var had := foe
	foe = _best_foe()
	if foe == null:
		return
	if had == null and life.now - _fought > 9.0:
		_began = life.now
		next_skill = maxf(next_skill, life.now + _rng.randf_range(0.4, 1.6))
		if _rng.randf() < 0.6:
			_say_one("start")
	_fought = life.now


func _centre() -> Vector2:
	return world.player.global_position if hired else anchor


## The nearest one, but nobody goes for what another of them already fights if there are more.
func _best_foe() -> Enemy:
	var best: Enemy = null
	var least := INF
	var centre := _centre()
	for e: Enemy in foes_near(SIGHT, centre):
		if (e is Boss and not e.engaged) or life.stands_back(e):
			continue
		if hired and e.state in [Enemy.State.IDLE, Enemy.State.PATROL, Enemy.State.RETURN] and not e.met_the_hero and e.global_position.distance_to(centre) > 110.0:
			continue  # they start no fight the hero does not want
		if task == Task.LINE and e.global_position.distance_to(global_position) > 110.0:
			continue
		var far := e.global_position.distance_to(global_position) - (40.0 if e == foe else 0.0)
		for a: Adventurer in life.party_of(who):
			if a != self and a.foe == e:
				far += 35.0
		if far < least:
			least = far
			best = e
	return best


func _fight(delta: float) -> void:
	var off := foe.global_position - global_position
	var reach: float = CLOSE[who] + foe.radius
	if life.now >= next_skill and _rest <= 0.0:
		var plan := GuildMoves.choose(self)
		if not plan.is_empty():
			begin(plan[0], plan[1])
			return
	var shoots: bool = CLOSE[who] > 60.0
	var hurt := share() < BADLY
	if shoots and (off.length() < TOO_CLOSE or (hurt and off.length() < reach * 0.8)) and _rest > 0.0:
		var back: Vector2 = global_position - off.normalized() * 40.0
		if open_to(back):
			_step(back, PACE * 1.2, delta, 2.0)
			return
	if off.length() <= reach and (not shoots or _sees(foe)):
		velocity = Vector2.ZERO
		if _rest <= 0.0:
			begin("attack", foe)
		else:
			var push := life.apart(self)
			if push.length() > 8.0:
				velocity = push
				move_and_slide()
			_stand()
			fig.look(off)
		return
	_step(foe.global_position - off.normalized() * (reach - 6.0) if not shoots else foe.global_position, PACE * (1.45 if hired else 1.25), delta, 2.0)


func _sees(e: Enemy) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -3), e.global_position + Vector2(0, -3), Combat.LAYER_WORLD)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


## Starts a blow or a skill at a foe or for a friend.
func begin(what: String, at: Node2D) -> void:
	acting = what
	velocity = Vector2.ZERO
	if at != null and at != self:
		fig.look(at.global_position - global_position)
	fig.play(what)
	if what == "attack":
		if _rng.randf() < 0.22 and life.now > float(rests.get("_cry", 0.0)):
			rests["_cry"] = life.now + 4.0
			cry()
	else:
		next_skill = life.now + _rng.randf_range(CALM.x, CALM.y)
		rests[what] = life.now + float(GuildMoves.RESTS[what] if what != "ultimate" else GuildMoves.GREAT_REST)
		var great := what == "ultimate"
		if not say(about().shout if great else about().skills[what], "%s_%s" % [who, "shout" if great else what], great):
			cry()
	GuildMoves.start(self, what, at)


## What a blow of theirs is worth. Beside the hero they grow with the hero; the others are
## as strong as the land they hunt in.
func strike(e: Enemy, mult: float, opts := {}) -> void:
	if e == null or not is_instance_valid(e) or not e.is_alive():
		return
	mult *= float(life.trade(who).attack) / 100.0 * (1.0 + GuildLife.cheer(who))
	var all := opts.merged({"minion": true})
	var amount := 0
	var crit := false
	if hired:
		var r := Combat.roll(Equipment.stat("magic_attack") + Equipment.stat("intelligence") * 0.5, mult * GuildMoves.POWER, float(e.defense), 0.08, 1.6, _rng)
		amount = r.amount
		crit = r.crit
	else:
		if not e.met_the_hero:
			all.ally = true
		amount = maxi(1, int(e.max_hp * (GuildMoves.SHARE if not is_strong(e) else GuildMoves.SHARE * 0.3) * mult * _rng.randf_range(0.85, 1.15)))
	e.take_hit(amount, crit, global_position, float(opts.get("push", 12.0)), 0.0 if e is Boss else float(opts.get("stun", 0.0)), all)
	if e.is_alive():
		e.provoke(self, float(opts.get("angers", 1.5 if CLOSE[who] > 60.0 else 3.0)))
