extends "res://scenes/maps/greenfield/greenfield.gd"
## The kingdom of Valedorn: the city in the middle and the five lands around it,
## one map without loading in between. It works like Greenfield, but it is four
## times as large, so its ground (KingdomGround) and all that stands on it
## (KingdomThings) are only there around the hero. Written by tools/build_kingdom.py.

const ABOUT := Vector2(560, 360)  # people farther away than this only change their places

var things: KingdomThings
var folk: Array[Citizen] = []  # everyone who lives here
var awake: Array[Citizen] = []  # those near enough to the hero to be seen or met
var _doors := {}  # of the houses one can visit
var _parts: Array[Rect2] = []  # where people find their way, and the squares of each
var _grids := {}
var _held: Array[Texture2D] = []  # so that a tree seen again need not be read again


func map_id() -> String:
	return "kingdom"


func _ready() -> void:
	Ground.drop()
	_rng.randomize()
	map = GameData.world_map("kingdom")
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
	things = KingdomThings.new()
	things.name = "Things"
	things.build(self)
	add_child(things)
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
	add_child(quests)
	AudioManager.play_theme()
	TimeManager.period_changed.connect(_on_period)
	_light_up()
	_update_area(true)
	if not EventManager.get_flag(&"seen_valedorn"):
		EventManager.set_flag(&"seen_valedorn")
		hud.narrate("The Kingdom of Valedorn", [
			{"title": "Beyond the Watchtowers", "text": "The hills open, and there is more land than you have ever seen: wheat to the horizon, a white mountain behind it, and far off the towers of a city."},
			{"title": "The City and Its Lands", "text": "The king's road runs east to Valedorn. Around the city lie the Royal Fields, the Scorchlands, Ironridge, Shadowfen and the Forgotten Crownlands. Open the map to see where you are."},
		], [["Begin", hud.close_dialogue]])
	else:
		hud.toast("Welcome back, %s." % GameManager.character.get("name", "traveller"))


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
	_see_folk()


func citizen(id: String) -> Citizen:
	for n in folk:
		if n.npc_id == id:
			return n
	return null


func door_at(key: String) -> Vector2:
	return _doors[key]


## Runs before any of them moves.
func _physics_process(delta: float) -> void:
	_see_folk()
	super(delta)


func _see_folk() -> void:
	awake.clear()
	var here: Vector2 = player.position
	for n in folk:
		var off := (n.position - here).abs()
		n.is_near = indoors == "" and off.x < ABOUT.x and off.y < ABOUT.y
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


func way_out() -> Dictionary:
	return {"at": Vector2(34.0, map.west), "to": "greenfield"}


func _road_end() -> Vector2:
	return Vector2(110.0, map.west)


func _place_player(at: Vector2) -> void:
	if indoors == "":
		things.bring(Rect2(at - Vector2(320, 200), Vector2(640, 360)))
	super(at)


func area_at(p: Vector2) -> String:
	if indoors != "":
		return rooms.title(indoors)
	for a: Dictionary in map.areas:
		if Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3]).has_point(p):
			return a.name
	var row: String = map.land[clampi(int(p.y / 64.0), 0, map.land.size() - 1)]
	return map.lands[int(row[clampi(int(p.x / 64.0), 0, row.length() - 1)])]


func _exit_tree() -> void:
	super()
	KingdomGround.drop()
