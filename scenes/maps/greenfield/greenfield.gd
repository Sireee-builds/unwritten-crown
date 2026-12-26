extends Node2D
## Greenfield: Ashbrook village, its fields, the river, the grasslands and
## the forest, as one scrolling map. Everything is built from
## data/maps/greenfield.json (written by tools/gen_world.py):
##   Ground     the painted ground in 1024 px chunks
##   Entities   a Y-sorted layer: props, NPCs, gathering spots, enemies, player
##   Collision  static shapes for props, water and the map's edge
## The HUD lives on its own CanvasLayer (scripts/ui/game_hud.gd).

const ROOT := "res://assets/environments/greenfield/"
const CELL := 16
const INTERACT_RANGE := 44.0
const ZOOM := 2.0
## Door position of each building, from the middle of its base.
const DOORS := {"cottage": 0, "lodge": -2, "hall": 0, "house_tile": 0, "house_stone": -3, "farmhouse": 0, "shop": -2, "forge": -34}
## Torches and candles painted on things out in the wild.
const FLAMES := {"camp_gate": [Vector2(-53, -66), Vector2(53, -66)], "camp_great_hut": [Vector2(-80, -78), Vector2(80, -78)],
	"altar": [Vector2(0, -32)], "shrine": [Vector2(-6, -26)], "graves": [Vector2(24, -10)]}
## The colour of the light through the day: [minute, colour, how dark it is 0..1].
const SKY := [
	[0, Color(0.150, 0.185, 0.360), 1.0],
	[270, Color(0.150, 0.185, 0.360), 1.0],
	[330, Color(0.38, 0.36, 0.52), 0.7],
	[375, Color(0.86, 0.72, 0.68), 0.15],
	[450, Color(1.0, 0.95, 0.87), 0.0],
	[600, Color(1.0, 1.0, 1.0), 0.0],
	[990, Color(1.0, 1.0, 1.0), 0.0],
	[1110, Color(1.0, 0.83, 0.66), 0.0],
	[1200, Color(0.72, 0.52, 0.54), 0.35],
	[1275, Color(0.33, 0.32, 0.50), 0.8],
	[1330, Color(0.150, 0.185, 0.360), 1.0],
	[1440, Color(0.150, 0.185, 0.360), 1.0],
]
const LAMP_LIGHT := Color(1.0, 0.70, 0.38)
const MOST_LIGHTS := 14  # one piece of ground can be lit by 16 at the most

var map: Dictionary
var size := Vector2.ZERO
var player: Player
var hud: GameHud
var camera: Camera2D
var collectors: TaxParty
var trader: TradeWagon
var visitors: Visitors
var quests: QuestWorld
var festival: Festival  # on the square now
var guild: GuildLife
var contest: Contest  # the hero takes part in
var guide: QuestGuide  # walks the hero to a quest
var gates: VillageGates  # the doors in the wall, shut at night
var village := Rect2()  # inside the wall
var _gatehouses: Array[Sprite2D] = []
const SOLID_SQUARE := 192.0
const AWAKE := 700.0  # creatures farther from the hero than this stand still
var _solids: Dictionary = {}  # Vector3i(square x, square y, layer) -> StaticBody2D
var _was: Dictionary = {}  # where everyone near stood one physics step ago
var entities: Node2D
var fx_layer: Node2D
var current_area := ""
var current_interactable: Node = null
var home_spot := Vector2.ZERO
var rooms: Interiors
var indoors := ""  # the room the player is in, "" outside
var _door_spot := Vector2.ZERO  # where they came in from
var _moving := false
var _gliding: Tween  # the camera, from one room to the next
var _asked := true  # at the end of the road; not again before the hero has gone from there

var _blocked := PackedByteArray()
var _gw := 0
var _paths: AStarGrid2D  # made when someone first needs a way
var _trails: Array[AStarGrid2D] = []  # the same for beasts, over the whole map: slim ones, broad ones
var _trail_frame := -1  # one beast plans its way in a frame, the others wait their turn
var _gh := 0
var _road_in: Array[Vector2] = []
var _in_the_way: Array[Vector2i] = []
var _tall: Dictionary = {}  # bucket -> Array of [sprite, rect, base_y]
var _faded: Array = []
var _lights: Array[PointLight2D] = []
var _lantern: PointLight2D  # the hero's own small light
var _lit: Array[Sprite2D] = []  # window light of every house
var _dark := 0.0
var _glow_tex: GradientTexture2D
var _tint: CanvasModulate
var _particles: CPUParticles2D
var _area_timer := 0.0
var _fade_timer := 0.0
var _rng := RandomNumberGenerator.new()
var _safe := Rect2()
var _trauma := 0.0
var _shake_time := 0.0
var _stop_until := 0  # real time, microseconds


