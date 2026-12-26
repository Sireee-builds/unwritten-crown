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
## They talk (TALK): they visit each other for a chat, buy something at a stall, greet
## whom they pass, call out their wares, listen to the bard, and know the hero.
## There are more than a hundred, so only those near the hero (kingdom.gd, `awake`) really
## walk. The others change their place from time to time, unseen.

const DAYS := "res://data/npcs/kingdom_days.json"
const WORDS := "res://data/npcs/kingdom.json"
const TALK := "res://data/npcs/kingdom_talk.json"
const SPOKEN := "res://data/npcs/kingdom_spoken.json"
const FACES := "res://assets/kingdom_folk/faces/%s.png"
const BOWS := ["Your Majesty.", "Long live the king!", "Sire.", "Good health, Your Majesty."]
const THANKS := ["Stand easy. I am only out for a walk.", "Good day to you. How is the family?", "Carry on, carry on."]
const SAME_AGAIN := 25000  # so long until one hears the same recording again, in ms
const WAYS := {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}
const BESIDE := 36.0  # how far from the king his guards walk

var leader: Citizen  # whom they walk beside when that one is about
var _side := 1.0
var is_near := false  # set by the kingdom, once a step
var _awake := false
var _hosted := false  # in the room the hero is in, at `_stand`
var _stand := "down"
var _nap := 0.0
var _away := false  # on the road with the hero
var _in_ashbrook := false
var _at := -1  # which place of their round, for those who go in order
var _plan_in := 0.0
var _greet_in := 3.0
var _word_in := 0.0
var _met := {}  # whom they have greeted, and when
var _mark := ""
var _mark_until := 0


static var _told: Array = []  # the last chats that were heard, so that none comes back soon
static var _hero_spoken_to := 0
static var _was_heard := {}  # when each recording was last played
static var _alarm := -90000


static func living(id: String, w: Node) -> Citizen:
	var n := Citizen.new()
	n.npc_id = id
	n.world = w
	n.def = GameData.npc(id).duplicate()
	n.def.merge(GameData.load_json(DAYS).people[id])
	n.def.merge({"house": "house"})
	n._as_it_is_now()
	if not n.def.has("desk"):  # the two at the guild's tables keep theirs
		n.def.erase("service")
	if Shop.CITY.has(n.def.house):
		n.def.service = n.def.house
	if id == "trader":
		n.def.service = "wagon"
	n.home = Vector2(n.def.door[0], n.def.door[1])
	n.position = n.home
	return n


## For some people a quest changes where they live. "after" in kingdom_days.json holds
## [quest, answer or "", what is different from then on].
func _as_it_is_now() -> void:
	for change: Array in def.get("after", []):
		var id := StringName(change[0])
		if QuestManager.state(id) == QuestManager.State.COMPLETED and (change[1] == "" or QuestManager.choice(id) == change[1]):
			def.merge(change[2], true)


func move_house() -> void:
	if not def.has("after"):
		return
	var was := [def.door, def.house]
	_as_it_is_now()
	if was == [def.door, def.house]:
		return
	home = Vector2(def.door[0], def.door[1])
	door = home
	if not _hosted:  # else when the hero goes out of the room
		_drift()


## The trader on the road, or somebody who spends the day in Ashbrook.
func is_in_ashbrook() -> bool:
	return TradeWagon.is_out() if npc_id == "trader" else Visitors.is_out(npc_id)


## Out with the hero (Escort), and back again.
func step_aside(yes: bool) -> void:
	if yes:
		_part()
		_path.clear()
		visible = false
		_away = true
	else:
		_away = false
		_drift()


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
	return {"id": painting(npc_id, def), "face": own if ResourceLoader.exists(own) else FACES % def.look, "appearance": {}, "royal": true}


## The painted portrait of somebody of Valedorn, or "". The guards of a gate share one.
static func painting(id: String, about: Dictionary) -> String:
	if id != "trader" and not GameParts.kingdom_there():  # his comes with the world
		return ""
	for name: String in [about.get("portrait", ""), id, about.get("look", "") if str(about.get("look", "")).begins_with("gate_guard_") else ""]:
		if name != "" and Art.codex("portraits/%s.png" % name) != null:
			return name
	return ""


