class_name QuestGuide
extends Node
## Walks the hero to a quest by themself: pressing the quest on screen, or its key,
## sets them off to the next goal, to whoever gave it, or to whoever has one to give.
## Talking, picking and gathering are done on arrival; fighting is left to the player.
## Any step, blow or dodge of the player's own ends the walk, and so does being hurt.

signal changed

const FIGHT_AT := 120.0  # stops this far from a foe
const STUCK := 1.6       # seconds without getting anywhere
const ROUND := 0.35      # after this long they look for a way around
const MOST_TRIES := 8    # so many times on one stretch
const BERTH := 15.0      # this far from people standing about

static var _carried: StringName = &""  # a walk that goes on beyond the border

var world: Node2D
var last_stop := ""  # why the last walk ended
var quest: StringName = &""  # the one being walked to, "" for none

var _grid: AStarGrid2D  # the whole map for people: through the gates, unlike the beasts' trails
var _way: Array[Vector2] = []
var _to := Vector2.INF
var _goal := {}
var _near := INF  # the closest they have come to the next corner
var _still := 0.0
var _plan_in := 0.0
var _hp := 0
var _pause := 0.0
var _let_by: Array = []  # people the hero squeezes past
var _tries := 0
var _best := INF  # the closest to the goal so far
var _solid: PackedByteArray  # the world's, and the open doors of the gates


func walking() -> bool:
	return quest != &""


## Sets off, or stops when this quest is being walked to already.
func toggle(id: StringName) -> void:
	if quest == id:
		stop()
	else:
		go(id)


func go(id: StringName) -> void:
	quest = id
	_hp = world.player.hp()
	_pause = 0.0
	_forget_way()
	_goal = find_goal(id)
	if _goal.has("why"):
		world.hud.toast(_goal.why, Palette.GOLD)
		stop()
		return
	changed.emit()


func stop(why := "") -> void:
	last_stop = why
	quest = &""
	_forget_way()
	if world.player != null:
		world.player.auto_way = Vector2.ZERO
	if why != "":
		world.hud.toast(why)
	changed.emit()


func _forget_way() -> void:
	_way.clear()
	_to = Vector2.INF
	_near = INF
	_still = 0.0
	_plan_in = 0.0
	_tries = 0
	_best = INF


func _physics_process(delta: float) -> void:
	if not _let_by.is_empty():
		_close_up()
	if quest == &"":
		if _carried != &"" and not world._moving and not SceneManager.is_dark() and not world.hud.is_modal() and world.player.controls_enabled:
			var on := _carried
			_carried = &""
			if QuestManager.state(on) == QuestManager.State.ACTIVE or QuestManager.is_available(on):
				go(on)
		return
	var p: Player = world.player
	p.auto_way = Vector2.ZERO
	if world._moving or SceneManager.is_dark():
		_forget_way()
		return
	if not p.is_alive() or p.own_input() != Vector2.ZERO or p.state != Player.State.NORMAL or p.cooldown_left("basic") > 0.0:
		stop()
		return
	if p.hp() < _hp:
		stop("Something is after you.")
		return
	_hp = p.hp()
	_pause -= delta
	if _pause > 0.0:
		return
	_plan_in -= delta
	if _plan_in <= 0.0:
		_plan_in = 0.4
		_goal = find_goal(quest)  # people and beasts walk about
		if _goal.has("why"):
			stop(_goal.why)
			return
	if world.indoors != "":
		_indoors(p, delta)
	else:
		_outdoors(p, delta)


func _outdoors(p: Player, delta: float) -> void:
	var to: Vector2 = _goal.at
	if p.position.distance_to(to) <= float(_goal.reach) and (_goal.act != "fight" or world._clear_between(p.position, to)):
		_arrive()
		return
	if to.distance_to(_to) > 24.0 or _way.is_empty():
		_to = to
		_way = way(p.position, to, true)
		_near = INF
	while _way.size() > 1 and p.position.distance_to(_way[0]) < 7.0:
		_way.pop_front()
		_near = INF
	if _way.size() == 1 and p.position.distance_to(_way[0]) < 5.0:
		if _goal.act == "look" or (_goal.act in ["talk", "take"] and p.position.distance_to(to) < world.INTERACT_RANGE):
			_arrive()
		elif _squeeze_past(p):  # shut in by people
			_way.clear()
		else:
			stop()  # as near as there is a way
		return
	if p.position.distance_to(to) < _best - 60.0:
		_best = p.position.distance_to(to)
		_tries = 0
	if _still > ROUND and _tries < MOST_TRIES:  # somebody stands there: around them
		_tries += 1
		_way.clear()
		_still = 0.0
		return
	_step_to(p, _way[0], delta)


