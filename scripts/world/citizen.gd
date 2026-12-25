class_name Citizen
extends Npc
## Somebody who lives in the kingdom of Valedorn. They live like the people of Ashbrook:
## a round of places by day, a house or a shop to go into, a word with a neighbour, the
## tavern in the evening, home at night. Where all that is stands in
## data/npcs/kingdom_days.json (tools/kingdom_days.py).
##   gate guards   walk about on the ground of their own gate, and come inside the city
##                 before it is shut
##   patrols       go their rounds in order, by day and by night
##   the king      walks to the market and back once a day, with two guards beside him
## There are more than a hundred, so only those near the hero (kingdom.gd, `awake`) really
## walk. The others change their place from time to time, unseen.

const DAYS := "res://data/npcs/kingdom_days.json"
const WORDS := "res://data/npcs/kingdom.json"
const FACES := "res://assets/kingdom_folk/faces/%s.png"
const BOWS := ["Your Majesty.", "Long live the king!", "Sire.", "Good health, Your Majesty."]
const THANKS := ["Good day to you.", "Stand easy.", "How is the family?", "Carry on, carry on."]
const BESIDE := 36.0  # how far from the king his guards walk

var leader: Citizen  # whom they walk beside when that one is about
var _side := 1.0
var is_near := false  # set by the kingdom, once a step
var _awake := false
var _nap := 0.0
var _at := -1  # which place of their round, for those who go in order
var _plan_in := 0.0
var _greet_in := 3.0
var _mark := ""
var _mark_until := 0


static func living(id: String, w: Node) -> Citizen:
	var n := Citizen.new()
	n.npc_id = id
	n.world = w
	n.def = GameData.npc(id).duplicate()
	n.def.merge(GameData.load_json(DAYS).people[id])
	n.def.merge({"house": "house"})
	n.def.erase("service")  # until their shops can be entered
	n.home = Vector2(n.def.door[0], n.def.door[1])
	n.position = n.home
	return n


func _dress() -> void:
	rig.paint_folk(def.look, npc_id)
	rig.scale = Vector2.ONE * float(def.get("size", 1.0))


func _settle() -> void:
	door = Vector2(def.door[0], def.door[1])
	if def.has("follow"):
		leader = world.citizen(def.follow[0])
		_side = def.follow[1]
	_nap = _rng.randf_range(0.0, 8.0)
	_drift()
	visible = false
	rig.set_process(false)
	TimeManager.period_changed.connect(_on_period)
	world.gates.last_call.connect(_on_last_call)


func portrait() -> Dictionary:
	var own := FACES % npc_id
	return {"id": def.get("portrait", ""), "face": own if ResourceLoader.exists(own) else FACES % def.look, "appearance": {}, "royal": true}


## Asked by everyone near, all the time, so it is looked up only now and then.
func marker() -> String:
	if Time.get_ticks_msec() >= _mark_until:
		_mark_until = Time.get_ticks_msec() + 400 + _rng.randi() % 200
		_mark = super()
	return _mark


func on_map(big: bool) -> bool:
	return def.has("service") or marker() in ["!", "?"] if big else _awake and room == ""


func _people() -> Array:
	return world.awake if _awake else world.folk


func _others_near(reach: float) -> Array:
	var found := []
	var here := position
	reach *= reach
	for n: Citizen in world.awake:
		if n.position.distance_squared_to(here) < reach and n != self and n.room == "":
			found.append(n)
	return found


func _chats() -> Array:
	return GameData.load_json(WORDS).chats


func _physics_process(delta: float) -> void:
	if not is_near:
		if _awake:
			_awake = false
			_part()
			visible = false
			rig.set_process(false)
			_nap = _rng.randf_range(1.0, 6.0)
		_nap -= delta
		if _nap <= 0.0:
			_nap = _rng.randf_range(6.0, 12.0)
			_drift()
		return
	if not _awake:
		_awake = true
		visible = room == ""
	_plan_in -= delta
	if leader != null:
		_escort()
	super(delta)
	if npc_id == "king" and room == "":
		_be_greeted(delta)


