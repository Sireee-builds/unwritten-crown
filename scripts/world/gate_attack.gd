class_name GateAttack
extends Node
## From time to time the monsters of one land come for the gate of Valedorn that looks
## toward it. A horn sounds, the gate is marked on the maps, and the hero has two minutes
## to get there. Then three waves come, and the four guards of that gate fight beside the
## hero (gate_guard.gd). Whoever helped gets gold, experience, a better name in the city
## and a chest; every fifth time at the same gate there is a gift in it. If nobody
## comes, the guards win alone. By day only: at night the gates are shut.

enum Step { QUIET, WARNED, FIGHT, OVER }

## "from": the hero's level from which on this land may come. "foes": who, from which level on.
const SIDES := {
	"west": {"land": "The Royal Fields", "from": 30, "gate": Vector2(4380, 4797), "out": Vector2.LEFT, "chest": "fields",
		"foes": [["field_hound", 30], ["bandit", 30], ["bandit_archer", 33], ["bandit_brute", 35]], "leader": ["bandit_brute", "The Raid Leader"]},
	"east": {"land": "Ironridge", "from": 42, "gate": Vector2(6820, 4797), "out": Vector2.RIGHT, "chest": "mountain",
		"foes": [["mountain_wolf", 40], ["rock_beetle", 40], ["orc_fighter", 43], ["orc_shaman", 45], ["mountain_troll", 46]], "leader": ["orc_fighter", "The Orc Warchief"]},
	"south": {"land": "Shadowfen", "from": 52, "gate": Vector2(5600, 5541), "out": Vector2.DOWN, "chest": "swamp",
		"foes": [["swamp_leech", 50], ["cursed_crow", 50], ["skeleton_warrior", 53], ["undead_knight", 56]], "leader": ["undead_knight", "The Drowned Captain"]},
	"north": {"land": "The Scorchlands", "from": 62, "gate": Vector2(6480, 3821), "out": Vector2.UP, "chest": "ash",
		"foes": [["ember_slime", 60], ["fire_wolf", 60], ["ashen_bandit", 63], ["lava_golem", 66]], "leader": ["infernal_knight", "The Ember Marshal"]},
}
const FIRST_IN := 70.0  # seconds of play until the first attack
const BETWEEN := Vector2(15 * 60, 25 * 60)
const WARNING := 120.0
const EARLIEST := 6 * 60 + 30
const LATEST := 13 * 60  # it is over before the gates are shut
const TOO_FAR := 5200.0  # the hero could not be there in time
const COMES := 430.0  # so near to the gate the fight begins
const LEFT := 760.0  # who goes so far away has left it
const LONGEST := 170.0
const READY := 7.0  # the first of them need so long
const WAVES := 3
const FOES_AWAY := 330.0  # how far from the middle of the fight they come out
const BREATH := 3.5  # between two waves
const TOUGH := 22.0  # so many of the hardest blows a guard can take
const EVERY_GIFT := 5
const CALLS := ["Here they come!", "Shields up!", "Hold the gate!", "Stay together!"]
const THANKS := ["That was close. Thank you.", "The gate stands. So do we.", "I'll tell everybody that you were here.", "You came! They bet that you wouldn't."]

static var enabled := true  # off while other things are tested

var world: Node
var step := Step.QUIET
var side := ""
var wave := 0
var guards: Array[GateGuard] = []
var foes: Array[Enemy] = []
var chest: GateChest
var _time := 0.0  # in this step
var _pause := 0.0
var _gone := 0.0  # how long the hero has been away from the fight
var _helped := 0
var _kinds: Array = []
var _sheets: Array = []  # their pictures are read before they come
var _look := 0.0


static func book() -> Dictionary:
	var ch := GameManager.character
	if not ch.has("gates"):
		ch.gates = {"next": FIRST_IN, "held": {}, "all": 0}
	return ch.gates


static func held(which: String) -> int:
	return int(book().held.get(which, 0))


func outward() -> Vector2:
	return SIDES[side].out