## In a room: to whoever is wanted there, or out of the door again.
func _indoors(p: Player, delta: float) -> void:
	var room: Rect2 = world.rooms.room(world.indoors)
	var who: Npc = _goal.get("npc")
	if _goal.has("room"):  # through as many rooms as it takes
		var to: Vector2 = who.position if who != null and who.visible and who.room == _goal.room else _goal.get("spot", world.rooms.room(_goal.room).get_center())
		if (who == null or who.visible) and p.position.distance_to(to) < (world.INTERACT_RANGE - 4.0 if who != null else 24.0):
			_arrive()
			return
		_step_inside(p, world.rooms.lead(world.indoors, p.position, _goal.room, to), delta)
		return
	var at := room.position + Vector2(room.size.x / 2.0, room.size.y + 4.0)
	if who != null and room.has_point(who.position):
		at = who.position
		if p.position.distance_to(at) < world.INTERACT_RANGE - 4.0:
			_arrive()
			return
	elif world.rooms.together(world.indoors).size() > 1:  # in the castle: through its rooms
		var there: bool = who != null and world.rooms.together(world.indoors).any(func(k: String) -> bool: return world.rooms.room(k).has_point(who.position))
		_step_inside(p, world.rooms.toward(world.indoors, p.position, who.position if there else Vector2.INF), delta)
		return
	elif absf(p.position.x - at.x) > 14.0:
		at.y = room.position.y + room.size.y - 24.0  # first level with the doormat
	_step_inside(p, at, delta)


## Around the furniture and whoever stands about in a room, corner by corner.
func _step_inside(p: Player, at: Vector2, delta: float) -> void:
	if at.distance_to(_to) > 12.0 or _still > 0.5:
		if at.distance_to(_to) > 12.0:
			_near = INF
		_to = at
		_way = _room_way(p, at)
		if _still > 0.5:
			_near = INF
			_tries += 1
			if _tries > MOST_TRIES * 3:
				stop("The way is blocked here.")
				return
	while not _way.is_empty() and p.position.distance_to(_way[0]) < 4.0:
		_way.pop_front()
		_near = INF
		_still = 0.0
	_step_to(p, at if _way.is_empty() else _way[0], delta, _tries > 2)


func _room_way(p: Player, to: Vector2) -> Array[Vector2]:
	var shape := CircleShape2D.new()
	shape.radius = 6.5  # a little more than the hero (Player)
	var ask := PhysicsShapeQueryParameters2D.new()
	ask.shape = shape
	ask.collision_mask = Combat.LAYER_WORLD
	ask.exclude = [p.get_rid()]
	for n: Variant in _let_by:
		if is_instance_valid(n):
			ask.exclude = ask.exclude + [n.get_rid()]
	var space := p.get_world_2d().direct_space_state
	var free := func(at: Vector2) -> bool:
		ask.transform = Transform2D(0.0, at + Vector2(0, -4))
		return space.intersect_shape(ask, 1).is_empty()
	var straight := func(a: Vector2, b: Vector2) -> bool:
		for i in int(a.distance_to(b) / 5.0) + 1:
			if not free.call(a.move_toward(b, i * 5.0)):
				return false
		return true
	if straight.call(p.position, to):
		return []
	const STEP := 10.0
	var room: Rect2 = world.rooms.room(world.indoors)
	var before := {Vector2i.ZERO: Vector2i.ZERO}
	var todo: Array[Vector2i] = [Vector2i.ZERO]
	var best := Vector2i.ZERO
	var k := 0
	while k < todo.size():
		var c := todo[k]
		k += 1
		var here := p.position + Vector2(c) * STEP
		if here.distance_to(to) < (p.position + Vector2(best) * STEP).distance_to(to):
			best = c
			if here.distance_to(to) < STEP:
				break
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := c + d
			var spot := p.position + Vector2(next) * STEP
			if not before.has(next) and room.grow(6.0).has_point(spot) and free.call(spot):
				before[next] = c
				todo.append(next)
	var points: Array[Vector2] = []
	while best != Vector2i.ZERO:
		points.push_front(p.position + Vector2(best) * STEP)
		best = before[best]
	var out: Array[Vector2] = []
	var at := p.position
	for i in points.size():
		if i == points.size() - 1 or not straight.call(at, points[i + 1]):
			out.append(points[i])
			at = points[i]
	return out


