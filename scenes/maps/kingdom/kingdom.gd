extends "res://scenes/maps/greenfield/greenfield.gd"
## The kingdom of Valedorn: the city in the middle and the five lands around it,
## one map without loading in between. It works like Greenfield, but it is four
## times as large, so its ground (KingdomGround) and all that stands on it
## (KingdomThings) are only there around the hero. Written by tools/build_kingdom.py.

const REACH := 52  # squares around the hero in which monsters find their way
const ABOUT := Vector2(560, 360)  # people farther away than this only change their places

var things: KingdomThings
var folk: Array[Citizen] = []  # everyone who lives here
var awake: Array[Citizen] = []  # those near enough to the hero to be seen or met
var _hosts: Array[Citizen] = []  # in the room the hero is in
var _doors := {}  # of the houses one can visit
var _parts: Array[Rect2] = []  # where people find their way, and the squares of each
var _grids := {}
var foes: KingdomFoes
var attack: GateAttack
var _told_shut := 0
var _near_trails: Array = [null, null]  # where monsters find their way around the hero: slim ones, broad ones
var _trail_at := Vector2i.ZERO
var _held: Array[Texture2D] = []  # so that a tree seen again need not be read again


func map_id() -> String:
	return "kingdom"


func _ready() -> void:
	Ground.drop()
	_rng.randomize()
	map = GameData.world_map("kingdom")
	map.enemy_zones = GameData.load_json("res://data/maps/kingdom_foes.json").zones
	size = Vector2(map.size[0], map.size[1])
	village = Rect2(map.city[0], map.city[1], map.city[2], map.city[3])
	_safe = village
	home_spot = Vector2(village.position.x + 70.0, map.gates.side[0][1] + 130.0)  # inside the west gate
	for name: String in map.sprites:
		_held.append(KingdomThings.texture_of(name, map.sprites[name]))
	var ground := KingdomGround.new()
	ground.name = "Ground"
	ground.z_index = -10
	add_child(ground)
	ground.build(map)
	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	add_child(entities)
	fx_layer = Node2D.new()
	fx_layer.name = "Effects"
	fx_layer.z_index = 10
	add_child(fx_layer)
	entities.add_child(BorderSpot.new(way_out().at, "Greenfield"))
	_build_collision()
	Portal.build(self)
	things = KingdomThings.new()
	things.name = "Things"
	things.build(self)
	add_child(things)
	add_child(WheatFields.create(self))
	add_child(Birds.create(self))
	gates = VillageGates.new()
	gates.name = "Gates"
	gates.world = self
	add_child(gates)
	_build_player()
	things.bring(Rect2(player.position - Vector2(320, 200), Vector2(640, 360)))
	_build_atmosphere()
	guide = QuestGuide.new()
	guide.name = "Guide"
	guide.world = self
	add_child(guide)
	quests = QuestWorld.new()
	quests.name = "Quests"
	quests.world = self
	hud = GameHud.new()
	hud.world = self
	add_child(hud)
	gates.build(self, [])
	_build_folk()
	foes = KingdomFoes.new()
	foes.name = "Foes"
	foes.world = self
	add_child(foes)
	attack = GateAttack.new()
	attack.name = "GateAttack"
	attack.world = self
	add_child(attack)
	add_child(quests)
	_build_guild()
	AudioManager.play_theme()
	TimeManager.period_changed.connect(_on_period)
	Festival.look(self, true)
	_light_up()
	_update_area(true)
	QuestManager.quest_completed.connect(func(_id: StringName) -> void:
		for n in folk:
			n.move_house()
		Renown.look.call_deferred(hud)
		GuildRank.look.call_deferred(hud))
	Renown.look.call_deferred(hud)
	GuildRank.look.call_deferred(hud)
	if not _locked_in().is_empty():
		_wake_in(_locked_in())
	if not EventManager.get_flag(&"seen_valedorn"):
		EventManager.set_flag(&"seen_valedorn")
		hud.narrate("The Kingdom of Valedorn", [
			{"title": "Beyond the Watchtowers", "text": "The hills open, and there is more land than you have ever seen: wheat to the horizon, a white mountain behind it, and far off the towers of a city."},
			{"title": "The City and Its Lands", "text": "The king's road runs east to Valedorn. Around the city lie the Royal Fields, the Scorchlands, Ironridge, Shadowfen and the Forgotten Crownlands. Open the map to see where you are."},
		], [["Begin", hud.close_dialogue]])
	else:
		hud.show_area("Welcome back, %s" % GameManager.character.get("name", "traveller"), current_area)


