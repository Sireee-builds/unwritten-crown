class_name Birds
extends Node
## The birds of a map. Some sit on the ground or in the trees, others pass overhead.
## They keep out of the hero's way: nobody bumps into them, they fly up before anyone
## comes near, and none flies across the hero. Drawn by tools/make_birds.py, their
## calls made by tools/gen_birds_sfx.py.

const ART := "res://assets/environments/birds/%s.png"
const FRAMES := 8
const MOST := 14
const CLEAR := 74.0  # none flies nearer to the hero than this
const SHY := 78.0  # from here on a sitting one takes off
## pace, wing beats a second, how high it passes, how many come together, how much of
## the time it glides, where it sits
const KINDS := {
	"swallow": {"pace": 150.0, "beat": 5.0, "high": 80.0, "flock": [2, 5], "glide": 0.35, "sits": ["tree"]},
	"finch": {"pace": 105.0, "beat": 6.0, "high": 60.0, "flock": [2, 4], "glide": 0.1, "sits": ["ground", "tree"]},
	"dove": {"pace": 100.0, "beat": 4.0, "high": 75.0, "flock": [2, 5], "glide": 0.1, "sits": ["ground", "tree"]},
	"raven": {"pace": 88.0, "beat": 2.6, "high": 95.0, "flock": [1, 3], "glide": 0.35, "sits": ["ground", "tree"]},
	"hawk": {"pace": 76.0, "beat": 1.8, "high": 125.0, "flock": [1, 1], "glide": 0.75, "sits": ["tree"]},
	"heron": {"pace": 66.0, "beat": 1.7, "high": 105.0, "flock": [1, 2], "glide": 0.3, "sits": ["ground"]},
	"ember": {"pace": 92.0, "beat": 3.0, "high": 90.0, "flock": [1, 3], "glide": 0.4, "sits": ["ground"]},
}
## Which ones live where, and how often each is seen.
const HOMES := {
	"greenfield": {"swallow": 4, "finch": 5, "dove": 3, "hawk": 1, "raven": 1},
	"fields": {"swallow": 4, "finch": 5, "dove": 3, "hawk": 1},
	"valedorn": {"dove": 6, "swallow": 3, "finch": 1},
	"ironridge": {"hawk": 4, "raven": 3, "finch": 1},
	"shadowfen": {"heron": 5, "raven": 3},
	"scorchlands": {"ember": 1},
	"crownlands": {"raven": 5, "hawk": 1},
}

var world: Node2D
var flock: Array[Bird] = []

var _rng := RandomNumberGenerator.new()
var _look_in := 0.0
var _pass_in := 6.0
var _call_in := 3.0
var _seen_from := Vector2.INF


static func create(at: Node2D) -> Birds:
	var b := Birds.new()
	b.name = "Birds"
	b.world = at
	b._rng.randomize()
	return b


func _physics_process(delta: float) -> void:
	if world.player == null:
		return
	flock = flock.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())
	if world.indoors != "":
		clear()
		return
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.5
		_look()
	_pass_in -= delta
	if _pass_in <= 0.0:
		_pass_in = _rng.randf_range(16.0, 38.0) * (2.0 if SettingsManager.calm() else 1.0)
		if not asleep() and not _fighting():
			var kind := pick()
			pass_over(kind, _rng.randi_range(KINDS[kind].flock[0], KINDS[kind].flock[1]))
	_call_in -= delta
	if _call_in <= 0.0:
		_call_in = _rng.randf_range(4.0, 11.0)
		_call()


func clear() -> void:
	for b in flock:
		b.queue_free()
	flock.clear()


## Birds sleep at night.
func asleep() -> bool:
	return TimeManager.period() == TimeManager.Period.NIGHT


## One of those that live here.
func pick() -> String:
	var here: Dictionary = HOMES.get(world.region(), HOMES.greenfield).duplicate()
	if world.current_area == "Old Graveyard":
		here = {"raven": 1}
	elif by_water(world.player.position):
		here["heron"] = 4
	var sum := 0
	for k: String in here:
		sum += here[k]
	var n := _rng.randi_range(1, sum)
	for k: String in here:
		n -= here[k]
		if n <= 0:
			return k
	return "finch"


func by_water(at: Vector2) -> bool:
	return world.map.get("water", []).any(func(w: Array) -> bool: return Rect2(w[0], w[1], w[2], w[3]).grow(230.0).has_point(at))


