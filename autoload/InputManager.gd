extends Node
## Default control scheme (GDD section 49) and runtime remapping.
## Actions are registered in code so the defaults live in one readable
## table and player overrides are stored in the "controls" settings section.

signal binding_changed(action: StringName)
signal touch_changed  # fingers took over from the keyboard and mouse, or gave it back

const SECTION := "controls"
const ACTIONS: Array[Dictionary] = [
	{"id": &"move_up", "label": "Move up", "key": KEY_W},
	{"id": &"move_left", "label": "Move left", "key": KEY_A},
	{"id": &"move_down", "label": "Move down", "key": KEY_S},
	{"id": &"move_right", "label": "Move right", "key": KEY_D},
	{"id": &"attack", "label": "Basic attack", "mouse": MOUSE_BUTTON_LEFT},
	{"id": &"secondary", "label": "Aim / guard / secondary", "mouse": MOUSE_BUTTON_RIGHT},
	{"id": &"dodge", "label": "Dodge or roll", "key": KEY_SPACE},
	{"id": &"interact", "label": "Interact", "key": KEY_E},
	{"id": &"skill_1", "label": "First skill", "key": KEY_Q},
	{"id": &"skill_2", "label": "Second skill", "key": KEY_R},
	{"id": &"skill_3", "label": "Third skill", "key": KEY_F},
	{"id": &"skill_4", "label": "Fourth skill", "key": KEY_V},
	{"id": &"skill_5", "label": "Ultimate (level 50)", "key": KEY_G},
	{"id": &"skill_set", "label": "Other skills", "key": KEY_TAB},
	{"id": &"quick_heal", "label": "Drink a potion", "key": KEY_1},
	{"id": &"inventory", "label": "Inventory", "key": KEY_I},
	{"id": &"character", "label": "Character screen", "key": KEY_C},
	{"id": &"journal", "label": "Quest journal", "key": KEY_J},
	{"id": &"world_map", "label": "World map", "key": KEY_M},
	{"id": &"walk_to_quest", "label": "Walk to the quest", "key": KEY_X},
	{"id": &"skills", "label": "Skills", "key": KEY_K},
	{"id": &"pause", "label": "Pause menu", "key": KEY_ESCAPE},
]


## A phone is held at arm's length and is hardly 7 cm tall, so everything is
## drawn this much larger while the game is played with fingers.
const TOUCH_SCALE := 1.2

var touch := false  # played with fingers: on-screen controls, no key names
var roomy := false:  # a screen that needs all the height there is
	set(on):
		roomy = on
		_fit_screen()
var stick := Vector2.ZERO  # the on-screen joystick, up to 1 long


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(FingerScroll.new())
	apply_all()
	if is_phone() or "--touch" in OS.get_cmdline_user_args():
		set_touch(true)


## A device that has nothing but fingers.
static func is_phone() -> bool:
	return ["web_android", "web_ios", "android", "ios"].any(OS.has_feature)


## Tablets and laptops with a touch screen change over with the first tap, and
## back with the first key or mouse button.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		set_touch(true)
	elif touch and not is_phone() and event.is_pressed() and event.device != InputEvent.DEVICE_ID_EMULATION \
			and (event is InputEventKey or event is InputEventMouseButton):
		set_touch(false)


func set_touch(on: bool) -> void:
	if touch == on:
		return
	touch = on
	stick = Vector2.ZERO
	_fit_screen()
	touch_changed.emit()


func _fit_screen() -> void:
	get_tree().root.content_scale_factor = TOUCH_SCALE if touch and not roomy else 1.0


## Registers every action and applies saved overrides on top of defaults.
func apply_all() -> void:
	_drop_wheel_bindings()
	for spec in ACTIONS:
		var id: StringName = spec.id
		if not InputMap.has_action(id):
			InputMap.add_action(id)
		var saved: Variant = SettingsManager.get_value(SECTION, String(id), null)
		var event := event_from_spec(saved) if saved is Dictionary else null
		_set_event(id, event if event else default_event(id))


## The scroll wheel cannot be a key: scrolling the list of controls used to
## bind it by accident ("Mouse 5"). Such an action gets its own key back, and
## so does any action that had taken that key.
func _drop_wheel_bindings() -> void:
	for spec in ACTIONS:
		var saved: Variant = SettingsManager.get_value(SECTION, String(spec.id), null)
		if not (saved is Dictionary and saved.has("mouse") and _is_wheel(int(saved.mouse))):
			continue
		SettingsManager.erase_value(SECTION, String(spec.id))
		for other in ACTIONS:
			var taken: Variant = SettingsManager.get_value(SECTION, String(other.id), null)
			if taken is Dictionary and _same_input(event_from_spec(taken), event_from_spec(spec)):
				SettingsManager.erase_value(SECTION, String(other.id))


func _is_wheel(button: int) -> bool:
	return button >= MOUSE_BUTTON_WHEEL_UP and button <= MOUSE_BUTTON_WHEEL_RIGHT


func actions() -> Array[Dictionary]:
	return ACTIONS


func action_label(action: StringName) -> String:
	for spec in ACTIONS:
		if spec.id == action:
			return spec.label
	return String(action)


func default_event(action: StringName) -> InputEvent:
	for spec in ACTIONS:
		if spec.id == action:
			return event_from_spec(spec)
	return null


func get_event(action: StringName) -> InputEvent:
	var events := InputMap.action_get_events(action)
	return events[0] if events.size() > 0 else null


## Binds `event` to `action`. If another action already uses that input,
## the two actions swap bindings so no action is left unbound.
func rebind(action: StringName, event: InputEvent) -> void:
	var spec := spec_from_event(event)
	if spec.is_empty():
		return
	var previous := get_event(action)
	for other in ACTIONS:
		var other_id: StringName = other.id
		if other_id != action and _same_input(get_event(other_id), event) and previous:
			_set_event(other_id, previous)
			SettingsManager.set_value(SECTION, String(other_id), spec_from_event(previous))
			binding_changed.emit(other_id)
	_set_event(action, event_from_spec(spec))
	SettingsManager.set_value(SECTION, String(action), spec)
	binding_changed.emit(action)


func reset_to_defaults() -> void:
	SettingsManager.erase_section(SECTION)
	apply_all()
	for spec in ACTIONS:
		binding_changed.emit(spec.id)


func event_label(event: InputEvent) -> String:
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return OS.get_keycode_string(code)
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				return "Left mouse"
			MOUSE_BUTTON_RIGHT:
				return "Right mouse"
			MOUSE_BUTTON_MIDDLE:
				return "Middle mouse"
			_:
				return "Mouse %d" % event.button_index
	return "Unbound"


func binding_label(action: StringName) -> String:
	return event_label(get_event(action))


func event_from_spec(spec: Dictionary) -> InputEvent:
	if spec.has("key"):
		var key := InputEventKey.new()
		key.physical_keycode = int(spec.key)
		return key
	if spec.has("mouse"):
		var mouse := InputEventMouseButton.new()
		mouse.button_index = int(spec.mouse)
		return mouse
	return null


func spec_from_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		return {"key": int(code)} if code != KEY_NONE else {}
	if event is InputEventMouseButton and not _is_wheel(event.button_index):
		return {"mouse": int(event.button_index)}
	return {}


func _set_event(action: StringName, event: InputEvent) -> void:
	InputMap.action_erase_events(action)
	if event:
		InputMap.action_add_event(action, event)


func _same_input(a: InputEvent, b: InputEvent) -> bool:
	if a == null or b == null:
		return false
	return spec_from_event(a) == spec_from_event(b)