## The middle of the fight, in front of the gate.
func ground() -> Vector2:
	return SIDES[side].gate + SIDES[side].out * (150.0 if SIDES[side].out.y == 0.0 else 130.0)


func gate_name() -> String:
	return "the %s gate" % side


## Where the maps show it, while it goes on.
func place() -> Vector2:
	return ground() if step in [Step.WARNED, Step.FIGHT] else Vector2.INF


func _physics_process(delta: float) -> void:
	_time += delta
	match step:
		Step.QUIET:
			if not enabled or Progression.level() < SIDES.west.from:
				return
			var b := book()
			b.next = maxf(0.0, float(b.next) - delta)
			_look -= delta
			if b.next <= 0.0 and _look <= 0.0:
				_look = 1.0
				var which := _next_side()
				if which != "" and _may_begin():
					warn(which)
		Step.WARNED:
			if _time > 0.5 and not _kinds.is_empty() and _sheets.size() < _kinds.size():
				_sheets.append(load(GameData.enemy(_kinds[_sheets.size()]).sheet))
			if _time > READY and _hero_is_here(COMES):
				_begin()
			elif _time >= WARNING:
				_won_alone()
			elif _time >= WARNING - 45.0 and _time - delta < WARNING - 45.0:
				world.hud.show_area("The guards need you", "%s cannot hold much longer." % gate_name().capitalize().replace(" Gate", " gate"), "alarm")
		Step.FIGHT:
			_fight(delta)
		Step.OVER:
			if _time > 6.5:
				_send_home()


## Not in the middle of something else.
func _may_begin() -> bool:
	var now := TimeManager.minute_of_day
	if now < EARLIEST or now > LATEST or world.indoors != "" or not world.player.is_alive() or world.hud.is_modal() or SceneManager.is_dark() or not GameParts.foes_there():
		return false
	if get_tree().get_nodes_in_group("enemies").any(func(e: Enemy) -> bool: return e is Boss and e.engaged):
		return false
	return not world.entities.get_children().any(func(n: Node) -> bool: return n is Escort)


## The first one is always at the west gate; after that any side whose land the hero can stand up to.
func _next_side() -> String:
	var fit := SIDES.keys().filter(func(s: String) -> bool:
		return Progression.level() >= int(SIDES[s].from) and world.player.position.distance_to(SIDES[s].gate) < TOO_FAR)
	if int(book().all) == 0:
		fit = fit.filter(func(s: String) -> bool: return s == "west")
	return "" if fit.is_empty() else fit.pick_random()


func _hero_is_here(reach: float) -> bool:
	return world.indoors == "" and world.player.is_alive() and world.player.position.distance_to(ground()) < reach


func _change(s: Step) -> void:
	step = s
	_time = 0.0


func warn(which: String) -> void:
	side = which
	if chest != null and is_instance_valid(chest):
		chest.queue_free()
	chest = null
	var b := book()
	b.next = randf_range(BETWEEN.x, BETWEEN.y)
	b.all = int(b.all) + 1
	_change(Step.WARNED)
	_helped = 0
	wave = 0
	_gone = 0.0
	_sheets.clear()
	_kinds = SIDES[side].foes.filter(func(f: Array) -> bool: return Progression.level() + 1 >= int(f[1])).map(func(f: Array) -> String: return f[0])
	_kinds.append(SIDES[side].leader[0])
	AudioManager.play_sfx(&"horn")
	world.hud.show_area("The %s gate is under attack!" % side, "The guards need help. It is marked on the map.", "alarm")
	_call_the_guards()


