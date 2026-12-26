class_name GuildLife
extends Node
## The eight adventurers of the guild. Most of the time they stand about in its hall. By
## day a few of them stroll through the city, and others take a quest from the board, walk
## out to its land alone, in twos or in threes, hunt there, and come home when they are done
## or badly hurt. Out of the hero's sight only their places and their health are kept;
## near the hero each has a body (Adventurer) that walks and fights.
## The hero can hire up to two of them (GuildHiring): they follow everywhere, on both maps,
## until they fall. What lasts is kept in GameManager.character.guild:
##   with   {who: how healthy, 0 to 1}
##   rest   {who: the minute from which they are well again}

const PATH := "res://data/npcs/guild.json"
const HIRE := "res://data/npcs/guild_hire.json"
const WAYS := "res://data/maps/guild_ways.json"  # from the guild's door to every hunting ground
const MOST := 2
const STEPS := [50, 70]  # the levels at which the price goes up
const DISCOUNT := 0.05  # for each rank above iron
const RECOVERS := 24 * 60
const PARTIES := 2  # out hunting at the same time
const HUNTS := {"Bronze": [30, 50], "Silver": [38, 66], "Gold": [50, 80]}
const TAKES := {"Bronze": ["F", "E", "D", "C"], "Silver": ["E", "D", "C", "B"], "Gold": ["C", "B", "A", "S"]}
const LEAVES_BY := 13 * 60
const BACK_BY := 16 * 60 + 40
const UNSEEN_PACE := 1.6
const CRUMB := 14.0
## Places in the hall: the way there from the middle of the carpet, and where one looks.
const HUB := Vector2(224, 238)
const SPOTS := [
	[[Vector2(188, 200), Vector2(172, 170), Vector2(142, 166)], Vector2.UP],  # the board
	[[Vector2(150, 238), Vector2(124, 236)], Vector2.UP],  # Elspeth's table
	[[Vector2(258, 262), Vector2(334, 262), Vector2(372, 238)], Vector2.UP],  # Ravenna's table
	[[Vector2(150, 262), Vector2(130, 266)], Vector2.LEFT],  # the map
	[[Vector2(258, 264), Vector2(352, 268)], Vector2.RIGHT],  # the weapons
	[[Vector2(188, 200)], Vector2.RIGHT],
	[[Vector2(264, 190)], Vector2.LEFT],
	[[Vector2(172, 168)], Vector2.DOWN],
	[[Vector2(150, 240), Vector2(60, 240)], Vector2.RIGHT],
	[[Vector2(172, 256)], Vector2.RIGHT],
]

var world: Node
var now := 0.0
var bodies := {}  # who -> Adventurer
var parties: Array[Dictionary] = []  # those who are out, see _set_out
var _lives_here := false
var _shares := {}  # how healthy those are whom nobody has hired
var _spots := {}  # who -> which of SPOTS
var _spot_in := {}  # who -> seconds until they go somewhere else in the hall
var _look_in := 0.0
var _next_out := 8.0
var _next_stroll := 15.0
var _chat_in := 12.0
var _quiet_until := 0.0
var _claims := {}
var _last_word := {}
var _crumbs: Array[Vector2] = []  # where the hero has walked
var _trials: Array = []  # monsters the hero has to beat alone
var _trials_in := 0.0
var _helped := false
var _rng := RandomNumberGenerator.new()

static var clock := 0.0
static var _shelters: Array = []  # [where, how far, how much of a blow it takes, until]
static var _cheers := {}  # who, or "hero" -> [how much stronger, until]


# --- what everybody may ask ---------------------------------------------------------
static func people() -> Dictionary:
	return GameData.load_json(PATH).people


static func name_of(id: String) -> String:
	return str(people().get(id, {}).get("name", id.capitalize()))


## What they cost and can do.
static func trade(id: String) -> Dictionary:
	return GameData.load_json(HIRE).people[id]