func _ready() -> void:
	_rng.randomize()
	map = GameData.world_map()
	size = Vector2(map.size[0], map.size[1])
	_safe = Rect2(map.safe_zone[0], map.safe_zone[1], map.safe_zone[2], map.safe_zone[3])
	var sides: Array = map.gates.side
	var fronts: Array = map.gates.front
	village = Rect2(sides[0][0], fronts[0][1], sides[1][0] - sides[0][0], fronts[1][1] - fronts[0][1])
	_build_ground()
	entities = Node2D.new()
	entities.name = "Entities"
	entities.y_sort_enabled = true
	add_child(entities)
	fx_layer = Node2D.new()
	fx_layer.name = "Effects"
	fx_layer.z_index = 10
	add_child(fx_layer)
	entities.add_child(BorderSpot.new(Vector2(size.x - 34.0, map.border[1]), "Valedorn"))
	_build_collision()
	Portal.build(self)
	_build_trails()
	_build_props()
	_build_interiors()
	gates = VillageGates.new()
	gates.name = "Gates"
	gates.world = self
	add_child(gates)
	Ambience.build(self)
	add_child(WheatFields.create(self))
	add_child(Birds.create(self))
	_build_people()
	_build_enemies()
	_build_player()
	collectors = TaxParty.new()
	collectors.world = self
	add_child(collectors)
	trader = TradeWagon.new()
	trader.world = self
	add_child(trader)
	visitors = Visitors.new()
	visitors.world = self
	add_child(visitors)
	_build_atmosphere()
	guide = QuestGuide.new()
	guide.name = "Guide"
	guide.world = self
	add_child(guide)
	hud = GameHud.new()
	hud.world = self
	add_child(hud)
	gates.build(self, _gatehouses)
	quests = QuestWorld.new()
	quests.name = "Quests"
	quests.world = self
	add_child(quests)
	_build_guild()
	AudioManager.play_theme()
	TimeManager.period_changed.connect(_on_period)
	Festival.look(self, true)
	_light_up()
	_update_area(true)
	if not EventManager.get_flag(&"prologue_intro_seen"):
		EventManager.set_flag(&"prologue_intro_seen")
		if TestHero.on():
			hud.ask_test_path()
		else:
			hud.narrate("Prologue", _intro_pages(), [["Teach me", hud.start_tutorial], ["I know how to play", hud.close_dialogue]])
	else:
		hud.show_area("Welcome back, %s" % GameManager.character.get("name", "traveller"), current_area)


func map_id() -> String:
	return "greenfield"


func _intro_pages() -> Array:
	var ch := GameManager.character
	var cls: String = GameData.get_class_data(str(ch.get("class", ""))).get("name", "")
	var pages := [
		{"title": "Dawn over Ashbrook", "text": "Smoke curls from the chimney of the small cottage your family calls home."},
		{"title": "A Humble Beginning", "text": "Your family has little: a vegetable patch, a few coins and each other.\nYour mother never speaks of the years before Ashbrook.\nYou have a %s's training, and the will to change that." % cls.to_lower()},
		{"title": "The First Steps", "text": "Your mother is waiting by the door. The village hunter, the farmer and the elder may have work for you too.\nLook for the gold marks over their heads."},
		{"title": "Is This Your First Time Here?", "text": "A short lesson can show you how to walk, how to fight and how to take on a quest.\nYou learn it by doing it, one small thing after the other, and you can stop at any time."},
	]
	for i in pages.size():  # read aloud; the second page names the class
		if i != 1 or ch.get("class", "") == "mage":
			pages[i].voice = "lesson_story_%d" % (i + 1)
	return pages


# --- building ------------------------------------------------------------------
func _build_ground() -> void:
	var ground := Ground.new()
	ground.name = "Ground"
	ground.z_index = -10
	add_child(ground)
	ground.build(map)
	for d in map.get("decals", []):  # flat things: bridge, crops, lilies, stones
		var s := Sprite2D.new()
		s.texture = load(ROOT + "props/%s.png" % d[0])
		s.centered = false
		s.position = Vector2(d[1] - d[3] / 2.0, d[2] - d[4])
		Hd.fit(s)
		s.scale = Vector2(d[3], d[4]) / s.texture.get_size()
		ground.add_child(s)


func _build_collision() -> void:
	_gw = int(ceil(size.x / CELL))
	_gh = int(ceil(size.y / CELL))
	_blocked.resize(_gw * _gh)
	_blocked.fill(0)
	var solid := Combat.LAYER_WORLD
	var water := Combat.LAYER_WATER
	for r in map.water:
		_add_rect(water, Rect2(r[0], r[1], r[2], r[3]))
	for r in map.bridge_rails + map.walls:
		_add_rect(solid, Rect2(r[0], r[1], r[2], r[3]))
	var wards := StaticBody2D.new()  # the open gates let everyone through but monsters
	wards.name = "Wards"
	wards.collision_layer = Combat.LAYER_WARD
	wards.collision_mask = 0
	add_child(wards)
	for r in map.wards:
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(r[2], r[3])
		shape.shape = rect
		shape.position = Vector2(r[0], r[1]) + rect.size / 2.0
		wards.add_child(shape)
	var t := 64.0  # the map's edge
	for r in [Rect2(-t, -t, size.x + 2 * t, t), Rect2(-t, size.y, size.x + 2 * t, t),
			Rect2(-t, 0, t, size.y), Rect2(size.x, 0, t, size.y)]:
		_add_rect(solid, r)
	for p in map.props:
		if not p.has("c"):
			continue
		var c: Array = p.c
		var base := Vector2(p.x, p.y)
		if c[0] == "rect":
			_add_rect(solid, Rect2(base + Vector2(c[1], c[2]), Vector2(c[3], c[4])))
		else:
			_add_circle(solid, base + Vector2(0, c[2]), float(c[1]))


## Solid things are gathered into one body per square of the map. As a single
## body, every step anyone took was tested against the whole map's shapes.
func _solid_near(layer: int, at: Vector2) -> StaticBody2D:
	var key := Vector3i(int(floor(at.x / SOLID_SQUARE)), int(floor(at.y / SOLID_SQUARE)), layer)
	if not _solids.has(key):
		var body := StaticBody2D.new()
		body.collision_layer = layer
		add_child(body)
		_solids[key] = body
	return _solids[key]