## Asked by everyone near, all the time, so it is looked up only now and then.
func marker() -> String:
	if Time.get_ticks_msec() >= _mark_until:
		_mark_until = Time.get_ticks_msec() + 400 + _rng.randi() % 200
		_mark = super()
	return _mark


func on_map(big: bool) -> bool:
	return (def.has("service") and not def.has("desk")) or marker() in ["!", "?"] if big else _awake and room == ""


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
	return GameData.load_json(WORDS).chats + GameData.load_json(TALK).chats


## Is in the room the hero comes into, and stays there until they go.
func be_there(key: String, at: Vector2, facing: String) -> void:
	_part()
	_path.clear()
	_blocked_for = 0.0
	_hosted = true
	_awake = false
	_stand = facing
	room = key
	inside = world.map_position()
	position = at
	visible = true
	rig.moving = false
	rig.face(WAYS[facing])


## Whoever stands behind a table is spoken to across it.
func interact_position() -> Vector2:
	return global_position + (Vector2(0, 36) if _hosted and def.has("desk") else Vector2.ZERO)


func interact(w: Node) -> void:
	super(w)
	if def.has("desk"):
		rig.talk()


func _in_sight() -> bool:
	return _hosted or super()


func be_gone() -> void:
	_hosted = false
	visible = false
	rig.set_process(false)
	_drift()


## Whether one would find them inside this door now.
func is_in(at: Vector2) -> bool:
	return door == at and not _on_tour() and (leader == null or not leader._on_tour()) and (room != "" or position.distance_to(at) > 420.0)


func _physics_process(delta: float) -> void:
	if _in_ashbrook != is_in_ashbrook() and not _hosted:
		_in_ashbrook = not _in_ashbrook
		step_aside(_in_ashbrook)
	if _away:
		visible = false
		return
	if _hosted:
		_wait = 9.0
		super(delta)
		if world.player.position.distance_to(interact_position()) > INTERACT_RANGE + 6.0:
			rig.face(WAYS[_stand])
		return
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
			_drift(true)
		return
	if not _awake:
		_awake = true
		visible = room == ""
	_plan_in -= delta
	if leader != null:
		_escort()
	super(delta)
	if room == "" and dances == null:
		if npc_id == "king":
			_be_greeted(delta)
		else:
			_have_a_word(delta)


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
	if _to_the_festival():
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
	if room == "" and _rng.randf() < 0.6 and _visit_someone():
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
	if not super(n) or def.has("still") or n.def.has("still") or leader != null or n.leader != null or not world.same_part(self, n) or _on_tour() or n._on_tour():
		return false
	if def.has("guard"):
		return n.def.where == def.where
	return world.village.has_point(n.position) == world.village.has_point(door)


## Also by somebody who is too far away to be seen now.
func _taken(stop: Array, but: Npc = null) -> bool:
	if stop[0] is String:
		return false
	var at := Vector2(stop[0], stop[1])
	if world.festival != null and world.festival.holds(at, self):
		return true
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
	if not _feast().is_empty():
		return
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


## Somewhere else, without the walk. Nobody sees it: `walk_up`, whoever has a place where
## the hero is now comes there on foot, from out of sight.
func _drift(walk_up := false) -> void:
	var from := map_position()
	var was_in := room != ""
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
		var feast := _feast()
		if feast.size() == 1 or feast.any(func(s: Array) -> bool: return not _taken(s)):
			stops = feast
		var open := stops.filter(func(s: Array) -> bool: return feast.size() == 1 or not _taken(s))
		_goal = (stops if open.is_empty() else open)[_rng.randi() % (stops if open.is_empty() else open).size()]
	if _goal[0] is String:
		_go_in()
		return
	room = ""
	position = Vector2(_goal[0], _goal[1])
	rig.face(WAYS[_goal[2]])
	if walk_up and world.indoors == "" and world.is_about(position) and world.in_one_part(from, position):
		_walk_up(from + STEP_OUT if was_in else from)
	_wait = _rng.randf_range(1.0, 7.0 if def.has("guard") else 18.0)