static func book() -> Dictionary:
	var ch := GameManager.character
	if not ch.has("guild"):
		ch.guild = {"with": {}, "rest": {}}
	return ch.guild


static func hired() -> Array:
	return GameManager.character.get("guild", {}).get("with", {}).keys()


static func price(id: String) -> int:
	var step := STEPS.filter(func(l: int) -> bool: return Progression.level() >= l).size()
	return int(round(float(trade(id).price[step]) * (1.0 - DISCOUNT * maxi(0, GuildRank.rank() - 1)) / 10.0) * 10.0)


## The minutes until they are well again, 0 when they are.
static func recovers_in(id: String) -> int:
	return maxi(0, int(book().rest.get(id, 0)) - TimeManager.absolute_minutes())


## How much of a blow is kept from whoever stands there: 0 to 1.
static func shelter(at: Vector2) -> float:
	var most := 0.0
	for s: Array in _shelters:
		if clock < s[3] and at.distance_to(s[0]) < s[1]:
			most = maxf(most, s[2])
	return most


static func raise_shelter(at: Vector2, reach: float, share: float, seconds: float) -> void:
	_shelters = _shelters.filter(func(s: Array) -> bool: return clock < s[3])
	_shelters.append([at, reach, share, clock + seconds])


static func cheer(id: String) -> float:
	var c: Array = _cheers.get(id, [0.0, 0.0])
	return c[0] if clock < c[1] else 0.0


static func give_cheer(id: String, more: float, seconds: float) -> void:
	_cheers[id] = [maxf(more, cheer(id)), clock + seconds]


# --- hiring -----------------------------------------------------------------------
## "" if they can be hired now, else why not.
func refusal(id: String) -> String:
	if id in hired():
		return "Walks with you."
	if hired().size() >= MOST:
		return "Two already walk with you. That is the most."
	var left := recovers_in(id)
	if left > 0:
		return "Hurt. Needs %d more %s of rest." % [maxi(1, roundi(left / 60.0)), "hour" if roundi(left / 60.0) <= 1 else "hours"]
	var p := _party(id)
	if not p.is_empty() and p.plan != "stroll":
		return "Out on a quest. Ask again later today."
	if InventoryManager.gold < price(id):
		return "You need %d more gold." % (price(id) - InventoryManager.gold)
	return ""


func hire(id: String) -> bool:
	if refusal(id) != "" or not InventoryManager.spend_gold(price(id)):
		return false
	for p in parties:
		p.who.erase(id)
	parties = parties.filter(func(p: Dictionary) -> bool: return not p.who.is_empty())
	book().with[id] = 1.0
	book().rest.erase(id)
	_shares.erase(id)
	AchievementManager.note("hired")
	var at: Vector2 = bodies[id].position if bodies.has(id) else Vector2.INF
	_drop(id)
	if at == Vector2.INF or at.distance_to(world.player.position) > Adventurer.LOST:
		at = world.player.position + Vector2(-26, -4)
	_bring(id, at, Adventurer.Task.WITH)
	return true


## Back to the hall, without gold.
func dismiss(id: String) -> void:
	book().with.erase(id)
	_shares[id] = 1.0
	_drop(id, true)


## Beaten, and nobody helped them up in time.
func lose(id: String) -> void:
	book().with.erase(id)
	book().rest[id] = TimeManager.absolute_minutes() + RECOVERS
	_shares[id] = 1.0
	_drop(id, true)
	world.hud.toast("%s has gone back to the guild to recover." % name_of(id), Color("e0a08a"))


func share_of(id: String) -> float:
	return clampf(float(book().with.get(id, _shares.get(id, 1.0))), 0.0, 1.0)


func note_health(id: String, share: float) -> void:
	if book().with.has(id):
		book().with[id] = maxf(0.05, snappedf(share, 0.001))
	else:
		_shares[id] = share


## Beside the hero as healthy as the hero is, on their own as the land they hunt in asks for.
func health_of(id: String, with_hero: bool) -> int:
	var part := float(trade(id).hp) / 100.0
	if with_hero:
		return maxi(1, int(world.player.max_hp() * part))
	return maxi(1, int(_blow_at(int(_party(id).get("level", 40))) * 17.0 * part))


