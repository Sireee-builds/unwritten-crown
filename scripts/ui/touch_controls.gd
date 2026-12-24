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
const RING := preload("res://assets/ui/touch/button.png")          # its disc is 98 of 128 wide
const INSIDE := 0.7       # how much of a button lies within its ring
const REST := Vector2(132, -118)  # where the joystick waits, from the bottom left

# name: [middle from the bottom right, radius]
const BUTTONS := {
	"attack": [Vector2(-92, -90), 56.0],
	"skill_0": [Vector2(-212, -66), 37.0],
	"skill_1": [Vector2(-198, -142), 37.0],
	"skill_2": [Vector2(-141, -196), 37.0],
	"skill_3": [Vector2(-64, -208), 37.0],
	"skill_4": [Vector2(-232, -226), 42.0],
	"dodge": [Vector2(-294, -58), 35.0],
	"potion": [Vector2(-146, -278), 32.0],
	"use": [Vector2(-300, -146), 42.0],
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
	_disc(RING, at, r * 128.0 / 98.0, Color(1.35, 1.25, 1.05) if down else Color(1, 1, 1, 0.94))
	if on == "use":
		var font := UITheme.FONT_HEADING
		var word: String = world.current_interactable.interact_prompt()
		var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, at + Vector2(-wide / 2.0, 6), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Palette.GOLD)
	else:
		var tex: Texture2D = _pictures.get(on)
		if on.begins_with("skill_"):
			tex = Art.skill_icon(str(world.player.ability(int(on.trim_prefix("skill_"))).id))
		if tex != null:
			_draw_round(tex, at, r * INSIDE, Color.WHITE if state.usable else Color(0.45, 0.45, 0.6))
		if state.left > 0.0:  # a dark slice that closes as it comes back
			var rim := PackedVector2Array([at])
			for i in 33:
				rim.append(at + Vector2.UP.rotated(-TAU * state.left * i / 32.0) * r * INSIDE)
			if state.left > 0.02:
				draw_colored_polygon(rim, Color(0.02, 0.02, 0.03, 0.68))


## A square picture cut to the round hole of a button.
func _draw_round(tex: Texture2D, at: Vector2, r: float, tint: Color) -> void:
	var rim := PackedVector2Array()
	var part := PackedVector2Array()
	for i in 40:
		var way := Vector2.from_angle(TAU * i / 40.0)
		rim.append(at + way * r)
		part.append(Vector2(0.5, 0.5) + way * 0.48)
	draw_colored_polygon(rim, tint, part, tex)


func _disc(art: Texture2D, at: Vector2, half: float, tint: Color) -> void:
	draw_texture_rect(art, Rect2(at - Vector2.ONE * half, Vector2.ONE * half * 2.0), false, tint)


## Where a pulled skill will go.
func _draw_aim(pull: Vector2) -> void:
	var from: Vector2 = get_viewport().get_canvas_transform() * (world.player.global_position + Vector2(0, -14))
	var to: Vector2 = from + pull * Player.TOUCH_REACH * world.camera.zoom.x
	draw_line(from + pull.normalized() * 34.0, to, Color(Palette.GOLD, 0.55), 4.0, true)
	draw_circle(to, 16.0, Color(Palette.GOLD, 0.7), false, 3.0, true)
