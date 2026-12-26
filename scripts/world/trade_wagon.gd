class_name TradeWagon
extends Node
## The travelling trader. Every third day he comes down the king's road with his horse and
## wagon, one of the king's soldiers in front and one behind, who deal with any beast on
## the way. He stops beside the road to the market, opens the side of the wagon and trades
## until the afternoon; then he drives home. On the other days he stands in Valedorn.

enum Step { AWAY, COMING, OPEN, LEAVING }

const EVERY := 3
const SETS_OUT := 7 * 60
const THERE := 9 * 60  # from now on he is already trading when the hero comes
const CLOSES := 15 * 60
const HOME := 17 * 60 + 30  # by now he is gone, whatever held him up
const PACE := 60.0
const STAND := Vector2(2046, 1936)  # between the east gate and the square
const BEFORE := 150.0  # how far ahead the first soldier walks, and how far behind the other
const BEHIND := 105.0
const BODY := Rect2(-66, -14, 170, 16)  # of the wagon and its horse, to the right
const CALLS := ["Fresh from three valleys! Mind the horse!", "Teeth, claws, scales! I pay, and I don't ask!", "Look with your eyes, buy with your purse!", "Everything must go! Except the horse!"]

static var enabled := true  # off while other things are tested

var world: Node
var step := Step.AWAY
var wagon: Wagon
var trader: Guest
var men: Array[Soldier] = []
var _day := -1
var _way: PackedVector2Array
var _far: PackedFloat32Array  # how far along each corner of the way is
var _gone := 0.0
var _body: StaticBody2D
var _call_in := 5.0
var _buyer_in := 8.0


static func comes(day: int) -> bool:
	return day % EVERY == 2 and Festival.on("greenfield", day).is_empty()


## Whether he is away from the city now.
static func is_out() -> bool:
	return comes(TimeManager.day) and TimeManager.minute_of_day in range(SETS_OUT, HOME)


func _physics_process(delta: float) -> void:
	var now := TimeManager.minute_of_day
	if step != Step.AWAY and (_day != TimeManager.day or now >= HOME):
		clear()
	match step:
		Step.AWAY:
			if enabled and _day != TimeManager.day and comes(TimeManager.day) and now in range(SETS_OUT, CLOSES) and GameParts.grown_there():
				_day = TimeManager.day
				_come(now >= THERE)
		Step.COMING:
			if _roll(delta):
				_open()
		Step.OPEN:
			_call_in -= delta
			if _call_in <= 0.0:
				_call_in = randf_range(16.0, 30.0)
				if trader._with == null:
					trader.say(CALLS.pick_random(), 4.0)
			_buyer_in -= delta
			if _buyer_in <= 0.0:
				_buyer_in = randf_range(14.0, 26.0)
				_send_somebody()
			for s in men:
				if not s.busy():
					s.face(Vector2.DOWN)
			if now >= CLOSES and not world.hud.is_modal():
				_close()
		Step.LEAVING:
			if _roll(delta):
				clear()


func _come(is_there: bool) -> void:
	var road: Array[Vector2] = world.kings_road()
	var way: Array[Vector2] = road.duplicate()
	way.append_array(world.route(road[-1], STAND))
	_go_by(way)
	wagon = Wagon.new()
	wagon.position = _way[0]
	world.entities.add_child(wagon)
	trader = Guest.invite("trader", _way[0], world)
	trader.led = true
	world.entities.add_child(trader)
	for i in 2:
		var s := Soldier.enlist(["sword", "guard"][i], maxi(10, Progression.level()), _way[0], world)
		s.killed.connect(world.on_enemy_killed)
		world.entities.add_child(s)
		men.append(s)
	step = Step.COMING
	if is_there:
		_gone = _far[-1]
		_place(0.0)
		_open()
	else:
		world.hud.show_area("The travelling trader", "His wagon is on the king's road.")


func _go_by(way: Array[Vector2]) -> void:
	_way.clear()
	_far.clear()
	for p in way:
		if _way.is_empty() or p.distance_to(_way[-1]) > 1.0:
			_far.append(_far[-1] + p.distance_to(_way[-1]) if not _way.is_empty() else 0.0)
			_way.append(p)
	_gone = 0.0