## What the blows of the monsters of this level are worth.
static func _blow_at(level: int) -> float:
	var out := 60.0
	var least := 99
	for d: Dictionary in GameData.load_json(GameData.FOES_PATH).enemies:
		if d.kind in ["elite", "boss"] or not d.level is Array:
			continue
		var off := absi(int(d.level[0]) - level)
		if off < least:
			least = off
			out = float(d.attack[0])
	return out


# --- for the bodies ---------------------------------------------------------------
func party_of(id: String) -> Array:
	var who: Array = hired() if id in hired() else _party(id).get("who", [])
	return who.filter(func(w: String) -> bool: return bodies.has(w)).map(func(w: String) -> Adventurer: return bodies[w])


func _party(id: String) -> Dictionary:
	for p in parties:
		if id in p.who:
			return p
	return {}


## Whether nobody else of the same party is just about to do that.
func is_free(kind: String, a: Adventurer) -> bool:
	var c: Array = _claims.get(kind + ("with" if a.hired else str(_party(a.who).get("who", []))), ["", 0.0])
	return now >= c[1] or c[0] == a.who


func claim(kind: String, a: Adventurer, seconds: float) -> void:
	_claims[kind + ("with" if a.hired else str(_party(a.who).get("who", [])))] = [a.who, now + seconds]


## In a trial the others only watch.
func stands_back(e: Enemy) -> bool:
	return e.id in _trials


func may_speak() -> bool:
	return now >= _quiet_until and AudioManager.is_quiet() and not world.hud.is_modal()


func spoke(seconds: float) -> void:
	_quiet_until = now + seconds + 1.2


func next_word(id: String) -> int:
	var i: int = _rng.randi() % people()[id].walk.size()
	if i == int(_last_word.get(id, -1)):
		i = (i + 1) % people()[id].walk.size()
	_last_word[id] = i
	return i


## Nobody stands in somebody else.
func apart(a: Adventurer) -> Vector2:
	var push := Vector2.ZERO
	for b: Adventurer in bodies.values():
		if b != a and b.visible:
			push += _off(a, b.position, 22.0)
	if a.hired:
		push += _off(a, world.player.position, 18.0)
	return push


static func _off(a: Adventurer, other: Vector2, room: float) -> Vector2:
	var off := a.position - other
	if off.length() >= room:
		return Vector2.ZERO
	return (off.normalized() if off.length() > 0.5 else Vector2.from_angle(hash(a.who) % 7)) * (room - off.length()) * 5.0


## A way around what is between them and there. Behind the hero they walk where the hero walked.
func way_for(a: Adventurer, to: Vector2) -> PackedVector2Array:
	if a.hired and a.foe == null:
		for i in range(_crumbs.size() - 1, -1, -1):
			if a.position.distance_to(_crumbs[i]) < 160.0 and a.open_to(_crumbs[i]):
				return PackedVector2Array(_crumbs.slice(i))
	if world.indoors != "":
		return PackedVector2Array()
	if world.village.has_point(a.position) and world.village.has_point(to):
		return PackedVector2Array(world.route(a.position, to))
	return world.trail(a.position, to, false) if world.may_plan() else PackedVector2Array()


# --- time goes by -----------------------------------------------------------------
func _ready() -> void:
	_rng.randomize()
	_lives_here = world.map_id() == "kingdom"
	_shelters.clear()
	_cheers.clear()
	for id: String in people():
		_spot_in[id] = _rng.randf_range(3.0, 16.0)
	if _lives_here and _may_set_out(true):
		_set_out(true)
		_stroll()