# --- where to -------------------------------------------------------------------
func _stops() -> Array:
	var now := TimeManager.minute_of_day
	if def.has("guard"):
		return def.night if VillageGates.closing(now) else def.day
	match TimeManager.period():
		TimeManager.Period.NIGHT:
			return def.get("night", [["home"]])
		TimeManager.Period.EVENING:
			return def.get("evening", def.day)
	return def.day


## The king's walk through the city.
func _on_tour() -> bool:
	var now := TimeManager.minute_of_day
	return def.has("walk") and now >= int(def.walk.from) and now < int(def.walk.to) and _at < def.walk.stops.size() - 1


func _next() -> void:
	if _on_tour():
		_at += 1
		_head_for(def.walk.stops[_at])
		return
	var stops := _stops()
	if def.has("rounds"):
		_go_on(stops)
		_head_for(stops[_at])
		return
	if def.has("walk") and TimeManager.minute_of_day >= int(def.walk.to):
		_at = -1
	if stops.size() == 1 and _goal == stops[0]:
		_wait = 5.0
		return
	if room == "" and _rng.randf() < 0.45 and _visit_someone():
		return
	stops = stops.filter(func(s: Array) -> bool: return s != _goal and not _taken(s))
	if stops.is_empty():
		_wait = 4.0
		return
	_head_for(stops[_rng.randi() % stops.size()])


## The next place of a round, past those where somebody stands.
func _go_on(stops: Array) -> void:
	for i in stops.size():
		_at = (_at + 1) % stops.size()
		if not _taken(stops[_at]):
			return


## Guards keep to their own gate, and nobody walks out of the city for a chat.
func _may_visit(n: Npc) -> bool:
	if def.has("still") or n.def.has("still") or leader != null or n.leader != null or n.def.part != def.part or _on_tour() or n._on_tour():
		return false
	if def.has("guard"):
		return n.def.where == def.where
	return world.village.has_point(n.position) == world.village.has_point(door)


## Also by somebody who is too far away to be seen now.
func _taken(stop: Array, but: Npc = null) -> bool:
	if stop[0] is String:
		return false
	var at := Vector2(stop[0], stop[1])
	var room_there := (SPACE + 4.0) * (SPACE + 4.0)
	for n: Citizen in world.folk:
		if n == self or n == but:
			continue
		if n._goal.size() > 2 and Vector2(n._goal[0], n._goal[1]).distance_squared_to(at) < room_there:
			return true
		if n.room == "" and n._path.is_empty() and n.position.distance_squared_to(at) < room_there:
			return true
	return false


func _head_for(stop: Array) -> void:
	_part()
	if room == "":
		_goal = stop
		_walk_to_goal()
	elif stop != _goal and not (stop == ["home"] and inside == door):
		if _someone_at(inside + STEP_OUT):
			_blocked_for += 1.0
			_wait = 1.0
			return
		_blocked_for = 0.0
		_goal = stop
		_go_out()


func _walk_to_goal() -> void:
	match _goal[0]:
		"home": _path = world.route(position, door + STEP_OUT, _standing())
		"in": _path = world.route(position, world.door_at(_goal[1]) + STEP_OUT, _standing())
		_: _path = world.route(position, Vector2(_goal[0], _goal[1]), _standing())


func _arrive() -> void:
	super()
	if room == "" and _on_tour():
		_wait = _rng.randf_range(3.0, 6.0)
	elif room == "" and (def.has("rounds") or def.has("guard")):
		_wait = _rng.randf_range(2.0, 7.0)


func _go_in() -> void:
	var at_home: bool = _goal[0] == "home"
	inside = door if at_home else world.door_at(_goal[1])
	room = def.house if at_home else _goal[1]
	position = inside
	visible = false
	_path.clear()
	_wait = _rng.randf_range(18.0, 50.0)