## The four of this gate take up their weapons where they stand.
func _call_the_guards() -> void:
	var out: Vector2 = outward()
	var strong := 0.0
	for id: String in _kinds:  # what their blows are worth at this level (Foe.measure)
		var d := GameData.enemy(id)
		strong = maxf(strong, remap(maxi(Progression.level(), int(d.level[0])), d.level[0], maxi(int(d.level[1]), int(d.level[0]) + 1), d.attack[0], d.attack[1]))
	var n := 0
	for c: Citizen in world.folk:
		if c.def.get("where", "") != side + " gate" or not c.def.has("guard") or c._away:
			continue
		c.step_aside(true)
		var post := ground() + out * 24.0 + out.orthogonal() * (n - 1.5) * (62.0 if out.x == 0.0 else 52.0)
		if not world.is_walkable(post):
			post = _free(Rect2(ground() - Vector2(70, 50), Vector2(140, 100)))
		var g := GateGuard.stand_in(c, post, int(strong * TOUGH), self)
		guards.append(g)
		world.entities.add_child(g)
		n += 1


func _level_for(id: String) -> int:
	return maxi(int(GameData.enemy(id).level[0]), Progression.level() - randi_range(0, 2))


func _begin() -> void:
	_change(Step.FIGHT)
	_pause = 1.0
	if not guards.is_empty():
		guards.pick_random().say("You came! Stand with us!")


func _fight(delta: float) -> void:
	foes = foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive())
	if not _hero_is_here(LEFT):
		_gone += delta
		if _gone > 9.0 or not world.player.is_alive():
			_won_alone()
			return
	else:
		_gone = 0.0
	if _time > LONGEST:  # the rest of them have had enough
		if _helped > 0:
			_won()
		else:
			_won_alone()
		return
	if foes.is_empty():
		_pause -= delta
		if _pause <= 0.0:
			if wave >= WAVES:
				_won()
			else:
				_next_wave()
		return
	_look -= delta
	if _look <= 0.0:  # they came for the gate, and do not lose heart
		_look = 0.6
		for e in foes:
			if e.state in [Enemy.State.IDLE, Enemy.State.PATROL, Enemy.State.RETURN] and (guards.any(func(g: GateGuard) -> bool: return g.fights()) or not world.village.has_point(world.player.position)):
				e.go_for_the_hero()


func _next_wave() -> void:
	wave += 1
	_pause = BREATH
	var many := 3 + wave
	var led := wave == WAVES and held(side) > 0 and randf() < 0.6
	var kinds := _kinds.slice(0, _kinds.size() - 1)
	if wave == 1:  # the quick ones first
		kinds = kinds.slice(0, 2)
	for i in many:
		_send(kinds[randi() % kinds.size()])
	if led:
		var leader: Array = SIDES[side].leader
		var e := _send(leader[0], {"name": leader[1], "tag": "gate_leader", "hp": 3.2, "attack": 1.25, "scale": 1.25})
		e.killed.connect(func(_e: Enemy) -> void:
			if world.hud != null:
				world.hud.show_area("%s has fallen!" % leader[1], "", "valedorn"))
	world.hud.show_area(["The first wave is coming!", "The second wave is coming!", "The last wave is coming!"][wave - 1], "%s leads it." % SIDES[side].leader[1] if led else "", "alarm")
	var up := guards.filter(func(g: GateGuard) -> bool: return g.fights())
	if not up.is_empty():
		up.pick_random().say(CALLS.pick_random())


func _send(id: String, special := {}) -> Enemy:
	var e: Enemy = world.spawn_enemy(id, _level_for(id), _free(_where_from()), Rect2(ground() - Vector2(200, 130), Vector2(400, 260)), special)
	e.respawns = false
	e.home = ground()
	e.killed.connect(func(who: Enemy) -> void:
		if who.by_player:
			_helped += 1)
	foes.append(e)
	e.go_for_the_hero()
	return e


func _where_from() -> Rect2:
	var out: Vector2 = outward()
	var from := ground() + out * (FOES_AWAY if out.y == 0.0 else FOES_AWAY * 0.72)
	var span := Vector2(60, 150) if out.y == 0.0 else Vector2(230, 50)
	return Rect2(from - span, span * 2.0)


## Somewhere in there with room for the broadest of them: in a gap between two trees
## a golem could not move at all, and its wave would never end.
func _free(r: Rect2) -> Vector2:
	for i in 60:
		var at := r.position + Vector2(randf() * r.size.x, randf() * r.size.y)
		if world.has_room(at) and not world.village.has_point(at):
			return at
	return ground()