func _physics_process(delta: float) -> void:
	now += delta
	clock = now
	if world.player == null:
		return
	if _crumbs.is_empty() or _crumbs[-1].distance_to(world.player.position) > CRUMB:
		if not _crumbs.is_empty() and _crumbs[-1].distance_to(world.player.position) > 120.0:
			_crumbs.clear()  # through a door or a portal
		_crumbs.append(world.player.position)
		if _crumbs.size() > 40:
			_crumbs.pop_front()
	_trials_in -= delta
	if _trials_in <= 0.0:
		_trials_in = 1.0
		_trials = []
		for id: String in QuestManager.contracts:
			if QuestManager.contracts[id].has("trial") and QuestManager.state(StringName(id)) == QuestManager.State.ACTIVE:
				_trials += QuestManager.contracts[id].objectives.map(func(o: Dictionary) -> String: return o.target)
	if _lives_here:
		_plan(delta)
		for p in parties.duplicate():
			_go_on(p, delta)
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.2
		look()
	_chat_in -= delta
	if _chat_in <= 0.0:
		_chat_in = _rng.randf_range(16.0, 34.0)
		var near := bodies.values().filter(func(a: Adventurer) -> bool: return a.can_interact() and a.position.distance_to(world.player.position) < 130.0)
		if not near.is_empty() and may_speak():
			near[_rng.randi() % near.size()].chat()


## Whoever could be seen has a body, and nobody else.
func look() -> void:
	if not (_lives_here or not hired().is_empty()) or not GuildArt.is_there():
		return
	var due := {}
	if world.contest == null and not (_lives_here and not world._locked_in().is_empty()):
		for id: String in hired():
			due[id] = Adventurer.Task.WITH
	if _lives_here and world.indoors == "guild":
		for id in at_home():
			due[id] = Adventurer.Task.HALL
	elif _lives_here and world.indoors == "":
		for p in parties:
			if world.is_about(p.pos) or p.who.any(func(id: String) -> bool: return bodies.has(id) and (bodies[id].is_busy() or world.is_about(bodies[id].position))):
				for id: String in p.who:
					due[id] = Adventurer.Task.HUNT if p.plan in ["hunt", "gate"] else Adventurer.Task.LINE
	for id: String in bodies.keys():
		var a: Adventurer = bodies[id]
		if not due.has(id) or (due[id] == Adventurer.Task.HALL) != (a.task == Adventurer.Task.HALL) or a.hired != (id in hired()):
			if a.task == Adventurer.Task.HALL and world.indoors == "guild" and not due.has(id):
				_walk_out(a)
				continue
			_drop(id)
	for id: String in due:
		if bodies.has(id):
			bodies[id].task = due[id]
			continue
		match due[id]:
			Adventurer.Task.WITH:
				var a := _bring(id, world.player.position, due[id])
				a.place = maxi(0, hired().find(id))  # first which side is theirs, or both appear on the same one
				a.come_along()
			Adventurer.Task.HALL:
				_take_place(id)
			_:
				var p := _party(id)
				var i: int = p.who.find(id)
				var a := _bring(id, _in_line(p, i), due[id])
				a.anchor = a.position if p.plan != "hunt" else p.pos
	var i := 0
	for id: String in hired():
		if bodies.has(id):
			bodies[id].place = i
			i += 1


func _bring(id: String, at: Vector2, how: Adventurer.Task) -> Adventurer:
	var a := Adventurer.create(id, self, at, how)
	bodies[id] = a
	world.entities.add_child(a)
	return a


func _drop(id: String, slowly := false) -> void:
	if not bodies.has(id):
		return
	var a: Adventurer = bodies[id]
	bodies.erase(id)
	if not slowly:
		a.queue_free()
		return
	a.remove_from_group("allies")
	a.set_physics_process(false)
	a._bubble.visible = false
	var t := a.create_tween()
	t.tween_property(a, "modulate:a", 0.0, 0.8)
	t.tween_callback(a.queue_free)


# --- in the hall --------------------------------------------------------------------
## Who is at the guild now.
func at_home() -> Array:
	return people().keys().filter(func(id: String) -> bool: return not id in hired() and _party(id).is_empty() and recovers_in(id) == 0)