## What the camera shows.
func view() -> Rect2:
	var half: Vector2 = world.get_viewport_rect().size / world.camera.zoom / 2.0
	return Rect2(world.camera.get_screen_center_position() - half, half * 2.0)


func _fighting() -> bool:
	return get_tree().get_nodes_in_group("enemies").any(func(e: Enemy) -> bool:
		return e.is_alive() and e.position.distance_to(world.player.position) < 260.0 and not e.state in [Enemy.State.IDLE, Enemy.State.PATROL, Enemy.State.RETURN])


func sitting() -> int:
	return flock.filter(func(b: Bird) -> bool: return b.state == Bird.SIT or b.state == Bird.LAND).size()


## Sees to it that a few sit about, and that those far behind are gone. Around the
## hero they come down from the sky; further on they are there already.
func _look() -> void:
	var seen := view()
	var here: Vector2 = world.player.position
	for b in flock:
		if not seen.grow(330.0).has_point(b.position):
			b.queue_free()
	var jumped := _seen_from.distance_to(here) > 400.0  # just arrived
	_seen_from = here
	if asleep():
		return
	var want := 3 if SettingsManager.calm() else 6
	if sitting() >= want or flock.size() >= MOST - 3 or not (jumped or _rng.randf() < 0.3):
		return
	for i in (3 if jumped else 1):
		var kind := pick()
		var sits: Array = KINDS[kind].sits
		var where: String = sits[_rng.randi() % sits.size()]
		var spot := find_tree(seen, jumped) if where == "tree" else find_ground(seen, jumped)
		if spot.is_empty():
			continue
		var n := 1 if where == "tree" or kind in ["heron", "raven"] else _rng.randi_range(2, 3)
		for j in n:
			var at: Dictionary = spot.duplicate()
			if j > 0:
				at.at += Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(12.0, 24.0)
				if not world.is_walkable(at.at):
					continue
			settle(kind, at, jumped or not seen.grow(10.0).has_point(at.at - Vector2(0, at.high)))


## A free spot on the ground, away from the hero and everybody else: {at, high}.
func find_ground(seen: Rect2, inside := false) -> Dictionary:
	var part := seen.grow(-24.0) if inside or _rng.randf() < 0.4 else seen.grow(130.0)
	for i in 14:
		var at := part.position + Vector2(_rng.randf(), _rng.randf()) * part.size
		if world.is_walkable(at) and world.is_walkable(at + Vector2(0, -16)) and not _company(at, 118.0):
			return {"at": at, "high": 0.0}
	return {}


## The top of a tree near by: {at: the ground before it, high: how far up}.
func find_tree(seen: Rect2, inside := false) -> Dictionary:
	var part := seen.grow(-10.0) if inside or _rng.randf() < 0.4 else seen.grow(130.0)
	var trees := []
	for y in range(int(part.position.y / 256.0), int(part.end.y / 256.0) + 1):
		for x in range(int(part.position.x / 256.0), int(part.end.x / 256.0) + 1):
			for entry: Array in world.trees_near(Vector2i(x, y)):
				if part.has_point(Vector2(entry[1].get_center().x, entry[1].position.y + 20.0)):
					trees.append(entry)
	if trees.is_empty():
		return {}
	var tree: Array = trees[_rng.randi() % trees.size()]
	var r: Rect2 = tree[1]
	var top := Vector2(r.get_center().x + r.size.x * _rng.randf_range(-0.2, 0.2), r.position.y + r.size.y * _rng.randf_range(0.16, 0.34))
	if top.distance_to(world.player.position) < 118.0 or flock.any(func(b: Bird) -> bool: return b.seen_at().distance_to(top) < 18.0):
		return {}
	return {"at": Vector2(top.x, float(tree[2]) + 1.0), "high": float(tree[2]) + 1.0 - top.y}