func _build_folk() -> void:
	var days: Dictionary = GameData.load_json(Citizen.DAYS)
	for p: Array in days.parts:
		_parts.append(Rect2(p[0], p[1], p[2], p[3]))
	for key: String in days.doors:
		_doors[key] = Vector2(days.doors[key][0], days.doors[key][1])
	_grids[0] = _make_paths(_parts[0])
	for id: String in days.people:
		folk.append(Citizen.living(id, self))
	for n in folk:
		entities.add_child(n)
	_build_interiors()
	_see_folk()


## The shops, the guild and the castle.
func _build_interiors() -> void:
	rooms = Interiors.new()
	rooms.name = "Interiors"
	add_child(rooms)
	rooms.build(self, CityRooms.ROOMS)
	for key: String in _doors:
		entities.add_child(HouseDoor.create(key, rooms.title("own_1" if key == "own" else key), _doors[key]))
	for key: String in CityRooms.ROOMS:
		for spot: Array in CityRooms.ROOMS[key].get("spots", []):
			var whose: String = Shop.CITY[spot[0]].keeper if Shop.CITY.has(spot[0]) else ""
			entities.add_child(RoomSpot.create(spot[0], rooms.room(key).position + spot[1], citizen(whose).display_name() if whose != "" else ""))


## The house looks different now, and so does the room if the hero stands in it.
func rebuild_house() -> void:
	things.renew(OwnHouse.PICTURE)
	if indoors.begins_with("own_"):
		await _step(true, func() -> void:
			indoors = OwnHouse.room()
			rooms.show_room(indoors)
			_place_player(rooms.entrance(indoors) + Vector2(0, -40)))


func _came_in(key: String) -> void:
	get_tree().call_group("trophies", "show_trophies")
	for k: String in rooms.together(key):
		_receive(k)


## Whoever is at home takes their place.
func _receive(key: String) -> void:
	var def: Dictionary = CityRooms.ROOMS[key]
	var corner := rooms.room(key).position
	var folks: Dictionary = def.get("folk", {})
	for id: String in folks:
		var n := citizen(id)
		if _lives_in(n, key) and (n.def.has("service") or key == "guild" or n.is_in(_door_spot)):
			n.be_there(key, corner + folks[id][0], folks[id][1])
			_hosts.append(n)
	var places: Array = def.get("guests", [])
	var seated := 0
	for n in folk:
		if seated >= places.size():
			break
		if n.room == key and n not in _hosts:
			var at: Array = places[seated]
			seated += 1
			n.be_there(key, corner + at[0], at[1])
			_hosts.append(n)


## Some have a place of their own now: a cell, or a table in the tavern.
func _lives_in(n: Citizen, key: String) -> bool:
	return n.def.house == key or not CityRooms.ROOMS.has(n.def.house)


## The room somebody will be in, once one is inside; "" while they are out and about.
func room_of(n: Npc) -> String:
	if n.room == "":
		return ""
	for key: String in CityRooms.ROOMS:
		if CityRooms.ROOMS[key].get("folk", {}).has(n.npc_id) and _lives_in(n, key):
			return key
	return n.room if CityRooms.ROOMS.has(n.room) else ""


