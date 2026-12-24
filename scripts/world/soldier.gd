class_name Soldier
extends Enemy
## One of the king's men. On duty he walks where the party goes (tax_party.gd),
## keeps his place behind the collector, and cuts down any beast that comes near.
## Once `angry` he fights the player like any other enemy, in the village too.
## Sheet: rows down, up, side, down-side, up-side; idle 0-7, walk 8-15,
## attack 16-23, death 24-31 (tools/soldier_sheet.py).

const SIGHT := 105.0  # how close a beast may come
const UNSEEN := 900.0  # with the hero farther off than this they just walk on

var angry := false
var foe: Enemy
var walking := false

var _look := Vector2.DOWN
var _bubble: PanelContainer
var _bubble_for := 0.0
var _last_words := false
var _swing := -1.0  # seconds into a blow at a beast, -1 when there is none
var _route: Array[Vector2] = []
var _route_age := 9.0


static func enlist(kind: String, lvl: int, at: Vector2, w: Node) -> Soldier:
	var s := Soldier.new()
	s.data = GameData.load_json("res://data/npcs/soldiers.json")[kind].duplicate()
	s.id = s.data.id
	s.level = lvl
	s.position = at
	s.home = at
	s.world = w
	s.respawns = false
	return s


func _ready() -> void:
	super._ready()
	remove_from_group("enemies")
	add_to_group("soldiers")
	collision_layer = 0
	_sprite.hframes = 32
	_sprite.vframes = 5
	_bubble = Npc.make_bubble()
	add_child(_bubble)


## Says a line of spoken.json aloud. Returns how long it takes.
func speak(who: String, line: String, now := false) -> float:
	var p: Player = world.player
	var time := AudioManager.say_aloud(who + "_" + line, p.global_position.distance_to(global_position) if p != null and world.indoors == "" else INF, now)
	say(GameData.spoken(who, line), maxf(3.0, time + 0.4))
	return time


func say(line: String, seconds := 3.0) -> void:
	(_bubble.get_child(0) as Label).text = line
	_bubble.size = Vector2.ZERO
	_bubble_for = seconds


## From now on he is after the player.
func turn_on_player() -> void:
	angry = true
	foe = null
	add_to_group("enemies")
	collision_layer = Combat.LAYER_ENEMY
	collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER
	_cooldown = _rng.randf_range(0.3, 1.0)
	_set_state(State.CHASE)


func _die() -> void:
	super._die()
	_bubble_for = 0.0
	if id == "kingdom_rider":
		_last_words = true
		speak("tax_captain", "fall", true)


func stand_down() -> void:
	angry = false
	remove_from_group("enemies")
	collision_layer = 0
	hp = max_hp
	_update_bar()
	_set_state(State.IDLE)


func busy() -> bool:
	return foe != null


func _player_safe() -> bool:
	return false


func _player_hidden() -> bool:
	return false


## Around houses and walls while both are in the village.
func _way_to(at: Vector2) -> Vector2:
	if world.in_safe_zone(at) and world.in_safe_zone(global_position) and not world._clear_between(global_position, at):
		_route_age += get_physics_process_delta_time()
		if _route_age > 0.4 or _route.is_empty():
			_route_age = 0.0
			_route = world.route(global_position, at)
		while _route.size() > 1 and _route[0].distance_to(global_position) < 9.0:
			_route.pop_front()
		return (_route[0] - global_position).normalized()
	_route.clear()
	return super._way_to(at)


func _physics_process(delta: float) -> void:
	_bubble_for -= delta
	_bubble.visible = _bubble_for > 0.0 and (state != State.DEAD or _last_words)
	if _bubble.visible:
		_bubble.position = Vector2(-_bubble.size.x * 0.25, -tall() - 6.0 - _bubble.size.y * 0.5)
	if angry or state == State.DEAD:
		super._physics_process(delta)
		return
	_t += delta
	_cooldown = maxf(0.0, _cooldown - delta)
	walking = false
	_guard(delta)


