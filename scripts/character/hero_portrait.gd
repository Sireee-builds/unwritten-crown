class_name HeroPortrait
extends Node2D
## The large hero on the character creation screen (tools/hero_portrait.py):
## breathes, and shows the class's attack when chosen and every few seconds.
## The origin is between the feet.

const FOLDER := "res://assets/hero/portrait_%s_1/"  # boy or girl
const CELL := 512.0
const FEET := Vector2(256, 488)
const BREATH := 0.85  # seconds for each half
const REST := 3.2  # seconds between attacks
## Seconds on each frame of the attack (frames 1-8, then any on the way back).
const TIMES := {
	"warrior": [[1, 0.13], [2, 0.12], [3, 0.16], [4, 0.09], [5, 0.12], [6, 0.12], [7, 0.13], [8, 0.4]],
	"archer": [[1, 0.13], [2, 0.13], [3, 0.14], [4, 0.13], [5, 0.13], [6, 0.13], [7, 0.32], [8, 0.45], [3, 0.14], [2, 0.13], [1, 0.13]],
	"mage": [[1, 0.13], [2, 0.16], [3, 0.12], [4, 0.24], [5, 0.16], [6, 0.18], [7, 0.16], [8, 0.18]],
	"assassin": [[1, 0.12], [2, 0.12], [3, 0.12], [4, 0.18], [5, 0.12], [6, 0.18], [7, 0.16], [8, 0.18]],
	"paladin": [[1, 0.14], [2, 0.14], [3, 0.2], [4, 0.11], [5, 0.15], [6, 0.18], [7, 0.18], [8, 0.4]],
}

## Hers, where the drawings ask for another order.
const GIRL_TIMES := {
	"warrior": [[1, 0.14], [2, 0.12], [3, 0.16], [4, 0.1], [5, 0.12], [6, 0.12], [7, 0.13], [8, 0.4]],
	"archer": [[1, 0.14], [2, 0.14], [3, 0.14], [4, 0.13], [5, 0.13], [6, 0.13], [7, 0.32], [8, 0.4], [1, 0.16]],
}

var class_id := ""
var hero := ""

var _sprite := Sprite2D.new()
var _time := 0.0
var _attack := -1.0  # seconds into the attack, below zero while standing


func _init() -> void:
	_sprite.centered = false
	_sprite.offset = -FEET
	_sprite.hframes = 5
	_sprite.vframes = 2
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)


## Shows the boy or the girl with the class's weapon. A change shows its attack.
func show_hero(who: String, id: String) -> void:
	if id == class_id and who == hero:
		return
	class_id = id
	hero = who
	_sprite.texture = load(FOLDER % who + id + ".png")
	_time = 0.0
	_attack = -0.25  # a short look at them first
	_draw_frame()


func is_attacking() -> bool:
	return _attack >= 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or class_id == "":
		return
	if _attack > -1.0:
		_attack += delta
	else:
		_time += delta
		if _time >= REST:
			_time = 0.0
			_attack = 0.0
	_draw_frame()


func _draw_frame() -> void:
	if _attack >= 0.0:
		var left := _attack
		var times: Array = GIRL_TIMES.get(class_id, TIMES[class_id]) if hero == "girl" else TIMES[class_id]
		for step: Array in times:
			left -= float(step[1])
			if left < 0.0:
				_sprite.frame = step[0]
				return
		_attack = -1.0
		_time = 0.0
	_sprite.frame = 9 if fmod(_time, BREATH * 2.0) > BREATH else 0