# --- quests that begin somewhere else ----------------------------------------------
func begin_quest(def: Dictionary) -> void:
	if not def.has("start_in"):
		return
	var late := 22 * 60 - TimeManager.minute_of_day
	if late > 0:
		TimeManager.advance(late)
	_wake_in(def.start_in)


func _wake_in(there: Dictionary) -> void:
	_went_out()
	indoors = there.room
	rooms.show_room(there.room)
	_door_spot = _doors[rooms.building(there.room)]
	_place_player(rooms.room(there.room).position + Vector2(there.at[0], there.at[1]))
	_came_in(there.room)


## Locked in, until the goal that opens the door is met.
func _locked_in() -> Dictionary:
	for id in QuestManager.ids_in_state(QuestManager.State.ACTIVE):
		var there: Dictionary = QuestManager.definition(id).get("start_in", {})
		if not there.is_empty() and not QuestManager.is_met(id, int(there.until)):
			return there
	return {}


func _shut_in() -> bool:
	if _locked_in().is_empty():
		return false
	player.position.y -= 10.0
	if Time.get_ticks_msec() > _told_shut:
		_told_shut = Time.get_ticks_msec() + 4000
		hud.toast("The door is locked. Somebody here may know a way.")
	return true


func pass_to(key: String, fade := true) -> void:
	if not _shut_in():
		await super(key, fade)


func leave(fade := true) -> void:
	if not _shut_in():
		await super(fade)


func _went_out() -> void:
	for n in _hosts:
		n.be_gone()
	_hosts.clear()


func citizen(id: String) -> Citizen:
	for n in folk:
		if n.npc_id == id:
			return n
	return null


func door_at(key: String) -> Vector2:
	return _doors[key]


## Whether these two can walk to each other: everyone finds their way in one piece of the map.
func same_part(a: Citizen, b: Citizen) -> bool:
	return a.def.part == b.def.part or _parts[int(a.def.part)].has_point(b.position)


## Runs before any of them moves.
func _physics_process(delta: float) -> void:
	_see_folk()
	if Contracts.is_due():
		var trial := GuildRank.trial() > 0 and not QuestManager.contracts.has(Contracts._trial_id())
		var morning: bool = QuestManager.contract_day / 2 != TimeManager.day
		Contracts.renew()
		if trial or morning:
			hud.show_area("The Adventurers Guild", "New quests hang on its board." if not trial else "The trial for %s hangs on its board." % GuildRank.RANKS[GuildRank.trial()][0], "valedorn")
	super(delta)


func attack_at() -> Vector2:
	return attack.place()


## Whether somebody at `at` is near enough to the hero to be drawn, or soon.
func is_about(at: Vector2) -> bool:
	var off: Vector2 = (at - player.position).abs()
	return off.x < ABOUT.x and off.y < ABOUT.y


## Whether one can walk from here to there.
func in_one_part(a: Vector2, b: Vector2) -> bool:
	return _parts.any(func(p: Rect2) -> bool: return p.has_point(a) and p.has_point(b))


func _see_folk() -> void:
	awake.clear()
	for n in folk:
		n.is_near = indoors == "" and is_about(n.position)
		if n.is_near:
			awake.append(n)


## A way on foot, in whichever part of the map holds both ends.
func route(from: Vector2, to: Vector2, standing := []) -> Array[Vector2]:
	for i in _parts.size():
		if _parts[i].has_point(from) and _parts[i].has_point(to):
			if not _grids.has(i):
				_grids[i] = _make_paths(_parts[i])
			_paths = _grids[i]
			return super(from, to, standing)
	var straight: Array[Vector2] = [to]
	return straight