func _add_rect(layer: int, r: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center()
	_solid_near(layer, r.get_center()).add_child(shape)
	_mark(r)


func _add_circle(layer: int, at: Vector2, r: float) -> void:
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = r
	shape.shape = circle
	shape.position = at
	_solid_near(layer, at).add_child(shape)
	_mark(Rect2(at - Vector2(r, r), Vector2(r, r) * 2))


func _mark(r: Rect2) -> void:
	var x0 := clampi(int(floor(r.position.x / CELL)), 0, _gw - 1)
	var y0 := clampi(int(floor(r.position.y / CELL)), 0, _gh - 1)
	var x1 := clampi(int(floor(r.end.x / CELL)), 0, _gw - 1)
	var y1 := clampi(int(floor(r.end.y / CELL)), 0, _gh - 1)
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_blocked[y * _gw + x] = 1


func is_walkable(p: Vector2) -> bool:
	if p.x < 40 or p.y < 40 or p.x > size.x - 40 or p.y > size.y - 40:
		return false
	return _blocked[int(p.y / CELL) * _gw + int(p.x / CELL)] == 0


## The front door of the building of this kind that stands at `base`.
func door_of(kind: String, base: Vector2) -> Vector2:
	return base + Vector2(DOORS[kind], 4)


## The squares of this part of the map, and which of them one can walk on.
func _make_paths(part: Rect2) -> AStarGrid2D:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i(part.position / CELL), Vector2i(part.size / CELL))
	grid.cell_size = Vector2(CELL, CELL)
	grid.offset = Vector2(CELL, CELL) / 2.0
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			if _blocked[y * _gw + x] != 0:
				grid.set_point_solid(Vector2i(x, y))
	return grid


## A way on foot between two spots in the village or on the farm, around houses,
## fences and the well. Straight where nothing is in between. `standing` are the
## places of people to walk around as well.
func route(from: Vector2, to: Vector2, standing := []) -> Array[Vector2]:
	if _paths == null:
		_paths = _make_paths(_safe)
	var way: Array[Vector2] = []
	var ends := [_free_cell(_paths, from), _free_cell(_paths, to)]
	var shut := []  # squares somebody stands on, only for this one walk
	for who: Vector2 in standing:
		var c := Vector2i(who / CELL)
		for y in range(-2, 3):
			for x in range(-2, 3):
				var n := c + Vector2i(x, y)
				if _paths.region.has_point(n) and not n in ends and not _paths.is_point_solid(n) and _paths.get_point_position(n).distance_to(who) < Npc.SPACE + 2.0:
					_paths.set_point_solid(n)
					shut.append(n)
	var points := _paths.get_point_path(ends[0], ends[1])
	for n: Vector2i in shut:
		_paths.set_point_solid(n, false)
	if points.is_empty() and not shut.is_empty():  # they fill the whole way: the usual one, and some patience
		return route(from, to)
	var at := from
	for i in range(1, points.size()):
		if not _clear_between(at, points[i]) or standing.any(func(who: Vector2) -> bool:
				return Geometry2D.get_closest_point_to_segment(who, at, points[i]).distance_to(who) < Npc.SPACE):
			at = points[i - 1]
			way.append(at)
	if not points.is_empty() and at != points[-1] and not _clear_between(at, to):
		way.append(points[-1])
	way.append(to)
	return way


## The king's road as one walks it, from the edge of the map to the village: around the
## pond and the crags beside it.
func kings_road() -> Array[Vector2]:
	if _road_in.is_empty():
		var corners: Array = map.kings_road.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))
		corners.reverse()
		for next: Vector2 in corners:
			if _road_in.size() < 2 or _clear_between(_road_in[-1], next):
				_road_in.append(next)
			else:
				_road_in.append_array(guide.way(_road_in[-1], next))
	return _road_in.duplicate()


## Where a gate is under attack now, for the maps; only in the kingdom.
func attack_at() -> Vector2:
	return Vector2.INF


## Something large stands here for a while: people walk around it.
func stand_in_the_way(r: Rect2, yes: bool) -> void:
	route(r.get_center(), r.get_center())  # makes the grid if there is none yet
	for y in range(int(r.position.y / CELL), int(r.end.y / CELL) + 1):
		for x in range(int(r.position.x / CELL), int(r.end.x / CELL) + 1):
			var c := Vector2i(x, y)
			if yes and _blocked[y * _gw + x] == 0:
				_in_the_way.append(c)
				_blocked[y * _gw + x] = 1
				_paths.set_point_solid(c)
			elif not yes and c in _in_the_way:
				_in_the_way.erase(c)
				_blocked[y * _gw + x] = 0
				_paths.set_point_solid(c, false)


## Works out where beasts can go: everywhere but through things and the gates.
func _build_trails() -> void:
	for broad in 2:
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(0, 0, _gw, _gh)
		grid.cell_size = Vector2(CELL, CELL)
		grid.offset = Vector2(CELL, CELL) / 2.0
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		var at := _blocked.find(1)
		while at >= 0:
			var c := Vector2i(at % _gw, at / _gw)
			if broad == 0:
				grid.set_point_solid(c)
			else:
				grid.fill_solid_region(Rect2i(c - Vector2i.ONE, Vector2i(3, 3)))
			at = _blocked.find(1, at + 1)
		for r in map.wards:
			var box := Rect2i(int(r[0] / CELL), int(r[1] / CELL), 0, 0).expand(Vector2i(int((r[0] + r[2]) / CELL), int((r[1] + r[3]) / CELL)))
			box.size += Vector2i.ONE
			grid.fill_solid_region(box)
		_trails.append(grid)


## Is there room for a broad beast here, not only for its feet?
func has_room(at: Vector2) -> bool:
	for y in [-CELL, 0, CELL]:
		for x in [-CELL, 0, CELL]:
			if not is_walkable(at + Vector2(x, y)):
				return false
	return true


## Can another beast plan its way in this frame?
func may_plan() -> bool:
	return _trail_frame != Engine.get_physics_frames()