func _company(at: Vector2, reach: float) -> bool:
	if at.distance_to(world.player.position) < reach:
		return true
	for group in ["enemies", "npcs", "soldiers", "escorts"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if n.position.distance_to(at) < reach * 0.6:
				return true
	return false


## One bird for this spot: there already, or coming down from the sky.
func settle(kind: String, spot: Dictionary, there: bool) -> Bird:
	var b := Bird.new(self, kind)
	b.rest_high = spot.high
	b.goal = spot.at
	if there:
		b.position = spot.at
		b.high = spot.high
		b.sit()
	else:
		var side := 1.0 if spot.at.x < world.player.position.x else -1.0  # from its own side, not over the hero
		b.position = spot.at - Vector2(side * _rng.randf_range(260.0, 330.0), _rng.randf_range(-10.0, 50.0))
		b.high = float(spot.high) + 120.0
		b.state = Bird.LAND
	_let_out(b)
	return b


## A few cross the sky together, past the hero, not over them.
func pass_over(kind: String, count: int) -> void:
	var seen := view()
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var high: float = KINDS[kind].high
	var above := _rng.randf() < 0.6
	var line: float = world.player.position.y - 20.0 + (-1.0 if above else 1.0) * _rng.randf_range(CLEAR + 30.0, seen.size.y * 0.5 - 14.0)
	var slope := _rng.randf_range(-0.10, 0.02) if above else _rng.randf_range(-0.02, 0.10)
	var start := Vector2(seen.position.x - 60.0 if side > 0.0 else seen.end.x + 60.0, line + high)
	for i in mini(count, MOST - flock.size()):
		var b := Bird.new(self, kind)
		var row := (i + 1) / 2
		b.position = start + Vector2(-side * row * _rng.randf_range(20.0, 28.0), (1.0 if i % 2 == 0 else -1.0) * row * _rng.randf_range(9.0, 15.0))
		b.high = high
		b.way = Vector2(side, slope).normalized() * float(KINDS[kind].pace) * _rng.randf_range(0.96, 1.04)
		b.state = Bird.PASS
		_let_out(b)


func _let_out(b: Bird) -> void:
	flock.append(b)
	world.entities.add_child(b)


## Somebody the birds do not wait for.
func startled(at: Vector2) -> bool:
	if at.distance_to(world.player.position) < SHY:
		return true
	for group in ["enemies", "npcs", "soldiers", "escorts"]:
		for n: Node2D in get_tree().get_nodes_in_group(group):
			if absf(n.position.x - at.x) < 36.0 and n.position.distance_to(at) < 36.0:
				return true
	return false


## Now and then one of them calls, softly, and more softly from further off.
func _call() -> void:
	var near := flock.filter(func(b: Bird) -> bool: return b.seen_at().distance_to(world.player.position) < 380.0)
	if near.is_empty() or _fighting():
		return
	var b: Bird = near[_rng.randi() % near.size()]
	AudioManager.play_bird(b.kind, 1.0 - b.seen_at().distance_to(world.player.position) / 480.0)


class Bird:
	extends Node2D
	## `position` is the ground under it, `high` how far above that it is.

	enum {PASS, LAND, SIT, LEAVE}

	var kind := ""
	var state := PASS
	var way := Vector2.ZERO
	var high := 0.0
	var goal := Vector2.ZERO
	var rest_high := 0.0

	var _birds: Birds
	var _spec := {}
	var _art: Sprite2D
	var _shade: Sprite2D
	var _wings: Texture2D
	var _sits: Texture2D
	var _beat := 0.0
	var _sway := 0.0
	var _stay := 0.0
	var _pose_in := 0.0
	var _start_in := -1.0
	var _shown := 1.0

	func _init(birds: Birds, what: String) -> void:
		_birds = birds
		kind = what
		_spec = KINDS[what]
		_wings = load(ART % what)
		_sits = load(ART % (what + "_sit"))
		_beat = randf() * FRAMES
		_sway = randf() * TAU
		_stay = randf_range(9.0, 30.0)

	func _ready() -> void:
		_shade = Fx.shadow(0.34)
		_shade.z_index = -6
		add_child(_shade)
		_art = Sprite2D.new()
		_art.texture = _wings
		_art.hframes = FRAMES
		Hd.fit(_art)
		add_child(_art)
		_show()

	## Where it is seen, as opposed to the ground below it.
	func seen_at() -> Vector2:
		return position - Vector2(0, high)

	func sit() -> void:
		state = SIT
		way = Vector2.ZERO
		position = goal
		high = rest_high
		_pose_in = randf_range(0.5, 3.0)

	func leave() -> void:
		if state == SIT and _start_in < 0.0:
			_start_in = 0.14

	func _physics_process(delta: float) -> void:
		match state:
			PASS:
				_steer(delta)
				position += way * delta
			LAND:
				var off := goal - position
				var far := off.length()
				if far < 4.0:
					sit()
				elif _birds.startled(goal):
					_go()
				else:
					way = off / far * minf(float(_spec.pace), 26.0 + far * 1.5)
					position += way * minf(delta, far / way.length())
					high = move_toward(high, rest_high + minf(120.0, far * 0.42), 150.0 * delta)
			SIT:
				_rest(delta)
			LEAVE:
				way = way.move_toward(way.normalized() * float(_spec.pace) * 1.25, 160.0 * delta)
				_steer(delta)
				position += way * delta
				high = move_toward(high, rest_high + 150.0, 75.0 * delta)
		if state != SIT:
			_sway += delta
			var glides := state != LEAVE and fmod(_sway, 3.2) < 3.2 * float(_spec.glide)
			_beat = FRAMES - 1.0 if glides else fmod(_beat + delta * FRAMES * float(_spec.beat) * (1.35 if state == LEAVE else 1.0), FRAMES)
		_show()

	func _rest(delta: float) -> void:
		if _start_in >= 0.0:
			_start_in -= delta
			_art.frame = 3
			if _start_in < 0.0:
				_go()
			return
		_stay -= delta
		_pose_in -= delta
		if _pose_in > 0.0:
			return
		_pose_in = randf_range(0.35, 0.6) if _art.frame == 0 else randf_range(0.8, 3.2)
		var before := _art.frame
		_art.frame = 0 if before != 0 else 1 if rest_high > 0.0 or randf() < 0.35 else 2
		if before == 0 and randf() < 0.3:
			_art.flip_h = not _art.flip_h
		elif rest_high == 0.0 and randf() < 0.3:  # a small hop
			var on := position + Vector2(-7.0 if _art.flip_h else 7.0, randf_range(-3.0, 3.0))
			if _birds.world.is_walkable(on):
				goal = on
				create_tween().tween_property(self, "position", on, 0.18)
		if _stay <= 0.0 or (rest_high == 0.0 or randf() < 0.5) and _birds.startled(position):
			leave()

	## Up and away from the hero.
	func _go() -> void:
		var from: Vector2 = _birds.world.player.position
		var side := signf(position.x - from.x) if absf(position.x - from.x) > 4.0 else (1.0 if randf() < 0.5 else -1.0)
		way = Vector2(side, randf_range(-0.45, 0.1)).normalized() * float(_spec.pace) * 0.6
		state = LEAVE
		if seen_at().distance_to(from) < 300.0:
			AudioManager.play_bird("wings", 1.0 - seen_at().distance_to(from) / 380.0)

	## Around the hero, never across them.
	func _steer(delta: float) -> void:
		var off: Vector2 = seen_at() - (_birds.world.player.position + Vector2(0, -20))
		if off.length() < CLEAR + 40.0:
			position.y += (1.0 if off.y >= 0.0 else -1.0) * (CLEAR + 40.0 - off.length()) * 2.2 * delta

	func _process(_delta: float) -> void:
		if state == SIT and _start_in < 0.0 and rest_high == 0.0 and position.distance_to(_birds.world.player.position) < SHY:
			leave()

	func _show() -> void:
		var flies := state != SIT
		if flies != (_art.texture == _wings):
			_art.texture = _wings if flies else _sits
			_art.frame = 0
			_art.hframes = FRAMES if flies else 4
			_art.rotation = 0.0
			if not flies:
				_art.flip_h = way.x < 0.0 if way != Vector2.ZERO else randf() < 0.5
		if flies:
			_art.frame = int(_beat) % FRAMES
			_art.offset = Vector2.ZERO
			_art.flip_h = way.x < 0.0
			var climb := way + Vector2(0, -30.0 if state == LEAVE else 20.0 if state == LAND else 0.0)
			_art.rotation = clampf(atan2(climb.y, absf(climb.x)), -0.6, 0.6) * (-1.0 if way.x < 0.0 else 1.0)
			_art.position = Vector2(0, -high + sin(_sway * 2.3) * 3.0)
		else:
			_art.offset = Vector2(0, -_art.texture.get_height() / 2.0 + 8.0)
			_art.position = Vector2(0, -high)
		z_index = 20 if flies and high > rest_high + 14.0 else 0
		_shade.visible = rest_high == 0.0 or state == PASS
		_shade.modulate.a = 0.75 if not flies else lerpf(0.7, 0.3, clampf(high / 120.0, 0.0, 1.0))
		# should the hero run into one all the same, they still see what is there
		var off: Vector2 = seen_at() - (_birds.world.player.position + Vector2(0, -20))
		_shown = move_toward(_shown, 0.35 if flies and off.length() < 46.0 else 1.0, 0.08)
		modulate.a = _shown
