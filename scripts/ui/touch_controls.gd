class_name TouchControls
extends Control
## The controls for fingers. On the left a free joystick: it appears under the
## thumb wherever that lands, follows it, turns any way, and is gone the moment
## the thumb lifts. On the right the attack (hold it), the skills (tap to aim at
## the nearest foe, or pull and let go to aim by hand), dodge, potion, and one
## button for whatever is close by.

const STICK := 62.0       # from the middle of the joystick to its rim
const KNOB := 29.0
const DEAD_ZONE := 9.0    # a resting thumb is not a step
const STICK_SIDE := 0.45  # the part of the screen that is the joystick's
const PULL := 90.0        # a skill's button pulled this far aims the farthest
const PULL_FROM := 20.0   # less is a tap
const SLACK := 7.0        # how far beside a button still counts
const BASE := preload("res://assets/ui/touch/stick_base.png")      # its disc is 228 of 256 wide
const DOME := preload("res://assets/ui/touch/stick_knob.png")
const RIM := preload("res://assets/ui/touch/rim.png")               # lies on top of the picture (tools/make_touch_rim.py)
const TURN := preload("res://assets/ui/touch/turn.png")
const INSIDE := 0.86      # the hole of the rim, and a little that lies under it
const CLOSE := {"mana_shield": 0.36}  # the part of a square picture that is shown, from its middle
const CLOSE_UP := 0.44    # the painted border of a square picture stays outside
const LOOSE := 0.66       # a thing without a background stands free within the button
const REST := Vector2(132, -118)  # where the joystick waits, from the bottom left

# name: [middle from the bottom right, radius]
const BUTTONS := {
	"attack": [Vector2(-90, -88), 58.0],
	"skill_0": [Vector2(-227, -70), 37.0],   # the four skills in an arc around the attack
	"skill_1": [Vector2(-210, -154), 37.0],
	"skill_2": [Vector2(-152, -211), 37.0],
	"skill_3": [Vector2(-70, -225), 37.0],
	"dodge": [Vector2(-312, -58), 36.0],     # and the rest in a wider one
	"skill_4": [Vector2(-299, -148), 42.0],
	"turn": [Vector2(-262, -217), 25.0],
	"potion": [Vector2(-216, -268), 30.0],
	"use": [Vector2(-396, -116), 40.0],
}

var hud: GameHud
var world: Node

var _stick_finger := -1
var _stick_at := Vector2.ZERO
var _knob := Vector2.ZERO
var _held := {}  # finger: [button's name, where it went down, where it is]
var _pictures := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	process_mode = Node.PROCESS_MODE_ALWAYS
	_pictures = {"attack": Art.codex("skills/light_ball.png"), "dodge": Art.codex("hud/dodge.png"), "potion": Art.codex("hud/potion.png")}


func _process(_delta: float) -> void:
	visible = InputManager.touch and _playing()
	if not visible:
		let_go()
		return
	for finger in _held:
		if _held[finger][0] == "attack":
			world.player.touch_attack()
	queue_redraw()


func _playing() -> bool:
	return not hud.is_modal() and world.player.is_alive() and not SceneManager.is_dark()


## Forgets every finger, as when a window opens under them.
func let_go() -> void:
	_stick_finger = -1
	_held.clear()
	InputManager.stick = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not InputManager.touch or not _playing():
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_down(event.index, event.position)
		else:
			_up(event.index, event.canceled)
	elif event is InputEventScreenDrag:
		_move(event.index, event.position)


func _down(finger: int, at: Vector2) -> void:
	var on := button_at(at)
	if on != "":
		_held[finger] = [on, at, at]
		get_viewport().set_input_as_handled()
		match on:
			"dodge":
				world.player.touch_dodge()
			"potion":
				world.player.drink_potion()
			"use":
				world.use_nearest()
			"turn":
				world.player.turn_skills()
	elif _stick_finger == -1 and at.x < size.x * STICK_SIDE and not hud.has_button_at(at):
		_stick_finger = finger
		_stick_at = at
		_knob = Vector2.ZERO
		get_viewport().set_input_as_handled()


func _move(finger: int, at: Vector2) -> void:
	if finger == _stick_finger:
		_knob = at - _stick_at
		if _knob.length() > STICK:  # the joystick comes along, so turning back is instant
			_stick_at = at - _knob.limit_length(STICK)
			_knob = _knob.limit_length(STICK)
		var push := clampf((_knob.length() - DEAD_ZONE) / (STICK * 0.7 - DEAD_ZONE), 0.0, 1.0)
		InputManager.stick = _knob.normalized() * push
	elif _held.has(finger):
		_held[finger][2] = at


func _up(finger: int, canceled := false) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		InputManager.stick = Vector2.ZERO
	elif _held.has(finger):
		var on: String = _held[finger][0]
		var pull := _pull(finger)
		_held.erase(finger)
		if on.begins_with("skill_") and not canceled:
			world.player.touch_skill(int(on.trim_prefix("skill_")), pull)


func _pull(finger: int) -> Vector2:
	var way: Vector2 = _held[finger][2] - _held[finger][1]
	return Vector2.ZERO if way.length() < PULL_FROM else (way / PULL).limit_length(1.0)


