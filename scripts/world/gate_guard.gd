class_name GateGuard
extends Node2D
## One of the four at a gate while it is attacked (gate_attack.gd). They stand in for the
## citizen who keeps that gate, fight whatever comes near it, each with the weapon of
## their gate, and go down on one knee when they are beaten. After the fight they get up.
## Monsters strike at them as they strike at the hero: whoever is in the group "allies" can.

const PACE := 62.0
const STEP := 0.085  # seconds for each picture of a blow
const HITS_AT := 3  # the picture in which it lands
const REST := 0.75
const ROAMS := 120.0  # how far from their post they go for a foe
const SHARE := 0.075  # what one blow takes from a foe
const KEEPS := 40.0  # the room they leave each other

var who: Citizen
var world: Node
var attack: GateAttack
var post := Vector2.ZERO
var rig: CharacterRig
var hp := 1
var max_hp := 1
var foe: Enemy
var _reach := 30.0
var _blow := -1.0  # seconds into a blow
var _rest := 0.0
var _bar: ColorRect
var _bubble: PanelContainer
var _bubble_for := 0.0


static func stand_in(citizen: Citizen, at: Vector2, health: int, by: GateAttack) -> GateGuard:
	var g := GateGuard.new()
	g.who = citizen
	g.world = by.world
	g.attack = by
	g.position = at
	g.post = at
	g.max_hp = health
	g.hp = health
	return g


func _ready() -> void:
	add_to_group("allies")
	if shoots():
		_reach = 170.0
	add_child(Fx.shadow(0.75))
	rig = CharacterRig.new()
	add_child(rig)
	rig.paint_folk(who.def.look, who.npc_id)
	var back := ColorRect.new()
	back.color = Color(0.05, 0.05, 0.06, 0.85)
	back.position = Vector2(-13, -57)
	back.size = Vector2(26, 4)
	back.z_index = 20
	add_child(back)
	_bar = ColorRect.new()
	_bar.color = Color("7fae6a")
	_bar.position = Vector2(1, 1)
	back.add_child(_bar)
	_bubble = Npc.make_bubble()
	add_child(_bubble)
	_show_health()


func shoots() -> bool:
	return who.def.look == "gate_guard_south"


func is_alive() -> bool:
	return hp > 0


func fights() -> bool:
	return hp > 0


func is_invulnerable() -> bool:
	return hp <= 0


func say(line: String, seconds := 2.8) -> void:
	(_bubble.get_child(0) as Label).text = line
	_bubble.size = Vector2.ZERO
	_bubble_for = seconds


func take_damage(blow: float, _from: Vector2, _spell := false) -> int:
	if hp <= 0:
		return 0
	var amount := maxi(1, int(blow * randf_range(0.85, 1.15)))
	hp = maxi(0, hp - amount)
	_show_health()
	Fx.text(world.fx_layer, global_position + Vector2(0, -52), str(amount), Color("d8c9a0"))
	AudioManager.play_sfx(&"hit", 0.2)
	if hp == 0:
		foe = null
		_blow = -1.0
		rig.moving = false
		rig.kneel(true)
		_bar.get_parent().visible = false
		say(["Go on without me!", "I need a moment!", "My knee! Hold the gate!"].pick_random())
	return amount


## It is over: whoever knelt gets up again.
func get_up() -> void:
	hp = max_hp
	foe = null
	rig.kneel(false)
	_bar.get_parent().visible = false


func _show_health() -> void:
	_bar.size = Vector2(24.0 * hp / max_hp, 2)


func _physics_process(delta: float) -> void:
	_bubble_for -= delta
	_bubble.visible = _bubble_for > 0.0
	if _bubble.visible:
		_bubble.position = Vector2(-_bubble.size.x * 0.25, -60.0 - _bubble.size.y * 0.5)
	if hp <= 0:
		return
	_make_room(delta)
	if _blow >= 0.0:
		var before := int(_blow / STEP)
		_blow += delta
		if before < HITS_AT and int(_blow / STEP) >= HITS_AT:
			_land()
		if _blow > STEP * 8.0:
			_blow = -1.0
			_rest = REST * randf_range(0.8, 1.2)
		return
	_rest -= delta
	if foe == null or not is_instance_valid(foe) or not foe.is_alive():
		foe = attack.foe_for(self)
	if foe == null or foe.global_position.distance_to(post) > _reach + ROAMS:  # each keeps to their own part of the line
		foe = null
		_walk(post, delta, 3.0)
		if not rig.moving:
			rig.face(attack.outward())
		return
	var off := foe.global_position - global_position
	if off.length() < _reach + foe.radius:
		rig.moving = false
		rig.face(Vector2(signf(off.x) if off.x != 0.0 else 1.0, 0))
		if _rest <= 0.0:
			_blow = 0.0
			rig.fight(STEP)
		return
	_walk(foe.global_position, delta, _reach)


## One step, around the others and never into a wall.
func _walk(to: Vector2, delta: float, near: float) -> void:
	var way := to - position
	rig.moving = way.length() > near
	if not rig.moving:
		return
	var dir := way.normalized()
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var next: Vector2 = position + dir.rotated(turn) * minf(PACE * delta, way.length())
		if world.is_walkable(next):
			position = next
			rig.face(dir.rotated(turn))
			return
	rig.moving = false


## Nobody stands in somebody else, neither in a friend nor in a foe that jumped at them.
func _make_room(delta: float) -> void:
	var push := Vector2.ZERO
	for g: GateGuard in attack.guards:
		push += _off(g, KEEPS)
	for e in attack.foes:
		if is_instance_valid(e) and e.is_alive():
			push += _off(e, e.radius + 20.0) * 1.5
	var next := position + push.limit_length(1.0) * PACE * 0.9 * delta
	if push != Vector2.ZERO and world.is_walkable(next):
		position = next


func _off(other: Node2D, room: float) -> Vector2:
	var off := position - other.global_position
	if other == self or off.length() >= room:
		return Vector2.ZERO
	return (off if off.length() > 0.5 else Vector2.from_angle(get_index())).normalized() * (1.0 - off.length() / room)


func _land() -> void:
	if foe == null or not is_instance_valid(foe) or not foe.is_alive():
		return
	if shoots():
		AudioManager.play_sfx(&"bow", 0.15)
		_bolt(foe)
		return
	AudioManager.play_sfx(&"swing", 0.2)
	if foe.global_position.distance_to(global_position) < _reach + foe.radius + 16.0:
		_strike(foe)


## A foe the hero has struck too stays the hero's, whoever ends it.
func _strike(at: Enemy) -> void:
	var opts := {"minion": true}
	if not at.met_the_hero:
		opts.ally = true
	at.take_hit(maxi(1, int(at.max_hp * SHARE * randf_range(0.8, 1.2))), false, global_position, 10.0, 0.0, opts)
	at.provoke(self)


func _bolt(at: Enemy) -> void:
	var bolt := Line2D.new()
	bolt.points = PackedVector2Array([Vector2(-7, 0), Vector2(5, 0)])
	bolt.width = 1.6
	bolt.default_color = Color("d9ff9a")
	var from := global_position + Vector2(0, -30)
	var to := at.global_position + Vector2(0, -at.tall() * 0.45)
	bolt.position = from
	bolt.rotation = (to - from).angle()
	world.fx_layer.add_child(bolt)
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "position", to, from.distance_to(to) / 420.0)
	tw.tween_callback(func() -> void:
		if is_instance_valid(at) and at.is_alive() and is_instance_valid(self):
			_strike(at)
		bolt.queue_free())