## The way a beast runs to get to `to`, around whatever is in between.
## Empty when there is none.
func trail(from: Vector2, to: Vector2, broad: bool) -> PackedVector2Array:
	_trail_frame = Engine.get_physics_frames()
	if _trails.is_empty():  # a map without beasts
		return PackedVector2Array()
	for grid in [_trails[1], _trails[0]] if broad else [_trails[0]]:
		var points: PackedVector2Array = grid.get_point_path(_free_cell(grid, from), _free_cell(grid, to))
		if not points.is_empty():
			return points
	return PackedVector2Array()


func _free_cell(grid: AStarGrid2D, p: Vector2) -> Vector2i:
	var c := Vector2i(p / CELL).clamp(grid.region.position, grid.region.end - Vector2i.ONE)
	for ring in 4:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var n := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and grid.region.has_point(n) and not grid.is_point_solid(n):
					return n
	return c


func _clear_between(a: Vector2, b: Vector2) -> bool:
	var side := (b - a).normalized().orthogonal() * 6.0
	for i in int(a.distance_to(b) / 6.0) + 1:
		var p := a.move_toward(b, i * 6.0)
		if not is_walkable(p + side) or not is_walkable(p - side):
			return false
	return true


func in_safe_zone(p: Vector2) -> bool:
	return _safe.has_point(p)


func random_point_in(r: Rect2) -> Vector2:
	for i in 40:
		var p := Vector2(_rng.randf_range(r.position.x, r.end.x), _rng.randf_range(r.position.y, r.end.y))
		if is_walkable(p) and not in_safe_zone(p) and is_walkable(p + Vector2(12, 0)) and is_walkable(p - Vector2(12, 0)):
			return p
	return r.get_center()


func _build_props() -> void:
	var textures := {}
	for p in map.props:
		var name: String = p.s
		if not textures.has(name):
			textures[name] = load(ROOT + "props/%s.png" % name)
		var spec: Dictionary = map.sprites[name]
		var s := Sprite2D.new()
		s.texture = textures[name]
		s.centered = false
		s.offset = Vector2(-spec.ox, -spec.oy) * Hd.PX
		s.position = Vector2(p.x, p.y)
		Hd.fit(s)
		entities.add_child(s)
		HouseLife.bring(s, name, get_child_count() + int(p.x), glow_texture())
		if spec.tall:
			var rect := Rect2(s.position - Vector2(spec.ox, spec.oy), Vector2(spec.w, spec.h))
			cover(s, rect.grow(-4))
		if name == "lamp":
			_add_lamp(s.position + Vector2(0, -50))
		elif name == "campfire" or name == "furnace":
			_add_lamp(s.position + Vector2(0, -12), 1.15, 0.85)
		elif DOORS.has(name):
			_add_windows(s, name)
			_add_lamp(s.position + Vector2(0, -float(spec.h) * 0.2), 1.1, 0.38)
		elif FLAMES.has(name):
			for at: Vector2 in FLAMES[name]:
				_add_lamp(s.position + at, 0.8, 0.9)
		elif name == "wall_gate":  # a lantern on each side of the way through
			_gatehouses.append(s)
			_add_windows(s, name)
			for side in [-42.0, 42.0]:
				_add_lamp(s.position + Vector2(side, -52), 0.95, 0.95)
		if DOORS.has(name):
			var door_at := Vector2(p.x + DOORS[name], p.y + 4)
			entities.add_child(HouseDoor.create(name, Interiors.ROOMS[name].title.to_lower().replace("tansy", "Tansy"), door_at))
			if p.get("id", "") == "home":
				home_spot = Vector2(p.x - 2, p.y + 18)


## `s` turns see-through while the player is behind it.
func cover(s: Node2D, rect: Rect2) -> void:
	var key := _bucket(s.position)
	if not _tall.has(key):
		_tall[key] = []
	_tall[key].append([s, rect, s.position.y])


## The trees of this part of the map, as `cover` keeps them.
func trees_near(part: Vector2i) -> Array:
	return _tall.get(part, []).filter(func(entry: Array) -> bool:
		if not is_instance_valid(entry[0]) or not entry[0] is Sprite2D or entry[0].texture == null:
			return false
		var name: String = entry[0].texture.resource_path.get_file()
		return name.contains("oak") or name.contains("pine") or name.contains("tree") or name.contains("birch"))


## Nothing in this part of the map is there any longer.
func uncover(part: Rect2) -> void:
	for y in range(int(part.position.y / 256.0), int(ceil(part.end.y / 256.0))):
		for x in range(int(part.position.x / 256.0), int(ceil(part.end.x / 256.0))):
			var kept: Array = _tall.get(Vector2i(x, y), []).filter(func(entry: Array) -> bool: return is_instance_valid(entry[0]) and entry[0].has_meta("stays"))
			_tall.erase(Vector2i(x, y))
			if not kept.is_empty():  # the doors of the city gates
				_tall[Vector2i(x, y)] = kept
	_faded = _faded.filter(func(s: Variant) -> bool: return is_instance_valid(s) and not s.is_queued_for_deletion())


func _build_interiors() -> void:
	rooms = Interiors.new()
	rooms.name = "Interiors"
	add_child(rooms)
	rooms.build(self)
	entities.add_child(RoomSpot.create("rest", rooms.room("cottage").position + Vector2(84, 176)))
	entities.add_child(RoomSpot.create("shop", rooms.room("shop").position + Vector2(224, 188), "Tansy"))
	entities.add_child(RoomSpot.create("smith", rooms.room("forge").position + Vector2(340, 168), "Brannoc"))


## Goes through a front door; `from` is the doorstep to come back out to.
func enter(key: String, from: Vector2, fade := true) -> void:
	if _moving or indoors != "":
		return
	await _step(fade, func() -> void:
		indoors = key
		rooms.show_room(key)
		_door_spot = from
		_place_player(rooms.entrance(key))
		_came_in(key))