## The place this far along the way; straight on before its start and after its end.
func _at(far: float) -> Vector2:
	if far <= 0.0:
		return _way[0] + (_way[0] - _way[1]).normalized() * -far
	for i in range(1, _way.size()):
		if far <= _far[i]:
			return _way[i - 1].lerp(_way[i], (far - _far[i - 1]) / (_far[i] - _far[i - 1]))
	return _way[-1]


## One step of the whole train. They wait while a soldier is busy with a beast. True at the end.
func _roll(delta: float) -> bool:
	if men.any(func(s: Soldier) -> bool: return s.busy()):
		wagon.rolling = false
		trader.rig.moving = false
		return false
	_gone = minf(_gone + PACE * delta, _far[-1])
	_place(delta)
	return _gone >= _far[-1]


func _place(delta: float) -> void:
	var before := wagon.position
	wagon.position = _at(_gone)
	var ahead := _at(_gone + 60.0) - _at(_gone - 30.0)
	if absf(ahead.x) > 4.0:
		wagon.face(ahead.x)
	wagon.rolling = delta > 0.0 and wagon.position != before
	trader.position = wagon.position + Vector2(66.0 * wagon.scale.x, 12.0)  # on foot, at the horse's head
	trader.rig.moving = wagon.rolling
	trader.rig.face(Vector2(wagon.scale.x, 0))
	for i in 2:
		var place := _at(minf(_gone + BEFORE, _far[-1] - 6.0)) if i == 0 else _at(_gone - BEHIND)
		if delta <= 0.0:
			men[i].position = place
		elif men[i].position.distance_to(place) > 3.0:
			men[i].walk_to(place, delta, 2.2 if men[i].position.distance_to(place) > 12.0 else PACE / float(men[i].data.speed))
		else:
			men[i].walking = false


func _open() -> void:
	step = Step.OPEN
	wagon.position = _way[-1]
	wagon.rolling = false
	wagon.is_shop = true
	_body = StaticBody2D.new()
	_body.collision_layer = Combat.LAYER_WORLD
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = BODY.size
	shape.shape = box
	shape.position = _ground().get_center() - wagon.position
	_body.add_child(shape)
	_body.position = wagon.position
	world.add_child(_body)
	world.stand_in_the_way(_ground(), true)
	var at := wagon.position + Vector2(34.0 * wagon.scale.x, 22.0)
	trader.led = false
	trader.position = at
	trader.def.day = [[at.x, at.y, "down"]]
	trader.def.stays = true
	trader._goal = trader.def.day[0]
	trader._arrive()
	men[0].position = wagon.position + Vector2(118.0 * wagon.scale.x, 8.0)
	men[1].position = wagon.position + Vector2(-104.0 * wagon.scale.x, 8.0)
	if world.player != null and world.village.has_point(world.player.position):
		AudioManager.play_sfx(&"shop_bell")
		world.hud.toast("The trader has opened his wagon.", Palette.GOLD)


## Somebody in the village who has nothing to do comes to buy.
func _send_somebody() -> void:
	if trader._with != null:
		return
	var idle: Array = get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool:
		return n != trader and n.room == "" and n._with == null and n._path.is_empty() and n._goal.size() > 2 \
			and n._customer() == null and world.village.has_point(n.position) and n.position.distance_to(world.player.position) > 60.0)
	if not idle.is_empty():
		(idle.pick_random() as Npc)._walk_over_to(trader)


## The ground the wagon and the horse stand on.
func _ground() -> Rect2:
	var r := BODY
	if wagon.scale.x < 0.0:
		r.position.x = -r.end.x
	r.position += wagon.position
	return r


func _close() -> void:
	step = Step.LEAVING
	_shut_shop()
	trader._part()
	trader._path.clear()
	trader.led = true
	var way: Array[Vector2] = world.route(wagon.position, world.kings_road()[-1])
	var out: Array[Vector2] = world.kings_road()
	out.reverse()
	way.push_front(wagon.position)
	way.append_array(out)
	_go_by(way)
	trader.say("That's it for today! In three days I am back.", 5.0)


func _shut_shop() -> void:
	if _body != null:
		world.stand_in_the_way(_ground(), false)
		_body.queue_free()
		_body = null
	if wagon != null:
		wagon.is_shop = false


func clear() -> void:
	_shut_shop()
	if wagon != null:
		wagon.queue_free()
		trader._part()
		trader.queue_free()
	for s in men:
		s.queue_free()
	wagon = null
	trader = null
	men.clear()
	step = Step.AWAY