func _corner() -> Vector2:
	return world.rooms.room("guild").position


func _free_spot(id: String) -> int:
	var free := range(SPOTS.size()).filter(func(i: int) -> bool: return not i in _spots.values())
	return free[_rng.randi() % free.size()] if not free.is_empty() else int(_spots.get(id, 0))


func _take_place(id: String, walks_in := false) -> void:
	_spots.erase(id)
	var i := _free_spot(id)
	_spots[id] = i
	var way: Array = SPOTS[i][0].map(func(p: Vector2) -> Vector2: return p + _corner())
	var a := _bring(id, world.rooms.entrance("guild") + Vector2(0, 6) if walks_in else way[-1], Adventurer.Task.HALL)
	a.facing = SPOTS[i][1]
	a.fig.look(a.facing)
	if walks_in:
		a.path.assign([HUB + _corner()] + way)


func _wander_in_the_hall(delta: float) -> void:
	for id: String in bodies:
		var a: Adventurer = bodies[id]
		if a.task != Adventurer.Task.HALL or not a.path.is_empty() or not _spots.has(id):
			continue
		_spot_in[id] -= delta
		if _spot_in[id] > 0.0 or a._bubble_for > 0.0:
			continue
		_spot_in[id] = _rng.randf_range(9.0, 24.0)
		var from: Array = SPOTS[_spots[id]][0].duplicate()
		var to := _free_spot(id)
		_spots[id] = to
		from.pop_back()
		from.reverse()
		a.path.assign((from + [HUB] + SPOTS[to][0]).map(func(p: Vector2) -> Vector2: return p + _corner()))
		a.facing = SPOTS[to][1]


## Off to a hunt: through the door, before the hero's eyes.
func _walk_out(a: Adventurer) -> void:
	if _spots.has(a.who):
		var from: Array = SPOTS[_spots[a.who]][0].duplicate()
		_spots.erase(a.who)
		from.pop_back()
		from.reverse()
		a.path.assign((from + [HUB]).map(func(p: Vector2) -> Vector2: return p + _corner()) + [world.rooms.entrance("guild") + Vector2(0, 12)])
	elif a.path.is_empty():
		_drop(a.who)


# --- out of the house ---------------------------------------------------------------
func door() -> Vector2:
	return world.door_at("guild") + Vector2(0, 10)


## A party: who, plan ("stroll", "go", "hunt", "gate", "home"), the way and how far along it
## they are, where they are, how long they still stay, and for a hunt its level and quest.
func _party_of(who: Array, plan: String, way: Array) -> Dictionary:
	var p := {"who": who, "plan": plan, "way": way, "at": 0, "pos": way[0], "trail": [way[0]], "left": 0.0, "level": 40, "quest": ""}
	parties.append(p)
	for id: String in who:
		if world.indoors != "guild":
			_spots.erase(id)
	return p


func _plan(delta: float) -> void:
	_wander_in_the_hall(delta)
	for id in at_home():
		if share_of(id) < 1.0:
			_shares[id] = minf(1.0, share_of(id) + delta * 0.02)
	_next_out -= delta
	if _next_out <= 0.0:
		_next_out = _rng.randf_range(35.0, 80.0)
		if _may_set_out():
			_set_out()
	_next_stroll -= delta
	if _next_stroll <= 0.0:
		_next_stroll = _rng.randf_range(30.0, 70.0)
		if parties.filter(func(p: Dictionary) -> bool: return p.plan == "stroll").is_empty() and TimeManager.minute_of_day > 7 * 60 and TimeManager.minute_of_day < 21 * 60:
			_stroll()
	_help_at_the_gate()


func _may_set_out(on_the_way := false) -> bool:
	var m := TimeManager.minute_of_day
	return m > 6 * 60 + 10 and m < (15 * 60 if on_the_way else LEAVES_BY) and parties.filter(func(p: Dictionary) -> bool: return p.plan in ["go", "hunt", "home"]).size() < PARTIES