## From one room of a building to the next.
func pass_to(key: String, fade := true) -> void:
	if _moving or indoors == "":
		return
	if rooms.joined(indoors, key):
		await _walk_on(key)
		return
	await _step(fade, func() -> void:
		var from := indoors
		_went_out()
		indoors = key
		rooms.show_room(key)
		_place_player(rooms.entrance(key, from))
		_came_in(key))


## Into the room next to this one, which was in sight already: only the camera moves over.
func _walk_on(key: String) -> void:
	var from := indoors
	indoors = key
	_glide(rooms.frame(key))
	_update_area(false)
	if not rooms.through_door(from, key):
		return
	_moving = true  # under the wall between them
	player.velocity = Vector2.ZERO
	player.visible = false
	var t := create_tween()
	t.tween_property(player, "position", rooms.entrance(key, from), 0.4)
	await t.finished
	player.visible = true
	_moving = false


func _glide(box: Rect2) -> void:
	if _gliding != null:
		_gliding.kill()
	var from := Rect2(camera.limit_left, camera.limit_top, camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)
	_gliding = create_tween()
	_gliding.tween_method(_keep_camera_in, from, box, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _keep_camera_in(box: Rect2) -> void:
	camera.limit_left = int(box.position.x)
	camera.limit_top = int(box.position.y)
	camera.limit_right = int(box.end.x)
	camera.limit_bottom = int(box.end.y)


## For whoever is to be there (the kingdom).
func _came_in(_key: String) -> void:
	pass


func _went_out() -> void:
	pass


func leave(fade := true) -> void:
	if _moving or indoors == "":
		return
	await _step(fade, func() -> void:
		_went_out()
		indoors = ""
		rooms.show_room("")
		_place_player(_door_spot + Vector2(0, 8)))


func _step(fade: bool, move: Callable) -> void:
	_moving = true
	if fade:
		AudioManager.play_sfx(&"ui_confirm")
		await SceneManager.fade_out(0.2)
	move.call()
	if fade:
		await SceneManager.fade_in(0.25)
	_moving = false


func _place_player(at: Vector2) -> void:
	player.position = at
	player.velocity = Vector2.ZERO
	if _gliding != null:
		_gliding.kill()
	_frame_view()
	camera.position = at + Vector2(0, -16)
	camera.reset_smoothing()
	_particles.visible = indoors == ""
	_light_up()
	_update_area(false)


## Outside the camera keeps to the map, in a house to its room.
func _frame_view() -> void:
	camera.zoom = Vector2.ONE * (ZOOM if indoors == "" else rooms.zoom(indoors))
	_keep_camera_in(Rect2(Vector2.ZERO, size) if indoors == "" else rooms.frame(indoors))


## The player's spot on the map: the doorstep while they are indoors.
func map_position() -> Vector2:
	return _door_spot if indoors != "" else player.position


func _bucket(p: Vector2) -> Vector2i:
	return Vector2i(int(p.x / 256.0), int(p.y / 256.0))


## A round light, bright in the middle.
func glow_texture() -> GradientTexture2D:
	if _glow_tex == null:
		var g := Gradient.new()  # bright in the middle, then a long soft edge
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.22, Color(1, 1, 1, 0.62))
		g.add_point(0.5, Color(1, 1, 1, 0.24))
		g.add_point(0.76, Color(1, 1, 1, 0.06))
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 256
		_glow_tex.height = 256
	return _glow_tex


## A warm pool of light, seen only after dark. `reach` 1 is a street lamp.
func _add_lamp(at: Vector2, reach := 1.0, power := 1.0) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = glow_texture()
	light.texture_scale = 1.35 * reach
	light.color = LAMP_LIGHT
	light.position = at
	light.enabled = false
	light.set_meta("power", power)
	add_child(light)
	_lights.append(light)
	return light


## The house's lit panes, over the house itself so that they fade with it.
func _add_windows(house: Sprite2D, name: String) -> void:
	var path := ROOT + "props/lit_%s.png" % name
	if not ResourceLoader.exists(path):
		return
	var panes := Sprite2D.new()
	panes.texture = load(path)
	panes.centered = false
	panes.offset = house.offset
	panes.texture_filter = house.texture_filter
	var bright := CanvasItemMaterial.new()
	bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED  # the night does not dim it
	panes.material = bright
	panes.modulate.a = 0.0
	house.add_child(panes)
	_lit.append(panes)


func _build_people() -> void:
	for id in map.npcs:
		if GameData.npc(id).is_empty():
			continue
		var n := Npc.create(id, Vector2(map.npcs[id][0], map.npcs[id][1]))
		n.world = self
		entities.add_child(n)
	for c in map.get("chests", []):
		entities.add_child(Chest.create(c.id, Vector2(c.x, c.y), map.sprites))
	for g in map.gather:
		var node := GatherNode.create(g.kind, Vector2(g.x, g.y), map.sprites)
		entities.add_child(node)


## The adventurers of the guild: in Ashbrook only those whom the hero has hired.
func _build_guild() -> void:
	guild = GuildLife.new()
	guild.name = "GuildLife"
	guild.world = self
	add_child(guild)


func _build_enemies() -> void:
	for z in map.enemy_zones:
		var flag: String = GameData.enemy(z.enemy).get("flag", "")
		if flag != "":  # a boss: one, in the middle, until it falls
			if not EventManager.get_flag(StringName(flag)):
				var centre := Rect2(z.rect[0], z.rect[1], z.rect[2], z.rect[3]).get_center()
				spawn_enemy(z.enemy, int(z.level[0]), centre, Rect2(z.rect[0], z.rect[1], z.rect[2], z.rect[3]))
			continue
		var rect := Rect2(z.rect[0], z.rect[1], z.rect[2], z.rect[3])
		for i in int(z.count):
			var at := random_point_in(rect)
			if in_safe_zone(at):
				continue
			var lvl := _rng.randi_range(int(z.level[0]), int(z.level[1]))
			spawn_enemy(z.enemy, lvl, at, rect)


