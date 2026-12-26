class_name Visitors
extends Node
## Two or three people of Valedorn who spend the day in Ashbrook. They set out in the
## morning, come through the east gate, look around, buy, talk with the villagers, and
## are on their way home before the gates close. Each day it is somebody else, and
## whoever is here is not to be met in the city that day.

const POOL := ["home_noble", "city_scribe", "city_midwife", "market_flowers", "market_toys", "market_baker"]
const SETS_OUT := 6 * 60 + 40
const THERE := 8 * 60 + 40  # from now on they are in the village already when the hero comes
const HOME := 15 * 60 + 40
const LATE := 18 * 60  # nobody is on the road any more
const APART := 70.0  # between one and the next on the road

static var enabled := true  # off while other things are tested

var world: Node
var here: Array[Guest] = []
var _day := -1


## Who is away from the city on this day. During a festival, there or here, they stay at home.
static func of_day(day: int) -> Array:
	if not Festival.on("greenfield", day).is_empty() or not Festival.on("kingdom", day).is_empty():
		return []
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("visitors %d" % day)
	var out := []
	var left := POOL.duplicate()
	for i in 2 + int(dice.randf() < 0.5):
		out.append(left.pop_at(dice.randi() % left.size()))
	return out


static func is_out(id: String) -> bool:
	return id in POOL and TimeManager.minute_of_day in range(SETS_OUT, LATE) and id in of_day(TimeManager.day)


func _physics_process(_delta: float) -> void:
	var now := TimeManager.minute_of_day
	if not here.is_empty() and (_day != TimeManager.day or now >= LATE):
		clear()
	if _day != TimeManager.day:
		if enabled and now in range(SETS_OUT, HOME) and GameParts.grown_there():
			_day = TimeManager.day
			_come(now >= THERE)
		return
	if now >= HOME:
		for g in here:
			if not g.going_home:
				var way: Array[Vector2] = world.route(g.position, world.kings_road()[-1])
				var out: Array[Vector2] = world.kings_road()
				out.reverse()
				way.append_array(out)
				g.go_home(way)
	for g in here.duplicate():
		if g.is_gone():
			here.erase(g)
			g.queue_free()


func _come(are_there: bool) -> void:
	var road: Array[Vector2] = world.kings_road()
	for id: String in of_day(TimeManager.day):
		var stops: Array = GameData.load_json(Guest.WORDS).guests[id].day
		var first := Vector2(stops[0][0], stops[0][1])
		var g := Guest.invite(id, first if are_there else road[0] + Vector2(here.size() * APART, 0), world)
		here.append(g)
		world.entities.add_child(g)
		if not are_there:
			g.come_in(road.slice(1))


func clear() -> void:
	for g in here:
		g._part()
		g.queue_free()
	here.clear()