func _some(most: int) -> Array:
	var home := at_home().filter(func(id: String) -> bool: return share_of(id) > 0.9)
	if home.size() < 4:  # somebody always stays, so that there is somebody to hire
		return []
	var out := []
	for i in mini(most, home.size() - 3):
		out.append(home.pop_at(_rng.randi() % home.size()))
	return out


## Takes a sheet from the board, if enough of them are left, and goes where it leads.
func _set_out(on_the_way := false) -> void:
	var who := _some([1, 2, 2, 3][_rng.randi() % 4])
	if who.is_empty():
		return
	var ranks := who.map(func(id: String) -> String: return trade(id).rank)
	var grade := "Bronze" if "Bronze" in ranks else "Silver" if "Silver" in ranks else "Gold"
	var quest := ""
	var aim := _rng.randi_range(HUNTS[grade][0], HUNTS[grade][1])
	var wanted := ""
	if Contracts.are_open():
		var sheets := []
		for r: String in TAKES[grade]:
			sheets += Contracts.left_for_others(r)
		if not sheets.is_empty():
			quest = sheets[_rng.randi() % sheets.size()]
			var def := QuestManager.definition(StringName(quest))
			aim = int(def.level)
			for o: Dictionary in def.objectives:
				if o.type == "kill":
					wanted = o.target
	var ways: Dictionary = GameData.load_json(WAYS).ways
	var best := []
	var least := INF
	for key: String in ways:
		var z: Dictionary = world.map.enemy_zones[int(key)]
		if z.get("night", false):
			continue
		var off := absf((float(z.level[0]) + float(z.level[1])) / 2.0 - aim) - (100.0 if z.enemy == wanted else 0.0) + _rng.randf() * 3.0
		if off < least and not parties.any(func(p: Dictionary) -> bool: return p.get("zone", "") == key):
			least = off
			best = [key, z]
	if best.is_empty():
		return
	if quest != "":
		Contracts.take(quest, who[0])
	var way: Array = ways[best[0]].map(func(at: Array) -> Vector2: return Vector2(at[0], at[1]))
	var p := _party_of(who, "go", way)
	p.quest = quest
	p.zone = best[0]
	p.level = int(best[1].level[0])
	p.left = _rng.randf_range(70.0, 140.0)
	if on_the_way:
		p.at = _rng.randi_range(0, way.size() - 1)
		p.pos = way[p.at]
		p.trail = [p.pos]


## Through the city: to a shop, the tavern or the market, a while there, and back.
func _stroll() -> void:
	var who := _some(_rng.randi_range(1, 2))
	if who.is_empty():
		return
	var to: Vector2 = world.door_at(["tavern", "forge", "potions", "jewels", "books"][_rng.randi() % 5]) + Vector2(_rng.randf_range(-34, 34), 26)
	if _rng.randf() < 0.45:
		to = world.random_point_in(Rect2(5330, 4830, 540, 420))
	if not world.is_walkable(to):
		return
	_party_of(who, "stroll", [door()] + world.route(door(), to)).left = _rng.randf_range(14.0, 30.0)


## When a gate is attacked and the hero is there, two of them come running.
func _help_at_the_gate() -> void:
	var at: GateAttack = world.attack
	if at == null or at.step != GateAttack.Step.FIGHT:
		_helped = false
		return
	if _helped or not world.is_about(at.ground()):
		return
	_helped = true
	var who := _some(2)
	if who.is_empty():
		return
	var from: Vector2 = at.ground() - at.outward() * 150.0
	var p := _party_of(who, "gate", [from if world.is_walkable(from) else at.ground()])
	p.pos = at.ground()
	p.level = Progression.level()