func _step_to(p: Player, at: Vector2, delta: float, slide := false) -> void:
	var off := p.position.distance_to(at)
	if off < _near - 1.0:
		_near = off
		_still = 0.0
	_still += delta
	var dir := (at - p.position).normalized()
	if _still > 0.35 and slide:  # past a table: sideways for a moment
		dir = dir.rotated(PI / 2.6 * (1.0 if int(_still / 0.8) % 2 == 0 else -1.0))
	if _still > (STUCK * 2.5 if slide else STUCK):
		if _squeeze_past(p):
			_still = 0.0
			_way.clear()
			return
		stop("The way is blocked here.")
		return
	p.auto_way = dir


## Hemmed in by people who stand about: they let the hero through.
func _squeeze_past(p: Player) -> bool:
	var before := _let_by.size()
	for n: Npc in get_tree().get_nodes_in_group("npcs"):
		if n.visible and not n in _let_by and n.position.distance_to(p.position) < 40.0:
			p.add_collision_exception_with(n)
			_let_by.append(n)
	return _let_by.size() > before


## Whoever let the hero by stands firm again, once there is room between them.
func _close_up() -> void:
	for n: Variant in _let_by.duplicate():
		if not is_instance_valid(n) or n.position.distance_to(world.player.position) > 44.0:
			_let_by.erase(n)
			if is_instance_valid(n):
				world.player.remove_collision_exception_with(n)


func _arrive() -> void:
	var act: String = _goal.act
	var thing: Node = _goal.get("node")
	var who: Npc = _goal.get("npc")
	_forget_way()
	if _goal.has("room") and world.indoors == "":
		var key: String = world.rooms.building(_goal.room)
		world.enter(key, world.door_at(key))
		return
	match act:
		"beside":
			_pause = 0.3
		"talk":
			if world.indoors == "" and who.room != "":
				var door := _door_of(who)
				if door != null:
					world.enter(door.room, door.global_position)
					return
			stop()
			who.interact(world)
		"take":
			thing.interact(world)
			_pause = 0.5
			if QuestManager.state(quest) != QuestManager.State.ACTIVE:
				stop()
		"look":  # the place counts as seen once its name is known
			_pause = 0.4
			if not QuestManager.wanted("visit", str(_goal.target)).is_empty() and world.current_area != str(_goal.target):
				stop()
		"road":  # over the border, and on from there
			var on := quest
			stop()
			_carried = on
			world.travel(world.way_out().to)
		_:
			stop()


func _door_of(who: Npc) -> HouseDoor:
	for d: HouseDoor in get_tree().get_nodes_in_group("doors"):
		if d.position.distance_to(who.inside) < 2.0:
			return d
	return null


# --- where to -------------------------------------------------------------------
## What is next for this quest: {at, reach, act, ...}, or {"why"} when nobody can
## be sent there now.
func find_goal(id: StringName) -> Dictionary:
	var def := QuestManager.definition(id)
	var goal := {}
	if QuestManager.state(id) == QuestManager.State.ACTIVE and not QuestManager.is_ready(id):
		var why := ""
		var objectives: Array = def.objectives
		for i in objectives.size():
			if not QuestManager.is_open(id, i):
				continue
			goal = _place_of(objectives[i], def)
			if not goal.has("why"):
				break
			why = goal.why if why == "" else why
		if goal.has("why"):
			return {"why": why}
	elif QuestManager.is_ready(id):
		goal = _person(QuestManager.ender(id))
	elif QuestManager.is_available(id):
		goal = _person(str(def.giver))
	else:
		return {"why": "There is nothing to do for that quest now."}
	if goal.has("why"):
		return goal
	if world.gates.any_shut() and world.village.has_point(goal.at) != world.village.has_point(world.map_position()):
		return {"why": "The gates are shut until six in the morning."}
	return goal


