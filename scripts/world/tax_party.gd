class_name TaxParty
extends Node
## The king's tax collectors: a rider with the crown's flag and two guards. Now
## and then they come down the king's road from the east edge of the map, where the
## kingdom lies, through the east gate and to the hall, take the village's tax from
## Elder Osric and walk all the way back: they can be followed. If they meet the
## player inside the village they want gold from them too: pay, or fight all three.

enum Step { AWAY, COMING, COLLECTING, LEAVING, FIGHTING }

const BEYOND := Vector2(150, 0)  # past the edge of the map, where nobody sees them any more
const HALL := Vector2(1824, 1790)
const ELDER_SPOT := [1798, 1760, "down"]
const MEET := 120.0
const CALLS := 280.0  # a guard shouts at the hero from this far
const LAST_CALL := 14 * 60 + 30  # the road takes two hours: later than this they would find the gates shut
const GAP := 40.0  # between one man and the next
const TALK := [
	["tax_captain", "tax"], ["elder", "grain"], ["tax_captain", "half"], ["elder", "here"], ["tax_captain", "king"]]

static var enabled := true  # off while other things are tested

var world: Node
var step := Step.AWAY
var men: Array[Soldier] = []
var _called := false  # a guard has shouted on this visit
var _shout := 0.0  # until a guard shouts in the fight
var settled := false  # the player has paid, or fought, this time
var _ask_again := 0.0  # walking away from the question is no answer
var next_visit := 0  # in minutes since the beginning

var _road: Array[Vector2] = []  # from the edge of the map to the village
var _threaded := false
var _path: Array[Vector2] = []
var _trail: Array[Vector2] = []
var _line := 0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for p: Array in world.map.kings_road:
		_road.push_front(Vector2(p[0], p[1]))
	next_visit = TimeManager.absolute_minutes() + _rng.randi_range(150, 330)
	QuestManager.quest_started.connect(func(_id: StringName) -> void: _hurry())


## The village waits for them (the quest No More Tithe): they come soon.
func _hurry() -> void:
	if not QuestManager.wanted("kill", "tax_collectors").is_empty():
		next_visit = mini(next_visit, TimeManager.absolute_minutes() + 45)


## What the player owes: a little more as they grow.
static func due() -> int:
	return 10 + 5 * int(GameManager.character.get("level", 1))


func collector() -> Soldier:
	return men[0] if not men.is_empty() else null


func _physics_process(delta: float) -> void:
	_ask_again -= delta
	match step:
		Step.AWAY:
			if enabled and TimeManager.absolute_minutes() >= next_visit:
				if TimeManager.period() == TimeManager.Period.MORNING or TimeManager.minute_of_day in range(12 * 60, LAST_CALL):
					arrive()
				else:
					next_visit += 60
		Step.COMING, Step.LEAVING:
			_look_for_player()
			if step != Step.FIGHTING and _march(delta):
				if step == Step.COMING:
					_begin_collecting()
				else:
					_go()
		Step.COLLECTING:
			_look_for_player()
			if step == Step.COLLECTING:
				_collect(delta)
		Step.FIGHTING:
			_fight()


## The road as a man walks it: around the pond and the crags beside it.
func _thread_the_road() -> void:
	var out: Array[Vector2] = [_road[0]]
	for next: Vector2 in _road.slice(1):
		if out.size() == 1 or world._clear_between(out[-1], next):
			out.append(next)
		else:
			out.append_array(world.guide.way(out[-1], next))
	_road = out
	_threaded = true


## They come down the road.
func arrive() -> void:
	if not _threaded:
		_thread_the_road()
	settled = false
	_called = false
	var lvl := maxi(1, int(GameManager.character.get("level", 1)))
	for kind in ["rider", "sword", "guard"]:
		var s := Soldier.enlist(kind, lvl, _road[0] + Vector2(men.size() * GAP, 0), world)
		s.killed.connect(world.on_enemy_killed)
		world.entities.add_child(s)
		men.append(s)
	_trail = [men[2].position, men[1].position, men[0].position]
	_path.assign(_road.slice(1))
	_path.append_array(world.route(_road[-1], HALL))
	step = Step.COMING
	world.hud.toast("The king's tax collectors are on the east road.", Palette.GOLD)


## The rider leads; the guards follow in his track. True at the end of the way.
func _march(delta: float) -> bool:
	var lead := collector()
	var held := false
	for s in men:
		held = held or s.busy()
	if not lead.busy():
		if held or _path.is_empty() or men[2].position.distance_to(lead.position) > GAP * 4.0:
			lead.walking = false
		elif lead.walk_to(_path[0], delta):
			_path.pop_front()
		if _trail[-1].distance_to(lead.position) > 4.0:
			_trail.append(lead.position)
	for i in [1, 2]:
		if men[i].busy():
			continue
		var place := _behind(GAP * i)
		if men[i].position.distance_to(place) > 3.0:
			men[i].walk_to(place, delta, 1.35 if men[i].position.distance_to(place) > 14.0 else 1.0)
	return _path.is_empty() and not held


## The place this far back along the way the rider came.
func _behind(far: float) -> Vector2:
	var at := collector().position
	for i in range(_trail.size() - 1, -1, -1):
		var d := at.distance_to(_trail[i])
		if d >= far:
			if i > 60:
				_trail = _trail.slice(i - 60)
			return at.lerp(_trail[i], far / d) if d > 0.0 else at
		far -= d
		at = _trail[i]
	return at