func _door_is_busy(last: bool, left: float) -> bool:
	if room != "" or not last or not _goal[0] is String or left > SPACE + 8.0 or _blocked_for > 12.0:
		return false
	return _people().any(func(n: Npc) -> bool:
		if n == self or n.room != "" or n._path.size() != 1 or n._path[-1] != _path[-1]:
			return false
		var theirs := n.position.distance_to(_path[-1])
		return theirs < left or (theirs == left and n.npc_id < npc_id))


func _on_period(period: TimeManager.Period) -> void:
	if period == TimeManager.Period.NIGHT and not def.has("night"):
		_head_for(["home"])
	elif room != "" or def.has("guard"):
		_wait = minf(_wait, _rng.randf_range(1.0, 14.0))


## The gates close soon: their guards come inside.
func _on_last_call() -> void:
	if def.has("guard"):
		var posts: Array = def.night.filter(func(s: Array) -> bool: return not _taken(s))
		if not posts.is_empty():
			_head_for(posts[_rng.randi() % posts.size()])


## Inside the city at once: the gates can wait no longer.
func be_home() -> void:
	_drift()
	visible = _awake and room == ""


## Somewhere else, without the walk. Nobody sees it.
func _drift() -> void:
	_part()
	_path.clear()
	_blocked_for = 0.0
	if leader != null and leader.room == "":
		room = ""
		position = leader.position + Vector2(BESIDE * _side, 0.0)
		return
	var stops := _stops()
	if _on_tour():
		_at = clampi(int(def.walk.stops.size() * (TimeManager.minute_of_day - def.walk.from) / (def.walk.to - def.walk.from)), 0, def.walk.stops.size() - 1)
		_goal = def.walk.stops[_at]
	elif def.has("rounds"):
		_at = _at if _at >= 0 else _rng.randi() % stops.size()
		_go_on(stops)
		_goal = stops[_at]
	else:
		var open := stops.filter(func(s: Array) -> bool: return not _taken(s))
		_goal = (stops if open.is_empty() else open)[_rng.randi() % (stops if open.is_empty() else open).size()]
	if _goal[0] is String:
		_go_in()
		return
	room = ""
	position = Vector2(_goal[0], _goal[1])
	rig.face({"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[_goal[2]])
	_wait = _rng.randf_range(1.0, 7.0 if def.has("guard") else 18.0)


# --- the king and his guards ----------------------------------------------------
## Walks beside the king while he is out.
func _escort() -> void:
	if leader.room != "" or not leader._awake or room != "":
		pace = PACE
		return
	_wait = 4.0
	var spot := leader.position + Vector2(BESIDE * _side, 0.0)
	if not world.is_walkable(spot):
		spot = leader.position + Vector2(0.0, BESIDE * _side)
		if not world.is_walkable(spot):
			spot = leader.position - leader._heading * BESIDE
	var gap := position.distance_to(spot)
	pace = PACE * (2.0 if gap > 70.0 else 1.5 if gap > 30.0 else 1.0)
	if gap > 12.0 and _plan_in <= 0.0:
		_plan_in = 0.35
		_goal = [spot.x, spot.y, "down"]
		_path = world.route(position, spot)
	elif _path.is_empty():
		rig.face(leader._heading if leader._heading != Vector2.ZERO else Vector2.DOWN)


## People turn to the king and say so. Now and then he has a word for them.
func _be_greeted(delta: float) -> void:
	_greet_in -= delta
	if _greet_in > 0.0:
		return
	_greet_in = 1.0
	for n: Citizen in world.awake:
		if n != self and n.leader == null and n.room == "" and n._path.is_empty() and n._with == null and n._bubble_for <= 0.0 and n.position.distance_to(position) < 84.0:
			n.rig.face(position - n.position)
			n.say(BOWS[_rng.randi() % BOWS.size()], 2.4)
			n._wait = maxf(n._wait, 3.0)
			_greet_in = 6.0
			if _rng.randf() < 0.5:
				create_tween().tween_callback(say.bind(THANKS[_rng.randi() % THANKS.size()], 2.4)).set_delay(2.0)
			return
