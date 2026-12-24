class_name HeroPortrait
extends Node2D
## The large hero on the character creation screen (tools/hero_portrait.py):
## in worn-out clothes, breathing, and throwing a ball of light when chosen and
## every few seconds.
## The origin is between the feet.

const SHEET := "res://assets/hero/portrait_village/%s.png"  # boy or girl
const CELL := 512.0
const FEET := Vector2(256, 488)
const BREATH := 0.85  # seconds for each half
const REST := 3.2  # seconds between attacks
## Seconds on each frame of the attack (frames 1-8, then any on the way back).
const TIMES := [[1, 0.13], [2, 0.16], [3, 0.12], [4, 0.24], [5, 0.16], [6, 0.18], [7, 0.16], [8, 0.18]]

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


## Shows the boy or the girl. A change shows their magic.
func show_hero(who: String) -> void:
	if who == hero:
		return
	hero = who
	_sprite.texture = load(SHEET % who)
	_time = 0.0
	_attack = -0.25  # a short look at them first
	_draw_frame()


func is_attacking() -> bool:
	return _attack >= 0.0


func _process(delta: float) -> void:
	if not is_visible_in_tree() or hero == "":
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
		for step: Array in TIMES:
			left -= float(step[1])
			if left < 0.0:
				_sprite.frame = step[0]
				return
		_attack = -1.0
		_time = 0.0
	_sprite.frame = 9 if fmod(_time, BREATH * 2.0) > BREATH else 0
