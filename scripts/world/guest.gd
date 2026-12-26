class_name Guest
extends Npc
## Somebody from Valedorn who spends the day in Ashbrook (visitors.gd, trade_wagon.gd).
## They come in on foot by the king's road, go about the village like everyone who lives
## there, and walk home again before the gates close. What they say in the village stands
## in data/npcs/guests.json.

const WORDS := "res://data/npcs/guests.json"
const ON_THE_ROAD := 58.0

var led := false  # somebody else moves them (the trader beside his horse)
var going_home := false
var _road: Array[Vector2] = []  # what is left of their way in or out


static func invite(id: String, at: Vector2, w: Node) -> Guest:
	var g := Guest.new()
	g.npc_id = id
	g.world = w
	g.def = GameData.npc(id).duplicate()
	g.def.merge(GameData.load_json(WORDS).guests[id], true)
	g.def.erase("tales")
	g.home = at
	g.position = at
	g.door = w.village.get_center()
	return g


func _dress() -> void:
	rig.paint_folk(def.look, npc_id)


func portrait() -> Dictionary:
	var own := Citizen.FACES % npc_id
	return {"id": Citizen.painting(npc_id, def), "face": own if ResourceLoader.exists(own) else Citizen.FACES % def.look, "appearance": {}, "royal": true}


func quests() -> Array:
	return []  # what they have for the hero waits in the city


func _chats() -> Array:
	return super() + GameData.load_json(WORDS).chats


func on_map(_big: bool) -> bool:
	return def.has("service")


## The way in, and then to their first place in the village.
func come_in(way: Array[Vector2]) -> void:
	_road = way
	_goal = def.day[0]


func go_home(way: Array[Vector2]) -> void:
	_part()
	_path.clear()
	going_home = true
	_road = way


func is_gone() -> bool:
	return going_home and _road.is_empty()


func _physics_process(delta: float) -> void:
	if not led and _road.is_empty():
		super(delta)
		return
	var seen: bool = world.near(position)
	rig.set_process(seen)
	_marker.text = ""
	_bubble_for -= delta
	_bubble.visible = seen and _bubble_for > 0.0
	if _bubble.visible:
		_bubble.position = Vector2(-_bubble.size.x * 0.25, -54.0 - _bubble.size.y * 0.5)
	_name_label.visible = seen and not _bubble.visible and position.distance_to(world.player.position) < 90.0
	if led:
		return
	if position.distance_to(world.player.position) < INTERACT_RANGE and world.indoors == "":  # stops for a word
		rig.moving = false
		return
	var to := _road[0] - position
	var step := ON_THE_ROAD * delta
	rig.moving = true
	if to.length() > 0.5:
		rig.face(to)
	position = position.move_toward(_road[0], step)
	if to.length() <= step:
		_road.pop_front()
		if _road.is_empty() and not going_home:
			_head_for(_goal)  # from the gate on like everybody else, around whatever stands there


## Another place of their day; they have no house here to go to.
func _next() -> void:
	if _rng.randf() < 0.5 and _visit_someone():
		return
	var stops: Array = def.day.filter(func(s: Array) -> bool: return s != _goal and not _taken(s))
	if stops.is_empty() or def.get("stays", false):
		_wait = 6.0
		return
	_head_for(stops[_rng.randi() % stops.size()])


func _on_period(_period: TimeManager.Period) -> void:
	pass


func on_the_wrong_side() -> bool:
	return false