## On the way to `position` from `from`: already as far as the hero does not see them.
func _walk_up(from: Vector2) -> void:
	var to := position
	_path = world.route(from, to)
	position = from
	while not _path.is_empty():
		var next := position.move_toward(_path[0], 16.0)
		position = next
		if world.is_about(next):
			return
		if position == _path[0]:
			_path.pop_front()
	position = to


# --- what they say --------------------------------------------------------------
static func _hour() -> String:
	match TimeManager.period():
		TimeManager.Period.NIGHT:
			return "night"
		TimeManager.Period.EVENING:
			return "evening"
	return "day"


## A purchase at a stall, a chat of just these two, or small talk that fits the hour and
## the place, and has not been heard for a while.
func _pick_chat(friend: Npc) -> Array:
	var talk := GameData.load_json(TALK)
	if talk.stalls.has(friend.npc_id) and not def.has("guard") and _rng.randf() < 0.6:
		var sales: Array = talk.stalls[friend.npc_id]
		var sale: Dictionary = sales[_rng.randi() % sales.size()]
		var said := []
		for i in sale.lines.size():
			said.append([self if i % 2 == 0 else friend, sale.lines[i], sale.item if i == 1 else ""])
		return said
	var own := []
	var any := []
	var land := "city" if world.village.has_point(position) else "country"
	for c: Dictionary in _chats():
		if c.lines[0] in _told:
			continue
		if c.has("who"):
			if c.who == [npc_id, friend.npc_id]:
				own.append([c.lines, self, friend])
			elif c.who == [friend.npc_id, npc_id]:
				own.append([c.lines, friend, self])
		elif c.get("when", _hour()) == _hour() and c.get("land", land) == land:
			any.append([c.lines, self, friend])
	var from := own if not own.is_empty() and (any.is_empty() or _rng.randf() < 0.6) else any
	var pick: Array = from[_rng.randi() % from.size()]
	_told.append(pick[0][0])
	if _told.size() > 24:
		_told.pop_front()
	var lines := []
	for i in pick[0].size():
		lines.append([pick[1 + i % 2], pick[0][i], ""])
	return lines


## What is recorded for this person: {words: clip}. Those with lines of their own have
## their own voice, and leave the lines of the street to the others.
func recorded(only_talk := false) -> Dictionary:
	var all := GameData.load_json(SPOKEN)
	var clips: Dictionary = all.lines
	var own := clips.keys().filter(func(c: String) -> bool: return clips[c].by.any(func(b: String) -> bool: return npc_id.begins_with(b)))
	if own.is_empty():
		var kind := "woman" if all.women.any(func(look: String) -> bool: return str(def.look).begins_with(look)) else "man"
		own = clips.keys().filter(func(c: String) -> bool: return kind in clips[c].by)
	var out := {}
	for c: String in own:
		if not only_talk or clips[c].get("talk", false):
			out[clips[c].words] = c
	return out


## Says it, and aloud when it is recorded for this person and the hero is near.
func say(line: String, seconds: float) -> void:
	var clip: String = recorded().get(line, "")
	var now := Time.get_ticks_msec()
	if clip != "" and (world.indoors == "" or _hosted) and now - int(_was_heard.get(clip, -SAME_AGAIN)) >= SAME_AGAIN:
		var time := AudioManager.say_aloud(clip, position.distance_to(world.player.position), false, HEARD + 40.0, true)
		if time > 0.0 and def.has("desk"):
			rig.talk()
		if time > 0.0:
			_was_heard[clip] = now
			seconds = maxf(seconds, time + 0.4)
	super(line, seconds)


## One of these, rather one that can be heard. `words` finds the line in an entry.
func _pick(from: Array, words := func(e: Variant) -> String: return str(e)) -> Variant:
	var known := recorded()
	var now := Time.get_ticks_msec()
	var loud := from.filter(func(e: Variant) -> bool: return known.has(words.call(e)) and now - int(_was_heard.get(known[words.call(e)], -SAME_AGAIN)) >= SAME_AGAIN)
	if not loud.is_empty() and _rng.randf() < 0.55:
		from = loud
	return from[_rng.randi() % from.size()]


func _keeps_watch() -> bool:
	return "_guard_" in npc_id and npc_id.get_slice("_", 0) in ["west", "north", "east", "south"] or npc_id.begins_with("patrol_")


