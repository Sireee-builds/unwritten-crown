class_name SpellBook
extends Sprite2D
## The Necromancer's book. It opens beside them with the first spell, hovers and
## burns while they fight, and shuts when they stop.

const RATE := 20.0
const STAYS := 1.8
const PLACE := [Vector2(17, -24), Vector2(16, -28), Vector2(18, -22)]  # facing down, up, side

var _open := 0.0  # 0 is away, 8 is open
var _wanted := 0.0
var _t := 0.0


func _ready() -> void:
	texture = load("res://assets/fx/spellbook.png")
	hframes = 16
	visible = false
	Hd.fit(self, 2.4)
	show_behind_parent = true  # the hand that casts goes over the page


func open() -> void:
	_wanted = STAYS


func is_open() -> bool:
	return _wanted > 0.0


func _process(delta: float) -> void:
	_t += delta
	_wanted -= delta
	_open = move_toward(_open, 8.0 if _wanted > 0.0 else 0.0, RATE * delta)
	visible = _open > 0.0
	if not visible:
		return
	frame = int(_open) if _open < 8.0 else 8 + int(_t * 12.0) % 8
	var rig: CharacterRig = get_parent().rig
	var left := rig.facing == CharacterRig.Facing.LEFT
	var place: Vector2 = PLACE[rig._row()]
	position = Vector2(-place.x if left else place.x, place.y + sin(_t * 3.0) * 1.5)
	modulate.a = get_parent().rig.modulate.a
