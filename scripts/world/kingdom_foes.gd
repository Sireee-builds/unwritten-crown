class_name KingdomFoes
extends Node
## The monsters of the kingdom. There are far more than one could keep: each place where
## they live (data/maps/kingdom_foes.json, by tools/kingdom_zones.py) wakes when the hero
## comes near and is empty again when they are far away. Who was beaten returns a while
## later, out of sight; the great ones take longer. Scarecrows walk only by night.

const WAKES := 760.0  # so near to the edge of their place
const SLEEPS := 1250.0
const READS := 1500.0  # their pictures are read before they are needed
const FORGETS := 2300.0
const BACK := {"elite": 300.0, "boss": 900.0}  # seconds until a beaten one is there again
const BACK_SOON := 60.0
const UNSEEN := 340.0  # nobody appears nearer to the hero than this

var world: Node2D
var zones: Array = []
var _look := 0.0
var _time := 0.0
var _sheets := {}  # monster -> its pictures, while it may be needed


func _ready() -> void:
	for z: Dictionary in world.map.enemy_zones:
		var kind := GameData.enemy(z.enemy)
		var slots: Array = []
		for i in int(z.count):
			slots.append({"foe": null, "at": 0.0})
		zones.append({"enemy": z.enemy, "level": z.level, "rect": Rect2(z.rect[0], z.rect[1], z.rect[2], z.rect[3]), "night": z.get("night", false),
			"great": kind.kind in ["elite", "boss"], "back": BACK.get(kind.kind, BACK_SOON), "sheet": kind.sheet, "slots": slots, "awake": false})


static func is_night() -> bool:
	return TimeManager.minute_of_day >= 20 * 60 or TimeManager.minute_of_day < 5 * 60


static func _away(r: Rect2, p: Vector2) -> float:
	return p.distance_to(p.clamp(r.position, r.end))


func _physics_process(delta: float) -> void:
	_time += delta
	_look -= delta
	if _look > 0.0 or world.indoors != "":
		return
	_look = 0.2
	if not GameParts.foes_there():
		return
	look()


func look() -> void:
	var here: Vector2 = world.player.position
	var needed := {}
	var read := false
	for z in zones:
		var far := _away(z.rect, here)
		if far < FORGETS:
			needed[z.enemy] = true
		if far < READS and not _sheets.has(z.enemy) and not read:
			_sheets[z.enemy] = load(z.sheet)
			read = true  # one at a time, so that nobody notices
		if far < WAKES and (not z.night or is_night()):
			z.awake = true
		elif far > SLEEPS or (z.night and not is_night()):
			if z.awake:
				_send_off(z, far > SLEEPS)
			continue
		if z.awake and _sheets.has(z.enemy):
			_fill(z, here)
	for id: String in _sheets.keys():
		if not needed.has(id):
			_sheets.erase(id)


func _fill(z: Dictionary, here: Vector2) -> void:
	for s in z.slots:
		if s.foe != null and is_instance_valid(s.foe) and s.foe.is_alive():
			continue
		if s.foe != null:  # beaten
			s.foe = null
			s.at = _time + float(z.back)
		if s.at > _time:
			continue
		var at: Vector2 = z.rect.get_center() if z.great else world.random_point_in(z.rect)
		if z.great and not world.is_walkable(at):
			at = world.random_point_in(Rect2(at - Vector2(90, 90), Vector2(180, 180)))
		if at.distance_to(here) < UNSEEN or not world.is_walkable(at) or world.in_safe_zone(at):
			continue
		s.foe = world.spawn_enemy(z.enemy, randi_range(int(z.level[0]), int(z.level[1])), at, z.rect)
		s.foe.respawns = false
		return  # one at a time


## The hero is far away, or the night is over.
func _send_off(z: Dictionary, unseen: bool) -> void:
	for s in z.slots:
		if s.foe == null:
			continue
		if not is_instance_valid(s.foe) or not s.foe.is_alive():
			s.foe = null
			s.at = _time + float(z.back)
			continue
		if s.foe is Boss and s.foe.engaged:
			return
		if unseen:
			s.foe.queue_free()
		else:
			s.foe.fade()
		s.foe = null
		s.at = 0.0
	z.awake = false
