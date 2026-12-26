class_name Couple
extends Node2D
## Two people who dance with each other at a festival, or one who dances alone. Both walk
## to their place by themselves; there they step up to each other, take hands, dance for a
## while, let go and rest. The pictures are assets/environments/festivals/dance_NAME.png and
## data/festival_dances.json (tools/pack_dances.py).

enum { APART, STEP_UP, TAKE_HANDS, DANCE, LET_GO, STEP_BACK }

const BOOK := "res://data/festival_dances.json"
const FRAMES := 16
const HANDS := 9  # pictures of taking hands
const BESIDE := 20.0  # how far from the middle each waits: people keep that much room
const PACE := 20.0
const SPEED := 9.0  # pictures in a second
const ROUND := 15.0  # seconds for one time round, for those who dance round something

var festival: Festival
var id := ""
var who: Array = []  # their ids
var people: Array[Npc] = []
var clip := ""
var state := APART
var ring := Vector2.ZERO  # half width and height of the way round; zero: on the spot
var _middle := Vector2.ZERO
var _start := 0.0  # where on the way round
var _turn := 0.0
var _spec: Dictionary
var _picture: Sprite2D
var _at := 0.0  # which picture
var _rounds := 0  # how often the dance is still to be danced
var _rest := 0.0
var _home := Vector2.ZERO


static func create(f: Festival, name_: String, dance: String, at: Vector2, round_ := Vector2.ZERO, start := 0.0) -> Couple:
	var c := Couple.new()
	c.festival = f
	c.id = name_
	c.name = "Dance_" + name_
	c._spec = GameData.load_json(BOOK)[name_]
	c.who = c._spec.who
	c.clip = dance
	c.ring = round_
	c._middle = at
	c._start = start
	c._turn = start
	c._home = c._on_ring() if round_ != Vector2.ZERO else at
	c.position = c._home
	c._rest = randf_range(0.0, 3.0)
	return c


func _ready() -> void:
	_picture = Sprite2D.new()
	_picture.texture = load(Festival.ART % ("dance_" + id))
	_picture.centered = false
	_picture.region_enabled = true
	Hd.fit(_picture, CharacterRig.FOLK_DOTS)
	_picture.offset = Vector2(-_spec.cell[0] / 2.0, -_spec.foot)
	_picture.visible = false
	add_child(_picture)


## Where this one of them waits: [x, y, facing].
func place_of(person: String) -> Array:
	if who.size() == 1:
		return [_home.x, _home.y, "right" if id == "solo_coat" else "down"]
	var left: bool = who[0] == person
	return [_home.x + (-BESIDE if left else BESIDE), _home.y, "right" if left else "left"]


func _on_ring() -> Vector2:
	return _middle + Vector2(cos(_turn * TAU), sin(_turn * TAU)) * ring


## Room that others leave them.
func covers(spot: Vector2) -> bool:
	return absf(spot.x - _middle.x) < 52.0 + ring.x and absf(spot.y - _middle.y) < 34.0 + ring.y


func _all_there() -> bool:
	if people.is_empty():
		for n: Npc in get_tree().get_nodes_in_group("npcs"):
			if n.npc_id in who and not n is Guest:
				people.append(n)
		if people.size() > 1 and people[0].npc_id != who[0]:
			people.reverse()
	return people.size() == who.size() and people.all(func(n: Npc) -> bool:
		var place := place_of(n.npc_id)
		return n.visible and n.room == "" and n.dances == null and n._with == null and n._path.is_empty() and n.position.distance_to(Vector2(place[0], place[1])) < 6.0)


## One of them has to go, at once.
func scatter() -> void:
	if state == APART:
		return
	state = APART
	_rest = randf_range(4.0, 8.0)
	_picture.visible = false
	for n in people:
		n.dances = null
		n.rig.visible = true
		n.rig.moving = false


## Somebody wants a word: they stop after this round.
func tire() -> void:
	_rounds = 0


func _physics_process(delta: float) -> void:
	match state:
		APART:
			_rest -= delta
			if _rest <= 0.0 and festival.is_dancing() and _all_there():
				for n in people:
					n.dances = self
				state = STEP_UP
		STEP_UP:
			if _walk(delta, _spec.at):
				_show(TAKE_HANDS if who.size() > 1 else DANCE)
		TAKE_HANDS:
			_at += delta * SPEED
			if _at >= HANDS:
				_show(DANCE)
		DANCE:
			_at += delta * SPEED
			if ring != Vector2.ZERO:
				_turn = fposmod(_turn + delta / ROUND, 1.0)
				position = _on_ring()
				people[0].position = position
				_picture.flip_h = id == "solo_coat" and sin(_turn * TAU) > 0.0
			if _at >= FRAMES:
				_at -= FRAMES
				_rounds -= 1
				if _rounds < 0 or not festival.is_dancing():
					_show(LET_GO if who.size() > 1 else STEP_BACK)
		LET_GO:
			_at += delta * SPEED
			if _at >= HANDS:
				_show(STEP_BACK)
		STEP_BACK:
			if _walk(delta, [-BESIDE, BESIDE] if who.size() > 1 else [0.0]):
				scatter()
				_rest = randf_range(7.0, 16.0)
				for n in people:
					n._wait = 2.0
	if _picture.visible:
		var row := "take" if state in [TAKE_HANDS, LET_GO] else clip
		var i := mini(int(_at), (HANDS if row == "take" else FRAMES) - 1)
		if state == LET_GO:
			i = HANDS - 1 - i
		_picture.region_rect = Rect2(i * _spec.cell[0], _spec.rows[row] * _spec.cell[1], _spec.cell[0], _spec.cell[1])


func _show(next: int) -> void:
	state = next
	_at = 0.0
	if next == DANCE:
		_rounds = randi_range(7, 12)
	var drawn := next != STEP_BACK
	_picture.visible = drawn
	for n in people:
		n.rig.visible = not drawn
		n.rig.moving = false


## Towards these places left and right of the middle, eyes on each other.
func _walk(delta: float, places: Array) -> bool:
	var there := true
	for i in people.size():
		var n := people[i]
		var to := position + Vector2(float(places[i]), 0.0)
		n.position = n.position.move_toward(to, PACE * delta)
		n.rig.moving = n.position != to
		if people.size() > 1:
			n.rig.face(Vector2.RIGHT if i == 0 else Vector2.LEFT)
		else:
			n.rig.face(Vector2.RIGHT if id == "solo_coat" else Vector2.DOWN)
		there = there and n.position == to
	return there


func _exit_tree() -> void:
	scatter()
