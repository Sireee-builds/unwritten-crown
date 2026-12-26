class_name Tutorial
extends PanelContainer
## The first lesson: one small card at a time, near the foot of the screen. Each
## asks for one thing and turns by itself once the player has done it. Nothing
## stops while it is up, and it can be skipped at any time.

const WIDE := 440.0
const LAST_FOR := 16.0  # seconds the farewell stays
const PRAISE_FOR := 1.4  # and "Well done."

var world: Node2D
var hud: GameHud
var step := -1

var _steps: Array = []  # {id, title, keys, text, done}
var _kicker: Label
var _title: Label
var _caps: HBoxContainer
var _text: Label
var _skip: Button
var _from := Vector2.ZERO
var _walked := 0.0
var _since := 0.0
var _done_for := -1.0  # seconds since the step was done, -1 while it is not
var _cast := false
var _guided := false
var _said := false  # the voice has read this card


func _ready() -> void:
	name = "Tutorial"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Art.frame("tooltip", 10.0, 20.0, 12.0)
	if frame != null:
		add_theme_stylebox_override("panel", frame)
	custom_minimum_size.x = WIDE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_title = UIBuild.label("", &"GoldLabel")
	_title.add_theme_font_size_override("font_size", 18)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_kicker = UIBuild.label("", &"MutedLabel")
	_kicker.add_theme_font_size_override("font_size", 13)
	head.add_child(_kicker)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	_caps = HBoxContainer.new()
	_caps.add_theme_constant_override("separation", 4)
	_caps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_caps)
	_text = UIBuild.label("", &"", true)
	_text.add_theme_font_size_override("font_size", 15)
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_text)
	_skip = Button.new()
	_skip.name = "Skip"
	_skip.flat = true
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	_skip.add_theme_font_size_override("font_size", 13)
	_skip.pressed.connect(_close)
	AudioManager.wire_button(_skip, &"ui_back")
	box.add_child(_skip)
	_steps = _plan()
	world.player.ability_used.connect(_on_cast)
	world.guide.changed.connect(_on_guide)
	InputManager.touch_changed.connect(_again)
	InputManager.binding_changed.connect(_on_binding)
	minimum_size_changed.connect(_place, CONNECT_DEFERRED)
	get_viewport().size_changed.connect(_place)
	_go_on()


func _on_cast(_index: int) -> void:
	_cast = true


func _on_guide() -> void:
	_guided = _guided or world.guide.walking()


func _on_binding(_action: StringName) -> void:
	_again()


## The same lesson in the words for keys, or for fingers.
func _plan() -> Array:
	var fingers := InputManager.touch
	var key := func(a: StringName) -> String: return GameHud._key(a)
	var p: Player = world.player
	var out := [
		{"id": "walk", "title": "Walk", "keys": [] if fingers else [&"move_up", &"move_left", &"move_down", &"move_right"].map(key),
			"text": "Put your left thumb on the left half of the screen and push the way you want to go." if fingers else "Walk around a little.",
			"done": func() -> bool: return _walked > 110.0},
		{"id": "dodge", "title": "Dodge", "keys": [] if fingers else [key.call(&"dodge")],
			"text": "Tap the small round button with the rolling figure. A roll takes you out of the way of a blow." if fingers else "Roll out of the way. While you roll, nothing can hurt you.",
			"done": func() -> bool: return p.state == Player.State.DODGE},
		{"id": "attack", "title": "Attack", "keys": [] if fingers else [key.call(&"attack")],
			"text": "Hold the big round button with the light. You throw at the nearest foe by yourself." if fingers else "Click to throw a ball of light. It flies to where the mouse points.",
			"done": func() -> bool: return p.cooldown_left("basic") > 0.0},
	]
	if not p.ability(0).is_empty():
		out.append({"id": "cast", "title": "Cast %s" % str(p.ability(0).name), "keys": [] if fingers else [key.call(&"skill_1")],
			"text": "Tap a skill to use it on the nearest foe, or pull it to aim yourself, then let go. Skills cost blue mana." if fingers else "Your first skill. Skills hit harder, but they cost blue mana, and mana comes back slowly.",
			"done": func() -> bool: return _cast})
	if QuestManager.ids_in_state(QuestManager.State.ACTIVE).is_empty():
		out.append({"id": "quest", "title": "Take a quest", "keys": [] if fingers else [key.call(&"interact")],
			"text": "A gold mark over somebody means a quest. Go close to them, tap the gold button, and accept." if fingers else "A gold mark over somebody means a quest. Go close to them, press the key, and accept.",
			"done": func() -> bool: return not QuestManager.ids_in_state(QuestManager.State.ACTIVE).is_empty()})
	out.append_array([
		{"id": "way", "title": "Let your feet find the way", "keys": [] if fingers else [key.call(&"walk_to_quest")],
			"text": "Your quest is on the right, under the small map. %s and you walk to it by yourself. To stop, just take a step of your own." % ("Tap it" if fingers else "Click it, or press the key,"),
			"done": func() -> bool: return _guided},
		{"id": "bag", "title": "Your bag", "keys": [] if fingers else [key.call(&"inventory")],
			"text": "Open the bag, the first button at the top. What you find lands in it, and you change your equipment there." if fingers else "Open your bag. What you find lands in it, and you change your equipment there.",
			"done": func() -> bool: return hud._bag.visible},
		{"id": "map", "title": "The map", "keys": [] if fingers else [key.call(&"world_map")],
			"text": "Open the map with its button at the top. Quests, shops and bosses are marked on it." if fingers else "Open the map. Quests, shops and bosses are marked on it.",
			"done": func() -> bool: return hud._map.visible},
		{"id": "end", "title": "Now you know enough", "keys": [] if fingers else [key.call(&"quick_heal")],
			"text": "%s when you are hurt. The gates of the village shut at six in the evening, so be home by then. Good luck!" % ("Tap the flask" if fingers else "Drink a potion"),
			"done": func() -> bool: return _since > LAST_FOR},
	])
	return out