## On the other map: to the end of the road.
func _over_the_border() -> Dictionary:
	return {"at": world.way_out().at, "reach": 20.0, "act": "road"}


func _person(id: String) -> Dictionary:
	if QuestManager.map_of_person(id) != world.map_id():
		return _over_the_border()
	for n: Npc in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == id:
			return {"at": n.map_position(), "reach": 20.0 if n.room != "" else 30.0, "act": "talk", "npc": n}.merged({"room": world.room_of(n)} if world.room_of(n) != "" else {})
	return {"why": "They are not here."}


func _place_of(goal: Dictionary, def: Dictionary) -> Dictionary:
	if goal.get("night", false) and not VillageGates.night(TimeManager.minute_of_day):
		return {"why": "That can only be done after dark, from six in the evening."}
	var name := str(goal.target)
	if QuestManager.map_of(def, goal) != world.map_id():
		return _over_the_border()
	match str(goal.type):
		"escort":
			for e: Escort in get_tree().get_nodes_in_group("escorts"):
				if e.goal == goal:
					return {"at": e.interact_position() + Vector2(0, 14), "reach": 60.0 if e.on_the_way else 18.0, "act": "beside" if e.on_the_way else "take", "node": e}
		"talk":
			return _person(name)
		"find", "pick":
			var spots := get_tree().get_nodes_in_group("interactable").filter(func(n: Node) -> bool: return n is QuestWorld.QuestSpot and n.goal == goal)
			if goal.has("room") and not spots.is_empty():
				return {"at": world.door_at(world.rooms.building(goal.room)), "reach": 20.0, "act": "take", "room": goal.room, "spot": spots[0].position, "node": spots[0]}
			return _nearest(spots, 14.0, "take", "There is nothing left to find there tonight.")
		"gather":
			var nodes := get_tree().get_nodes_in_group("gather").filter(func(n: GatherNode) -> bool: return n.available and n.item_id() == name)
			if not nodes.is_empty():
				return _nearest(nodes, 16.0, "take", "")
			var has := func(e: Enemy) -> bool: return e.is_alive() and e.data.get("loot", []).any(func(l: Dictionary) -> bool: return l.item == name)
			var have: Array = get_tree().get_nodes_in_group("enemies").filter(has)
			if have.is_empty():
				var homes: Array = world.map.enemy_zones.filter(func(z: Dictionary) -> bool: return GameData.enemy(z.enemy).get("loot", []).any(func(l: Dictionary) -> bool: return l.item == name))
				if not homes.is_empty():
					return _home_of(homes)
			return _nearest(have, FIGHT_AT, "fight", "There is none left just now. It grows back after a while.")
		"visit":
			for a: Dictionary in world.map.areas:
				if a.name == name:
					return {"at": Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3]).get_center(), "reach": 16.0, "act": "look", "target": name}
		"kill":
			if name == "tax_collectors":
				var lead: Soldier = world.collectors.collector()
				if lead == null or world.collectors.step == TaxParty.Step.LEAVING:
					return {"why": "The collectors come by day, along the east road. Wait for them in the village."}
				if not world.in_safe_zone(lead.position):
					return {"why": "The collectors are on the east road. Wait for them in the village."}
				return {"at": lead.position, "reach": 70.0, "act": "fight"}
			var foes := get_tree().get_nodes_in_group("enemies").filter(func(e: Enemy) -> bool: return e.is_alive() and (e.id == name or e.tag == name))
			if not foes.is_empty():
				return _nearest(foes, FIGHT_AT, "fight", "")
			var homes: Array = (def.get("spawns", []) + world.map.enemy_zones).filter(func(s: Dictionary) -> bool: return s.get("tag", s.enemy) == name)
			if not homes.is_empty():
				return _home_of(homes)
	return {"why": "Look at the map for this one."}