## `special` dresses it as a stronger one of its kind (see Enemy.dress).
func spawn_enemy(id: String, level: int, at: Vector2, area: Rect2, special := {}) -> Enemy:
	var kind := GameData.enemy(id)
	var e: Enemy
	if kind.has("moves"):  # those of the kingdom
		e = GreatFoe.new() if kind.has("pattern") else Foe.new()
	else:
		e = Boss.new() if kind.has("pattern") else Enemy.new()
	e.setup(id, level, at, area)
	if not special.is_empty():
		e.dress(special)
	e.world = self
	e.killed.connect(on_enemy_killed)
	entities.add_child(e)
	return e


func _build_player() -> void:
	player = Player.new()
	player.world = self
	var start := Vector2(map.player_start[0], map.player_start[1])
	if GameManager.character.get("came_by_road", false):
		start = _road_end()
	GameManager.character.erase("came_by_road")
	var ch := GameManager.character
	var portal := str(ch.get("came_by_portal", ""))
	ch.erase("came_by_portal")
	if Portal.places().get(portal, {}).get("map", "") == map_id():
		start = Portal.front(portal)
		_step_out.call_deferred(portal)
	var saved: Array = ch.get("position", [])
	if ch.get("map", "greenfield") == map_id() and saved.size() == 2 and is_walkable(Vector2(saved[0], saved[1])):
		start = Vector2(saved[0], saved[1])
	if home_spot == Vector2.ZERO:
		home_spot = start
	_asked = start.distance_to(way_out().at) < 28.0
	player.position = start
	player.died.connect(_on_player_died)
	entities.add_child(player)
	camera = Camera2D.new()
	camera.zoom = Vector2(ZOOM, ZOOM)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(size.x)
	camera.limit_bottom = int(size.y)
	camera.position = start + Vector2(0, -16)
	add_child(camera)
	camera.make_current()
	get_viewport().size_changed.connect(func() -> void:
		if indoors != "":
			_frame_view())
	camera.reset_smoothing()


## Where one stands after coming from the other map.
func _road_end() -> Vector2:
	return Vector2(size.x - 110.0, map.border[1])


func _build_atmosphere() -> void:
	_lantern = _add_lamp(player.position, 1.05, 0.42)
	_tint = CanvasModulate.new()
	add_child(_tint)
	_particles = CPUParticles2D.new()
	_particles.texture = load("res://assets/fx/dot.png")
	_particles.amount = 16
	_particles.lifetime = 7.0
	_particles.preprocess = 7.0
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.emission_rect_extents = Vector2(360, 220)
	_particles.direction = Vector2(1, -0.3)
	_particles.spread = 40.0
	_particles.gravity = Vector2.ZERO
	_particles.initial_velocity_min = 4.0
	_particles.initial_velocity_max = 12.0
	_particles.scale_amount_min = 0.25
	_particles.scale_amount_max = 0.5
	_particles.z_index = 9
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 0.45))
	ramp.add_point(0.7, Color(1, 1, 1, 0.45))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	_particles.color_ramp = ramp
	_particles.local_coords = false
	camera.add_child(_particles)


func _on_period(period: TimeManager.Period) -> void:
	if indoors == "" and period == TimeManager.Period.NIGHT:
		hud.show_area("Night falls", "Lamps are lit in %s." % ("Ashbrook" if map_id() == "greenfield" else "Valedorn"))


## Colours the world for the time of day, and lights the lamps after dark.
func _light_up() -> void:
	if indoors != "":  # lamp and hearth light, whatever the hour
		_tint.color = Color(0.96, 0.9, 0.84)
		_dark = 0.0
	else:
		var now := TimeManager.exact_minute()
		for i in SKY.size() - 1:
			if now <= SKY[i + 1][0]:
				var t: float = (now - SKY[i][0]) / float(SKY[i + 1][0] - SKY[i][0])
				_tint.color = SKY[i][1].lerp(SKY[i + 1][1], t)
				_dark = lerpf(SKY[i][2], SKY[i + 1][2], t)
				break
	# only lights that reach the screen are on, the nearest first
	var middle := camera.get_screen_center_position()
	var on: Array = []
	for i in _lights.size():
		var l := _lights[i]
		l.enabled = false
		if _dark > 0.02:
			var reach := 128.0 * l.texture_scale
			var off := (l.position - middle).abs()
			if off.x < 330.0 + reach and off.y < 190.0 + reach:
				on.append([l.position.distance_squared_to(middle), i])
	if on.size() > MOST_LIGHTS:
		on.sort()
		on.resize(MOST_LIGHTS)
	for o in on:
		var i: int = o[1]
		var l := _lights[i]
		l.enabled = true
		var flicker := 1.0 if SettingsManager.calm() else 1.0 + 0.05 * sin(_shake_time * 0.21 + i * 1.9) * sin(_shake_time * 0.13 + i)
		l.energy = _dark * float(l.get_meta("power")) * flicker
	for w in _lit:
		w.modulate.a = clampf(_dark * 1.6, 0.0, 1.0)
	_particles.color = Color(1.0, 0.96, 0.82).lerp(Color(1.36, 1.6, 0.88), _dark)