## Now and then a word that is not a conversation.
func _have_a_word(delta: float) -> void:
	_word_in -= delta
	if _word_in > 0.0 or _with != null or _bubble_for > 0.0:
		return
	_word_in = _rng.randf_range(0.4, 0.8)
	var hero: Node2D = world.player
	if position.distance_to(hero.position) > HEARD + 60.0 or _drowned_out():
		return
	var now := Time.get_ticks_msec()
	if _keeps_watch() and now - _alarm > 90000 and get_tree().get_nodes_in_group("enemies").any(func(e: Enemy) -> bool: return e.is_alive() and e.position.distance_to(position) < 210.0):
		_alarm = now
		say(_pick(GameData.load_json(TALK).guards.danger), 2.6)
		return
	if now - _hero_spoken_to > 25000 and position.distance_to(hero.position) < 70.0 and not _met.has("hero") and _rng.randf() < 0.3:
		var level := int(GameManager.character.level)
		var known: Array = GameData.load_json(TALK).hero.filter(func(h: Array) -> bool: return level >= h[0] and (level < 30 or h[0] >= 30))
		var name := Renown.rank()
		var for_name: Array = GameData.load_json(TALK).names[name]
		_met.hero = true
		_hero_spoken_to = now
		if _path.is_empty():
			rig.face(hero.position - position)
		if not for_name.is_empty() and _rng.randf() < 0.45:
			say(_pick(for_name), 3.2)
		elif _keeps_watch():
			say(_pick(GameData.load_json(TALK).guards[_hour()]), 3.2)
		else:
			say(_pick(known, func(h: Array) -> String: return h[1])[1], 3.2)
		return
	for n: Citizen in _others_near(80.0):
		if n._with != null or n._bubble_for > 0.0 or now - int(_met.get(n.npc_id, -200000)) < 120000 or (_path.is_empty() and n._path.is_empty()) or n.npc_id == "king":
			continue
		_met[n.npc_id] = now
		n._met[npc_id] = now
		var pairs: Array = GameData.load_json(TALK).greet[_hour()]
		var pair: Array = _pick(pairs, func(p: Array) -> String: return p[0])
		say(pair[0], 1.8)
		n._answer(pair[1], self)
		if _path.is_empty():
			rig.face(n.position - position)
		return
	var calls: Array = GameData.load_json(TALK).calls.get(npc_id, [])
	if _path.is_empty() and not calls.is_empty() and _rng.randf() < 0.16:
		var bard := npc_id == "city_bard"
		say(_pick(calls), 5.0 if bard else 2.8)
		if bard:
			rig.do_habit()
			for n: Citizen in _others_near(130.0):
				if n._path.is_empty() and n._with == null:
					n.rig.face(position - n.position)
					n._wait = maxf(n._wait, _rng.randf_range(5.0, 9.0))


func _answer(line: String, to: Citizen) -> void:
	_word_in = 3.0
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_callback(func() -> void:
		if room == "" and _with == null and is_instance_valid(to):
			say(line, 1.8)
			if _path.is_empty():
				rig.face(to.position - position))


## Somebody else is talking close by; two bubbles would cover each other.
func _drowned_out() -> bool:
	return _others_near(84.0).any(func(n: Citizen) -> bool: return n._bubble_for > 0.0)


# --- the king and his guards ----------------------------------------------------
## Walks beside the king while he is out.
func _escort() -> void:
	if leader.room != "" or not leader._awake or room != "":
		pace = PACE
		return
	_wait = 4.0
	_word_in -= get_physics_process_delta_time()
	if _word_in <= 0.0:
		_word_in = _rng.randf_range(9.0, 18.0)
		var words: Array = GameData.load_json(TALK).escort.get(npc_id, [])
		if not words.is_empty() and leader.position.distance_to(world.player.position) < 120.0 and not _drowned_out():
			say(_pick(words), 2.8)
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
			n.say(n._pick(BOWS), 2.4)
			n._wait = maxf(n._wait, 3.0)
			_greet_in = 6.0
			if _rng.randf() < 0.5:
				create_tween().tween_callback(say.bind(_pick(THANKS), 2.6)).set_delay(2.0)
			return