## The nearest place where such creatures live.
func _home_of(homes: Array) -> Dictionary:
	var from: Vector2 = world.map_position()
	var best := Vector2.INF
	for s: Dictionary in homes:
		var at := Rect2(s.rect[0], s.rect[1], s.rect[2], s.rect[3]).get_center()
		if best == Vector2.INF or at.distance_to(from) < best.distance_to(from):
			best = at
	return {"at": best, "reach": 60.0, "act": "fight"}


func _nearest(things: Array, reach: float, act: String, none: String) -> Dictionary:
	if things.is_empty():
		return {"why": none}
	var from: Vector2 = world.map_position()
	var best: Node2D = things[0]
	for n: Node2D in things:
		# the one being walked to stays the one, unless another is clearly nearer
		if n.position.distance_to(from) + (40.0 if best == _goal.get("node") else 0.0) < best.position.distance_to(from):
			best = n
	return {"at": best.position, "reach": reach, "act": act, "node": best}


# --- the way --------------------------------------------------------------------
## A way on foot across the whole map, straightened where nothing stands between.
## With `people` it leads around whoever stands about near the hero.
func way(from: Vector2, to: Vector2, people := false) -> Array[Vector2]:
	if _grid == null:
		_build_grid()
	var ends := [world._free_cell(_grid, from), world._free_cell(_grid, to)]
	var about: Array[Vector2] = []
	var shut: Array[Vector2i] = []  # squares somebody stands on, only for this one walk
	if people:
		for n: Npc in get_tree().get_nodes_in_group("npcs"):
			if n.room == "" and n != _goal.get("npc") and not n in _let_by and n.position.distance_to(from) < 500.0:
				about.append(n.position)
				var c := Vector2i(n.position / world.CELL)
				for y in range(-1, 2):
					for x in range(-1, 2):
						var cell := c + Vector2i(x, y)
						if _grid.region.has_point(cell) and not cell in ends and not _grid.is_point_solid(cell) and _grid.get_point_position(cell).distance_to(n.position) < BERTH:
							_grid.set_point_solid(cell)
							shut.append(cell)
	var points := _grid.get_point_path(ends[0], ends[1], true)
	for cell in shut:
		_grid.set_point_solid(cell, false)
	var out: Array[Vector2] = []
	var at := from
	var since := 0
	for i in range(1, points.size()):
		since += 1
		if since > 24 or not _open(at, points[i], about):
			at = points[i - 1]
			since = 0
			out.append(at)
	if not points.is_empty():
		out.append(points[-1])
	if points.is_empty() or _open(points[-1], to, []):
		out.append(to)
	return out


## Whether the hero fits through between two spots.
func _open(a: Vector2, b: Vector2, about: Array[Vector2]) -> bool:
	for who in about:
		if Geometry2D.get_closest_point_to_segment(who, a, b).distance_to(who) < BERTH:
			return false
	var side := (b - a).normalized().orthogonal() * 7.0
	for i in int(a.distance_to(b) / 6.0) + 1:
		var p := a.move_toward(b, i * 6.0)
		if _is_solid(p + side) or _is_solid(p - side):
			return false
	return true


func _is_solid(p: Vector2) -> bool:
	return not world.is_walkable(p) or _solid[int(p.y / world.CELL) * world._gw + int(p.x / world.CELL)] != 0


func _build_grid() -> void:
	_solid = world._blocked.duplicate()
	for r: Rect2 in world.gates.doorstops:
		for y in range(int(r.position.y / world.CELL), int(r.end.y / world.CELL) + 1):
			for x in range(int(r.position.x / world.CELL), int(r.end.x / world.CELL) + 1):
				_solid[y * world._gw + x] = 1
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, world._gw, world._gh)
	_grid.cell_size = Vector2(world.CELL, world.CELL)
	_grid.offset = _grid.cell_size / 2.0
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	var at := _solid.find(1)
	while at >= 0:
		_grid.set_point_solid(Vector2i(at % world._gw, at / world._gw))
		at = _solid.find(1, at + 1)