func middle(on: String) -> Vector2:
	return size + BUTTONS[on][0]


## The button under a finger, or "".
func button_at(at: Vector2) -> String:
	var best := ""
	var least := INF
	for on: String in BUTTONS:
		var off := at.distance_to(middle(on)) - float(BUTTONS[on][1])
		if off < SLACK and off < least and _shown(on):
			best = on
			least = off
	return best


func _shown(on: String) -> bool:
	if on == "use":
		return world.current_interactable != null
	if hud.playing == "game":  # nobody casts spells at blossoms
		return on == "dodge"
	if on == "turn":
		return Progression.sets_in_use().size() > 1
	return not on.begins_with("skill_") or not world.player.ability(int(on.trim_prefix("skill_"))).is_empty()


# --- drawing -------------------------------------------------------------------
func _draw() -> void:
	var held := _stick_finger != -1
	var at := _stick_at if held else Vector2(REST.x, size.y + REST.y)
	var see := 0.9 if held else 0.4
	_disc(BASE, at, STICK * 256.0 / 228.0, Color(1, 1, 1, see))
	_disc(DOME, at + (_knob if held else Vector2.ZERO), KNOB, Color(1, 1, 1, minf(1.0, see + 0.15)))
	for on: String in BUTTONS:
		if _shown(on):
			_draw_button(on)
	for finger in _held:
		var pull := _pull(finger)
		if pull != Vector2.ZERO and str(_held[finger][0]).begins_with("skill_"):
			_draw_aim(pull)


func _draw_button(on: String) -> void:
	var at := middle(on)
	var r: float = BUTTONS[on][1]
	var down := _held.values().any(func(h: Array) -> bool: return h[0] == on)
	var state := hud.slot_state(on)
	draw_circle(at, r * INSIDE, Color(0.07, 0.06, 0.09, 0.96), true, -1.0, true)
	if on == "use":
		_draw_word(world.current_interactable.interact_prompt(), at, r)
	elif on == "turn":
		_disc(TURN, at + Vector2(0, -r * 0.1), r * 0.78, Color.WHITE)
		var used := Progression.sets_in_use()
		for i in used.size():  # which set the buttons show
			var dot := at + Vector2((i - (used.size() - 1) / 2.0) * r * 0.3, r * 0.6)
			draw_circle(dot, r * 0.1, Palette.GOLD if used[i] == Progression.skill_set() else Palette.ASHEN, true, -1.0, true)
	else:
		var tint := Color.WHITE if state.usable else Color(0.45, 0.45, 0.6)
		if on.begins_with("skill_"):
			var id := str(world.player.ability(int(on.trim_prefix("skill_"))).id)
			_draw_round(Art.skill_icon(id), at, r * INSIDE, tint, CLOSE.get(id, CLOSE_UP))
		elif on == "attack":
			_draw_round(_pictures.attack, at, r * INSIDE, tint, CLOSE_UP)
		elif _pictures[on] != null:
			_disc(_pictures[on], at, r * LOOSE, tint)
		if state.left > 0.02:  # a dark slice that closes as it comes back
			var slice := PackedVector2Array([at])
			for i in 33:
				slice.append(at + Vector2.UP.rotated(-TAU * state.left * i / 32.0) * r * INSIDE)
			draw_colored_polygon(slice, Color(0.02, 0.02, 0.03, 0.68))
	_disc(RIM, at, r, Color(1.35, 1.25, 1.05) if down else Color.WHITE)


## What can be done here, as large as the button allows.
func _draw_word(word: String, at: Vector2, r: float) -> void:
	var font := UITheme.FONT_HEADING
	var size_ := 17
	var room := r * INSIDE * 2.0 - 8.0
	while size_ > 10 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > room:
		size_ -= 1
	var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	draw_string(font, at + Vector2(-wide / 2.0, size_ * 0.36), word, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, Palette.GOLD)


## A square picture cut to the round hole of a button.
## `part_shown` is half the side of the part that is seen (0.5 is all of it).
func _draw_round(tex: Texture2D, at: Vector2, r: float, tint: Color, part_shown: float) -> void:
	if tex == null:
		return
	var rim := PackedVector2Array()
	var part := PackedVector2Array()
	for i in 48:
		var way := Vector2.from_angle(TAU * i / 48.0)
		rim.append(at + way * r)
		part.append(Vector2(0.5, 0.5) + way * part_shown)
	draw_colored_polygon(rim, tint, part, tex)


func _disc(art: Texture2D, at: Vector2, half: float, tint: Color) -> void:
	draw_texture_rect(art, Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, tint)


## Where a pulled skill will go.
func _draw_aim(pull: Vector2) -> void:
	var from: Vector2 = get_viewport().get_canvas_transform() * (world.player.global_position + Vector2(0, -14))
	var to: Vector2 = from + pull * Player.TOUCH_REACH * world.camera.zoom.x
	draw_line(from + pull.normalized() * 34.0, to, Color(Palette.GOLD, 0.55), 4.0, true)
	draw_circle(to, 16.0, Color(Palette.GOLD, 0.7), false, 3.0, true)