## The map's edge. All the rest comes with the squares it stands in; the grid of
## what is shut is read whole, for finding a way.
func _build_collision() -> void:
	_gw = int(size.x / CELL)
	_gh = int(size.y / CELL)
	_blocked = FileAccess.get_file_as_bytes(KingdomGround.ROOT + "walk.dat").decompress(_gw * _gh, FileAccess.COMPRESSION_DEFLATE)
	var t := 64.0
	for r in [Rect2(-t, -t, size.x + 2 * t, t), Rect2(-t, size.y, size.x + 2 * t, t), Rect2(-t, 0, t, size.y), Rect2(size.x, 0, t, size.y)]:
		var body := StaticBody2D.new()
		body.collision_layer = Combat.LAYER_WORLD
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = r.size
		shape.shape = box
		shape.position = r.get_center()
		body.add_child(shape)
		add_child(body)
	var ward := StaticBody2D.new()  # no monster ever comes into the city
	ward.collision_layer = Combat.LAYER_WARD
	ward.collision_mask = 0
	var all := CollisionShape2D.new()
	var city := RectangleShape2D.new()
	city.size = village.size
	all.shape = city
	all.position = village.get_center()
	ward.add_child(all)
	add_child(ward)


## Monsters only move near the hero, so only the squares around them are laid out.
func trail(from: Vector2, to: Vector2, broad: bool) -> PackedVector2Array:
	_trail_frame = Engine.get_physics_frames()
	var here := Vector2i(player.position / CELL)
	if maxi(absi(here.x - _trail_at.x), absi(here.y - _trail_at.y)) > 12:
		_near_trails = [null, null]
		_trail_at = here
	for which in [1, 0] if broad else [0]:
		if _near_trails[which] == null:
			_near_trails[which] = _trails_around(which == 1)
		var grid: AStarGrid2D = _near_trails[which]
		if not grid.region.has_point(Vector2i(from / CELL)) or not grid.region.has_point(Vector2i(to / CELL)):
			continue
		var points: PackedVector2Array = grid.get_point_path(_free_cell(grid, from), _free_cell(grid, to))
		if not points.is_empty():
			return points
	return PackedVector2Array()


func _trails_around(broad: bool) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(_trail_at - Vector2i(REACH, REACH), Vector2i(REACH, REACH) * 2).intersection(Rect2i(0, 0, _gw, _gh))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(grid.region.position.y, grid.region.end.y):
		var row := y * _gw
		var x := _blocked.find(1, row + grid.region.position.x) - row
		while x >= 0 and x < grid.region.end.x:
			if broad:
				grid.fill_solid_region(Rect2i(x - 1, y - 1, 3, 3).intersection(grid.region))
			else:
				grid.set_point_solid(Vector2i(x, y))
			x = _blocked.find(1, row + x + 1) - row
	grid.fill_solid_region(Rect2i(Vector2i(village.position / CELL), Vector2i(village.size / CELL)).intersection(grid.region))
	return grid


func way_out() -> Dictionary:
	return {"at": Vector2(34.0, map.west), "to": "greenfield"}


func _road_end() -> Vector2:
	return Vector2(110.0, map.west)


func _place_player(at: Vector2) -> void:
	if indoors == "":
		things.bring(Rect2(at - Vector2(320, 200), Vector2(640, 360)))
	super(at)


const IN_THE_CITY := ["Valedorn", "Market Square", "Valedorn Castle"]
const REGIONS := {"Royal Fields": "fields", "The Scorchlands": "scorchlands", "Ironridge": "ironridge", "Shadowfen": "shadowfen", "Forgotten Crownlands": "crownlands"}


## The city and its houses are Valedorn, outside it is the land one stands on.
func region() -> String:
	if indoors != "" or area_at(player.position) in IN_THE_CITY:
		return "valedorn"
	return REGIONS[_land_at(player.position)]


func area_at(p: Vector2) -> String:
	if indoors != "":
		return rooms.title(indoors)
	for a: Dictionary in map.areas:
		if Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3]).has_point(p):
			return a.name
	return _land_at(p)


func _land_at(p: Vector2) -> String:
	var row: String = map.land[clampi(int(p.y / 64.0), 0, map.land.size() - 1)]
	return map.lands[int(row[clampi(int(p.x / 64.0), 0, row.length() - 1)])]


func _exit_tree() -> void:
	super()
	KingdomGround.drop()