# --- frame ---------------------------------------------------------------------
func _process(delta: float) -> void:
	if player == null:
		return
	player.controls_enabled = not hud.is_modal() and not _moving and not SceneManager.is_dark()
	if indoors != "" and not _moving:
		var on := rooms.way_on(indoors, player.position)
		if on == "out":
			leave()
		elif on != "":
			pass_to(on)
	_feel(delta)
	_draw_smoothly()
	if not _moving:
		TimeManager.flow(delta)
	_lantern.position = player.position + Vector2(0, -14)
	_light_up()
	_area_timer -= delta
	if _area_timer <= 0.0:
		_area_timer = 0.25
		_update_area(false)
		Festival.look(self)
		_at_the_edge()
	_fade_timer -= delta
	if _fade_timer <= 0.0:
		_fade_timer = 0.1
		_fade_tall()
	current_interactable = _find_interactable()


## Whether something at `at` is close enough to matter to the player.
func near(at: Vector2) -> bool:
	return player == null or at.distance_squared_to(player.position) < AWAKE * AWAKE


## Runs before anyone moves, as the parent of them all.
func _physics_process(_delta: float) -> void:
	_was.clear()
	if player == null:
		return
	_was[player] = player.position
	for group in ["enemies", "npcs", "skeletons", "adventurers"]:
		for n in get_tree().get_nodes_in_group(group):
			if near(n.position):
				_was[n] = n.position


## Bodies move 60 times a second, but screens refresh at their own pace. Each
## picture is drawn between the last two steps, and the camera sits exactly on
## the hero, so walking looks even at any frame rate.
func _draw_smoothly() -> void:
	var part := clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
	var pixel := 1.0 / (camera.zoom.x * maxf(0.1, get_viewport().get_final_transform().get_scale().x))
	var hero := player.position
	for n in _was:
		if not is_instance_valid(n):
			continue
		var at: Vector2 = n.position
		if at.distance_to(_was[n]) < 40.0:  # farther is a doorway, not a step
			at = _was[n].lerp(at, part)
		if n == player:
			at = at.snapped(Vector2(pixel, pixel))
			hero = at
		RenderingServer.canvas_item_set_transform(n.get_canvas_item(), Transform2D(n.rotation, n.scale, n.skew, at))
	camera.position = hero + Vector2(0, -16)


## Whose banner tells of things here (assets/ui/banners).
func region() -> String:
	return "greenfield"


func _update_area(initial: bool) -> void:
	var name := area_at(player.position)
	if name == current_area:
		return
	current_area = name
	QuestManager.record("visit", name)
	if name == "The King's Border":
		GameParts.fetch_kingdom()
	if not initial:
		hud.show_area(name)


## The room of a building in which somebody will be found (the kingdom).
func room_of(_n: Npc) -> String:
	return ""


## What happens at once when a quest is taken (the kingdom).
func begin_quest(_def: Dictionary) -> void:
	pass


## Where the king's road leaves the map, and where it goes on.
func way_out() -> Dictionary:
	return {"at": Vector2(size.x - 34.0, map.border[1]), "to": "kingdom"}


## Whoever walks to the end of the road is asked whether to go on.
func _at_the_edge() -> void:
	var there: bool = indoors == "" and player.position.distance_to(way_out().at) < 28.0
	if there and not _asked and not hud.is_modal() and not _moving and not guide.walking():
		hud.ask_to_travel(way_out().to)
	_asked = there


## Leaves for another map. The hero comes in where the road does.
func travel(to: String) -> void:
	if _moving or not SceneManager.MAPS.has(to):
		return
	_moving = true
	GameManager.character["map"] = to
	GameManager.character["position"] = []
	GameManager.character["came_by_road"] = true
	SceneManager.change_scene(SceneManager.world_path())


## Nobody slips away through a portal from a fight, or from people who count on them.
func may_step_through() -> bool:
	if _moving or indoors != "":
		return false
	var why := ""
	if attack_at() != Vector2.INF:
		why = "Not while the gate is under attack."
	elif get_tree().get_nodes_in_group("escorts").any(func(e: Escort) -> bool: return e.on_the_way):
		why = "Not while somebody walks with you."
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.global_position.distance_to(player.position) < 200.0 and not e.state in [Enemy.State.IDLE, Enemy.State.PATROL, Enemy.State.RETURN]:
			why = "Not while something is after you."
	if why != "":
		hud.toast(why)
	return why == ""


## From one portal to another, on this map or the other one, for its price.
func step_through(from: String, to: String) -> void:
	var there: Dictionary = Portal.places().get(to, {})
	if _moving or there.is_empty() or from == to or not Portal.is_awake(to) or not may_step_through() or not InventoryManager.spend_gold(int(there.price)):
		return
	guide.stop()
	_moving = true
	portal(from).flash(true)
	await get_tree().create_timer(0.55).timeout
	_moving = false
	if there.map == map_id():
		_step(true, func() -> void:
			_place_player(Portal.front(to))
			_step_out(to))
		return
	_moving = true
	GameManager.character["map"] = there.map
	GameManager.character["position"] = []
	GameManager.character["came_by_portal"] = to
	SceneManager.change_scene(SceneManager.world_path())


func portal(id: String) -> Portal:
	return entities.get_node_or_null("Portal_" + id)


func _step_out(id: String) -> void:
	portal(id).flash()


## Where the king's road leaves the map: the way to the other one.
class BorderSpot:
	extends Node2D

	var _prompt := ""

	func _init(at: Vector2, prompt: String) -> void:
		position = at
		_prompt = prompt

	func _ready() -> void:
		add_to_group("interactable")

	func interact_position() -> Vector2:
		return global_position

	func interact_prompt() -> String:
		return _prompt

	func can_interact() -> bool:
		return true

	func interact(w: Node) -> void:
		w.hud.ask_to_travel(w.way_out().to)


func area_at(p: Vector2) -> String:
	if indoors != "":
		return rooms.title(indoors)
	for a in map.areas:
		if Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3]).has_point(p):
			return a.name
	return "Greenfield"