func _go_on(p: Dictionary, delta: float) -> void:
	var seen: Array = p.who.filter(func(id: String) -> bool: return bodies.has(id) and bodies[id].task != Adventurer.Task.HALL).map(func(id: String) -> Adventurer: return bodies[id])
	for i in p.who.size():
		if bodies.has(p.who[i]) and bodies[p.who[i]].task == Adventurer.Task.LINE:
			bodies[p.who[i]].anchor = _in_line(p, i)
	if seen.any(func(a: Adventurer) -> bool: return a.is_busy() or not a.is_alive()):
		if p.plan == "hunt" and seen.any(func(a: Adventurer) -> bool: return not a.is_alive()):
			p.left = 0.0
		return
	match p.plan:
		"go", "home", "stroll":
			if p.at >= p.way.size():
				_arrived(p, delta, seen)
				return
			if not seen.is_empty() and seen[0].position.distance_to(p.pos) > 46.0:
				return  # waits for the others
			var to: Vector2 = p.way[p.at]
			p.pos = p.pos.move_toward(to, Adventurer.PACE * delta * (1.0 if not seen.is_empty() else UNSEEN_PACE))
			if p.trail[0].distance_to(p.pos) > 7.0:
				p.trail.push_front(p.pos)
				if p.trail.size() > 16:
					p.trail.pop_back()
			if p.pos.distance_to(to) < 2.0:
				p.at += 1
		"hunt":
			p.left -= delta
			_seek(p, seen, delta)
			if seen.is_empty():
				for id: String in p.who:
					_shares[id] = maxf(0.05, share_of(id) - delta * _rng.randf_range(0.0, 0.011))
			if p.left <= 0.0 or p.who.any(func(id: String) -> bool: return share_of(id) < 0.35) or TimeManager.minute_of_day > BACK_BY:
				_turn_back(p)
		"gate":
			if world.attack.step != GateAttack.Step.FIGHT:
				p.way = [p.pos] + world.route(p.pos, door())
				p.at = 0
				p.plan = "home"
	if seen.is_empty() and p.plan != "stroll" and TimeManager.minute_of_day > 18 * 60:
		_come_home(p)  # the night bell: they know somebody at the gate


## Nothing left where they stand: on towards the next monster of their hunting ground.
func _seek(p: Dictionary, seen: Array, delta: float) -> void:
	var next: Enemy = null
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if not seen.is_empty() and e.is_alive() and not e.gone and not Adventurer.is_strong(e) and e.position.distance_to(p.way[-1]) < 480.0 \
				and (next == null or e.position.distance_to(p.pos) < next.position.distance_to(p.pos)):
			next = e
	if next == null or next.position.distance_to(p.pos) < Adventurer.SIGHT * 0.6 or seen[0].position.distance_to(p.pos) > 110.0:
		return
	p.pos = p.pos.move_toward(next.position, Adventurer.PACE * 0.8 * delta)
	for a: Adventurer in seen:
		a.anchor = p.pos


func _turn_back(p: Dictionary) -> void:
	p.way.reverse()
	p.at = 0
	p.plan = "home"


func _arrived(p: Dictionary, delta: float, seen: Array) -> void:
	match p.plan:
		"go":
			p.plan = "hunt"
		"home":
			_come_home(p)
		"stroll":
			p.left -= delta
			for a: Adventurer in seen:
				if a.velocity == Vector2.ZERO and seen.size() > 1:
					a.fig.look(seen[1 - seen.find(a)].position - a.position)
			if p.left <= 0.0:
				_turn_back(p)


func _come_home(p: Dictionary) -> void:
	parties.erase(p)
	for id: String in p.who:
		if world.indoors == "guild":
			_take_place(id, true)
		else:
			_drop(id)


## Where the one in this place of the line walks: a few steps behind the first.
static func _in_line(p: Dictionary, i: int) -> Vector2:
	if i == 0:
		return p.pos
	var at: int = mini(i * 3, p.trail.size() - 1)
	var way: Vector2 = (p.pos - p.trail[at]).normalized()
	if way == Vector2.ZERO:
		return p.pos + Vector2(24 * (1 if i == 1 else -1), 5)
	return p.trail[at] + way.orthogonal() * (8.0 if i == 1 else -8.0)