func _again() -> void:
	_steps = _plan()
	step = mini(step, _steps.size() - 1)
	_show()


func _go_on() -> void:
	step += 1
	if step >= _steps.size():
		_close()
		return
	_from = world.player.position
	_walked = 0.0
	_since = 0.0
	_done_for = -1.0
	_cast = false
	_guided = false
	_said = false
	_show()


func _show() -> void:
	var s: Dictionary = _steps[step]
	var last := step == _steps.size() - 1
	_kicker.text = "" if last else "Lesson %d of %d" % [step + 1, _steps.size() - 1]
	_title.text = s.title
	_text.text = s.text
	_text.remove_theme_color_override("font_color")
	_skip.text = "Close" if last else "Skip the lessons"
	for c in _caps.get_children():
		_caps.remove_child(c)
		c.queue_free()
	for cap: String in s["keys"]:
		_caps.add_child(DialogueBox.key_cap(cap))
	_caps.visible = not s["keys"].is_empty()
	_place()


## In the middle, over the skill bar; for fingers at the foot, between the thumbs.
func _place() -> void:
	size = Vector2(WIDE, 0)
	var room := get_viewport_rect().size
	position = Vector2((room.x - size.x) / 2.0, room.y - size.y - (14.0 if InputManager.touch else 92.0)).round()
	if InputManager.touch:  # clear of the attack button and its skills
		position.x = roundf(minf(position.x, room.x - 345.0 - size.x))


func _process(delta: float) -> void:
	visible = not hud.is_modal() and world.player.is_alive()
	if _done_for >= 0.0:
		_done_for += delta
		if _done_for > PRAISE_FOR and not hud.is_modal():
			_go_on()
		return
	if visible:
		if not _said:
			_said = true
			AudioManager.play_npc_line(clip(_steps[step].id))
		_since += delta
		_walked += minf(20.0, world.player.position.distance_to(_from)) if world.player.own_input() != Vector2.ZERO else 0.0
		_from = world.player.position
	if _steps[step].done.call():
		_done_for = 0.0
		if step < _steps.size() - 1:
			_text.text = "Well done."
			_text.add_theme_color_override("font_color", Palette.GOLD)
			AudioManager.play_sfx(&"pickup")
			AudioManager.play_npc_line("lesson_well")


## The recording of a card: fingers are told other things than keys.
static func clip(id: String) -> String:
	return "lesson_%s%s" % [id, "_touch" if InputManager.touch else ""]


func _close() -> void:
	AudioManager.stop_voice()
	queue_free()