## Looks out for beasts, and deals with one.
func _guard(delta: float) -> void:
	if foe != null and (not is_instance_valid(foe) or not foe.is_alive() or foe.global_position.distance_to(global_position) > SIGHT * 2.2):
		foe = null
		_swing = -1.0
	if foe == null and world.player != null and world.player.position.distance_to(position) < UNSEEN:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e is Boss or e is Soldier or not e.is_alive() or e.global_position.distance_to(global_position) > SIGHT:
				continue
			if foe == null or e.global_position.distance_to(global_position) < foe.global_position.distance_to(global_position):
				foe = e
	if foe == null:
		_pose()
		return
	var to: Vector2 = foe.global_position - global_position
	_look = to
	if _swing >= 0.0:
		var before := _swing
		_swing += delta
		if before < float(data.windup) and _swing >= float(data.windup):
			AudioManager.play_sfx(&"swing", 0.2)
			if to.length() < float(data.attack_range) + foe.radius + 14.0:
				foe.take_hit(maxi(6, foe.max_hp / 3 + 1), false, global_position, 50.0, 0.3, {"ally": true})
		if _swing > float(data.windup) + 0.45:
			_swing = -1.0
			_cooldown = 0.35
	elif to.length() > float(data.attack_range) * 0.8 + foe.radius * 0.5:
		walk_to(foe.global_position, delta, 1.5)
		return
	elif _cooldown <= 0.0:
		_swing = 0.0
	_pose()


## One step towards `at`. True once he is there.
func walk_to(at: Vector2, delta: float, haste := 1.0) -> bool:
	var to := at - position
	var step := float(data.speed) * haste * delta
	if to.length() <= step:
		position = at
		_pose()
		return true
	position += to.normalized() * step
	_look = to
	walking = true
	_pose()
	return false


func face(dir: Vector2) -> void:
	_look = dir
	_pose()


## Which row shows someone looking this way.
func _row() -> int:
	var d := _look.normalized()
	if absf(d.x) < 0.3:
		return 0 if d.y >= 0.0 else 1
	if absf(d.y) < 0.38:
		return 2
	return 3 if d.y > 0.0 else 4


func _pose() -> void:
	var at := int(_t / 0.17) % 8
	if _swing >= 0.0:
		at = _blow(_swing, float(data.windup), 0.45)
	elif walking:
		at = 8 + int(_t / 0.12) % 8
	_draw_at(at)


func _blow(time: float, windup: float, rest: float) -> int:
	var share: Array = data.share[[0, 1, 2, 0, 1][_row()]]
	if time < windup:
		return 16 + int(time / windup * share[0])
	return 16 + mini(7, share[0] + int((time - windup) / rest * (8 - share[0])))


func _draw_at(at: int) -> void:
	_sprite.frame = _row() * 32 + at
	_sprite.flip_h = _look.x < 0.0 and _row() >= 2
	_colour()


func _show(clip: String, at: int) -> void:  # only the fall still comes this way
	if clip == "death":
		_draw_at(24 + clampi(at, 0, 7))


func _animate() -> void:
	match state:
		State.WINDUP:
			_look = _attack_dir
			_draw_at(_blow(_state_time, float(data.windup) + 0.001, 0.5))
		State.ATTACK:
			_draw_at(_blow(float(data.windup) + _state_time, float(data.windup), 0.5))
		State.RECOVER:
			var time := _attack_time() + _state_time
			_draw_at(_blow(float(data.windup) + time, float(data.windup), 0.5) if time < 0.5 else int(_t / 0.17) % 8)
		State.IDLE:
			_draw_at(int(_t / 0.17) % 8)
		_:
			var goes := velocity.length() > 8.0 and _held < 0.12
			if goes:
				_look = velocity
			_draw_at((8 + int(_t / 0.1) % 8) if goes else int(_t / 0.17) % 8)


func cry(_kind: String, _pitch := 1.0) -> void:
	pass  # men have no beast's voice