## Trees and roofs between the camera and the player turn see-through.
func _fade_tall() -> void:
	for s in _faded:
		if is_instance_valid(s):
			s.modulate.a = 1.0
	_faded.clear()
	var b := _bucket(player.position)
	var probe := player.position + Vector2(0, -16)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			for entry in _tall.get(b + Vector2i(dx, dy), []):
				if entry[1].has_point(probe) and player.position.y < entry[2] - 2.0:
					entry[0].modulate.a = 0.45
					_faded.append(entry[0])


func _find_interactable() -> Node:
	if not player.is_alive():
		return null
	var best: Node = null
	var best_d := INTERACT_RANGE
	for n in get_tree().get_nodes_in_group("interactable"):
		if contest != null and n.get("of") != contest:
			continue  # nobody talks to the hero while they play
		var d: float = n.interact_position().distance_to(player.position)
		if d < best_d and n.can_interact():
			best = n
			best_d = d
	return best


func _unhandled_input(event: InputEvent) -> void:
	if hud.is_modal() or SceneManager.is_dark():
		return
	if event.is_action_pressed("interact") and current_interactable != null:
		get_viewport().set_input_as_handled()
		use_nearest()


## Talks to, opens or enters whatever is close by.
func use_nearest() -> void:
	if current_interactable != null and not hud.is_modal() and not SceneManager.is_dark():
		current_interactable.interact(self)


# --- game feel -----------------------------------------------------------------
## Screen shake that decays; 0.2 is a tap, 0.6 a heavy blow.
func shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


## A very short freeze that sells a heavy hit. Overlapping hits share one.
func hit_stop(seconds := 0.05) -> void:
	if not SettingsManager.get_value("game", "hit_stop") or DisplayServer.get_name() == "headless":
		return
	_stop_until = maxi(_stop_until, Time.get_ticks_usec() + int(seconds * 1000000.0))
	Engine.time_scale = 0.05


func _feel(delta: float) -> void:
	if _stop_until > 0 and Time.get_ticks_usec() >= _stop_until:
		_stop_until = 0
		Engine.time_scale = 1.0
	_shake_time += 0.5
	_trauma = maxf(0.0, _trauma - delta * 2.2)
	var power: float = 0.0 if SettingsManager.calm() else _trauma * _trauma * float(SettingsManager.get_value("game", "screen_shake"))
	camera.offset = Vector2(sin(_shake_time * 1.7), sin(_shake_time * 2.3)) * 9.0 * power


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# --- events --------------------------------------------------------------------
func on_enemy_killed(e: Enemy) -> void:
	if not e.by_player:
		return
	var exp := int(round(e.exp_worth() * (1.0 + Progression.modifier("exp_gain"))))
	var gold := Progression.gold_with_bonus(_rng.randi_range(int(e.data.gold[0]), int(e.data.gold[1])))
	InventoryManager.add_gold(gold)
	var loot: Array = []
	for l in e.data.get("loot", []):
		if _rng.randf() < (maxf(0.85, l.chance) if not QuestManager.wanted("gather", l.item).is_empty() else float(l.chance)):
			loot.append(GameData.item_name(l.item))
			InventoryManager.add_item(StringName(l.item))
			QuestManager.record("gather", l.item)
	var pieces: Array = []
	for id in Loot.roll(e, _rng):
		InventoryManager.add_item(StringName(id))
		if GameData.item(id).type == "gear":
			pieces.append(id)
		else:
			loot.append(GameData.item_name(id))
	AchievementManager.slain(e)
	QuestManager.record("kill", e.id)
	if e.tag != "":
		QuestManager.record("kill", e.tag)
	Fx.text(fx_layer, e.global_position + Vector2(0, -40), "+%d EXP" % exp, Color("c5a36a"))
	Progression.grant_exp(exp)
	hud.toast("%s defeated  ·  +%d gold%s" % [e.data.name, gold, ("  ·  " + ", ".join(loot)) if not loot.is_empty() else ""])
	for id in pieces:
		hud.toast("Found: %s (%s)" % [GameData.item_name(id), GameData.item(id).rarity], ItemWindow.color_of(id))
	if e is Boss:
		AudioManager.play_sfx(&"quest_complete")
		hud.show_area(e.data.fallen[0], e.data.fallen[1], "", "markers/boss")


func _on_player_died() -> void:
	if contest != null and contest.takes_fall():
		return
	AchievementManager.note("fall")
	hud.show_death()
	await get_tree().create_timer(3.0).timeout
	var lost := InventoryManager.gold / 10
	InventoryManager.spend_gold(lost)
	player.position = home_spot
	camera.position = home_spot
	camera.reset_smoothing()
	player.revive()
	TimeManager.advance(60)
	hud.hide_death(lost)


## A Scroll of Return works anywhere outside, unless something is after you.
func can_return() -> bool:
	if _moving or indoors != "":
		hud.toast("Read it outside.")
		return false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.global_position.distance_to(player.position) < 200.0 and not e.state in [Enemy.State.IDLE, Enemy.State.PATROL, Enemy.State.RETURN]:
			hud.toast("Not while something is after you.")
			return false
	return true


func return_home() -> bool:
	hud.close_windows()
	_step(true, func() -> void: _place_player(home_spot))
	return true


## Sitting out the night in front of the gate: the time passes, wounds stay.
func wait_for_morning() -> void:
	TimeManager.sleep()
	if collectors != null:
		collectors.slept()


func rest() -> void:
	TimeManager.sleep()
	if collectors != null:
		collectors.slept()
	player.revive()


func save_to(slot: int) -> bool:
	var at := map_position() + (Vector2(0, 8) if indoors != "" else Vector2.ZERO)
	GameManager.character["position"] = [roundf(at.x), roundf(at.y)]
	GameManager.character["map"] = map_id()
	GameManager.character["location"] = current_area
	return GameManager.save_to_slot(slot)