## The nearest one nobody deals with yet.
func foe_for(g: GateGuard) -> Enemy:
	var best: Enemy = null
	var least := INF
	for e in foes:
		if not is_instance_valid(e) or not e.is_alive() or e.global_position.distance_to(g.post) > g._reach + GateGuard.ROAMS:
			continue
		var far := e.global_position.distance_to(g.global_position) * 0.5 + e.global_position.distance_to(g.post)
		for other in guards:
			if other != g and other.foe == e:
				far += 120.0
		if far < least:
			least = far
			best = e
	return best


func standing() -> int:
	return guards.filter(func(g: GateGuard) -> bool: return g.fights()).size()


func _won() -> void:
	var up := standing()
	var level := Progression.level()
	var b := book()
	b.held[side] = held(side) + 1
	AchievementManager.note("gate")
	if up == guards.size():
		AchievementManager.note("gate_all")
	var gold := Progression.gold_with_bonus(level * (20 + 5 * up))
	var exp := int(round(Progression.exp_to_next(level) * (0.08 + 0.02 * up) * (1.0 + Progression.modifier("exp_gain"))))
	InventoryManager.add_gold(gold)
	Progression.grant_exp(exp)
	AudioManager.play_sfx(&"quest_complete")
	world.hud.show_area("The %s gate is safe" % side, "%s  ·  +%d EXP  ·  +%d gold" % ["All four guards are standing" if up == 4 else "%d of 4 guards are standing" % up if up != 1 else "1 of 4 guards is standing", exp, gold], "valedorn")
	var gift := held(side) % EVERY_GIFT == 0
	chest = GateChest.create(SIDES[side].chest, _free(Rect2(ground() - Vector2(60, 34), Vector2(120, 68))), _thanks_in(gift))
	world.entities.add_child(chest)
	_end()
	if not guards.is_empty():
		guards.pick_random().say("Five times now. This is from all of us." if gift else THANKS.pick_random(), 6.0)
	Renown.add(8 + up + (10 if gift else 0), world.hud)
	GuildRank.look(world.hud)


## What the chest holds: a potion, something from that land, and seldom a piece to wear.
func _thanks_in(gift: bool) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	var out := {}
	for id: String in ([potion("health")] if randf() < 0.6 else [potion("mana")]):
		out[id] = 2
	var drops: Array = GameData.enemy(_kinds.pick_random()).loot
	if not drops.is_empty():
		out[drops[0].item] = randi_range(2, 4)
	if gift or randf() < 0.12:
		var piece := Loot.piece(mini(Progression.level() + 2, 80), dice)
		if piece != "":
			out[piece] = 1
	if gift:
		out[potion("health")] = 5
		out[potion("mana")] = 5
		out["phoenix_feather"] = 1
	return out


## The strongest potion of this kind that the hero may drink.
static func potion(kind: String) -> String:
	var level := Progression.level()
	return ("royal" if level >= 68 else "grand" if level >= 50 else "supreme") + "_%s_potion" % kind


## Nobody helped, or not to the end. Nothing is lost.
func _won_alone() -> void:
	world.hud.show_area("The attack is over", "The guards of %s have beaten the monsters back by themselves." % gate_name(), "valedorn")
	_end()


func _end() -> void:
	for e in foes:
		if is_instance_valid(e) and e.is_alive():
			e.fade()
	foes.clear()
	for g in guards:
		g.get_up()
	_change(Step.OVER)


## They are citizens again, on the spot where they stand.
func _send_home() -> void:
	for g in guards:
		var c := g.who
		c.step_aside(false)
		if not VillageGates.closing(TimeManager.minute_of_day):
			c.position = g.position
			c._head_for(c._goal)
		c.visible = c.is_near and c.room == ""
		g.queue_free()
	guards.clear()
	_sheets.clear()
	_change(Step.QUIET)