func _elder() -> Npc:
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "elder":
			return n
	return null


func _begin_collecting() -> void:
	step = Step.COLLECTING
	_line = 0
	_wait = 2.0
	var elder := _elder()
	if elder != null:
		elder._head_for(ELDER_SPOT)


func _collect(delta: float) -> void:
	var elder := _elder()
	for s in men:
		if not s.busy():
			s.face((elder.position if elder != null and elder.visible else HALL + Vector2(0, -40)) - s.position)
	_wait -= delta
	if elder != null:
		elder._wait = maxf(elder._wait, 3.0)
	if _wait > 0.0:
		return
	if _line < TALK.size():
		var who: String = TALK[_line][0]
		var time := 0.0
		if who != "elder":
			time = collector().speak(who, TALK[_line][1])
		elif elder != null and elder.visible and elder.room == "":
			time = elder.speak(TALK[_line][1])
		_line += 1
		_wait = maxf(3.4, time + 0.7)
		return
	_leave()
	if world.in_safe_zone(world.player.position):
		world.hud.toast("The tax collectors go home by the east road.")


## Back to the kingdom: through the gate, and along the road to the edge of the map.
func _leave() -> void:
	step = Step.LEAVING
	var at := collector().position
	_path.clear()
	var from := _road.size() - 1  # where they join the road
	if at.x < _road[-1].x or world.village.has_point(at):
		_path = world.route(at, _road[-1])
	else:
		for i in _road.size():
			if at.distance_to(_road[i]) < at.distance_to(_road[from]):
				from = i
		if from > 0 and at.distance_to(_road[from - 1]) < _road[from].distance_to(_road[from - 1]):
			from -= 1  # already past that corner
	for i in range(from, -1, -1):
		_path.append(_road[i])
	_path.append(_road[0] + BEYOND)
	_trail.clear()
	for i in [2, 1, 0]:
		_trail.append(men[i].position)


func _go() -> void:
	for s in men:
		if is_instance_valid(s):
			s.queue_free()
	men.clear()
	step = Step.AWAY
	next_visit = TimeManager.absolute_minutes() + _rng.randi_range(900, 2600)
	_hurry()


## The gates are shut: if they are still on their way they turn round.
func turn_in() -> void:
	if step == Step.COMING and not world.village.has_point(collector().position):
		_leave()


## The hero has slept until morning: they are long gone.
func slept() -> void:
	if step in [Step.COMING, Step.COLLECTING, Step.LEAVING]:
		_go()


## The watch keeps the east gate open while they have to go through it.
func waits_at(gate: Rect2) -> bool:
	return step != Step.AWAY and gate.get_center().distance_to(_road[-1]) < 300.0 \
			and men.any(func(s: Variant) -> bool: return is_instance_valid(s) and s.is_alive() and (world.village.has_point(s.position) or gate.grow(60.0).has_point(s.position)))


func _look_for_player() -> void:
	var p: Player = world.player
	if not _called and step == Step.COMING and not settled and p != null and world.indoors == "" and world.in_safe_zone(p.position) and p.position.distance_to(men[2].position) < CALLS and p.position.distance_to(collector().position) > MEET + 30.0:
		_called = true
		men[2].speak("guard", "taxes")
	if settled or _ask_again > 0.0 or p == null or not p.is_alive() or world.indoors != "" or world.hud.is_modal():
		return
	var lead := collector()
	if lead.busy() or not world.in_safe_zone(p.position) or not world.in_safe_zone(lead.position) or p.position.distance_to(lead.position) > MEET:
		return
	_ask_again = 1.2
	for s in men:
		s.face(p.position - s.position)
	p.rig.face(lead.position - p.position)
	world.hud.open_tax(str(lead.data.name), due(), answer)


func answer(paid: bool) -> void:
	settled = true
	if paid:
		InventoryManager.spend_gold(due())
		AudioManager.play_sfx(&"coin")
		collector().speak("tax_captain", "thanks", true)
		world.hud.toast("You paid the crown %d gold." % due())
		return
	step = Step.FIGHTING
	_shout = collector().speak("tax_captain", "refuse", true) + 1.0
	for s in men:
		s.turn_on_player()


func _fight() -> void:
	var standing := men.filter(func(s: Variant) -> bool: return is_instance_valid(s) and s.is_alive())
	if _shout > 0.0:
		_shout -= get_process_delta_time()
		if _shout <= 0.0:
			for s: Soldier in standing:
				if s.id != "kingdom_rider":
					s.speak("guard", "fight")
					break
	if standing.is_empty():
		men.clear()
		step = Step.AWAY
		next_visit = TimeManager.absolute_minutes() + _rng.randi_range(1800, 4000)
		EventManager.set_flag(&"beat_tax_collectors")
		QuestManager.record("kill", "tax_collectors")
		world.hud.show_area("The collectors are beaten", "Ashbrook keeps its gold today. The crown will hear of it.")
	elif not world.player.is_alive():
		for s: Soldier in standing:
			s.stand_down()
		men.assign(standing)
		while men.size() < 3:  # a gap in the line keeps its place
			men.append(men[-1])
		_leave()
