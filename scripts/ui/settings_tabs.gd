class_name SettingsTabs
extends TabContainer
## Audio, display and control settings. The title screen and the pause menu
## both show this, so every option is within reach during play.

var _binding_buttons: Dictionary = {}  # action -> Button
var _listening: StringName = &""


func _ready() -> void:
	UIBuild.expand(self)
	_build_audio()
	_build_display()
	if not InputManager.touch:  # fingers have no keys to choose
		_build_controls()
	InputManager.binding_changed.connect(_refresh_binding)
	get_tab_bar().grab_focus()


func _build_audio() -> void:
	var page := _page("Audio")
	_row(page, "Mute all sound").add_child(_toggle("audio", "muted"))
	for entry in [["master", "Master volume"], ["music", "Music"], ["sfx", "Sound effects"], ["voice", "Voices"]]:
		var key: String = entry[0]
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = SettingsManager.get_value("audio", key)
		slider.custom_minimum_size = Vector2(320, 28)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var value_label := UIBuild.label("%d%%" % roundi(slider.value * 100), &"MutedLabel")
		value_label.custom_minimum_size.x = 52
		slider.value_changed.connect(func(v: float) -> void:
			value_label.text = "%d%%" % roundi(v * 100)
			SettingsManager.set_value("audio", key, v))
		# A tick on release lets the player hear the new sound volume.
		slider.drag_ended.connect(func(_changed: bool) -> void: AudioManager.play_sfx(&"ui_hover"))
		var row := _row(page, entry[1])
		row.add_child(slider)
		row.add_child(value_label)
	_row(page, "Background music").add_child(UIBuild.theme_picker())


func _build_display() -> void:
	var page := _page("Display")
	for entry in [["vsync", "Vertical sync"]] if InputManager.is_phone() else [["fullscreen", "Fullscreen"], ["vsync", "Vertical sync"]]:
		_row(page, entry[1]).add_child(_toggle("display", entry[0]))
	var shake := CheckButton.new()
	shake.button_pressed = float(SettingsManager.get_value("game", "screen_shake")) > 0.0
	shake.toggled.connect(func(on: bool) -> void:
		AudioManager.play_sfx(&"ui_confirm")
		SettingsManager.set_value("game", "screen_shake", 1.0 if on else 0.0))
	_row(page, "Screen shake").add_child(shake)
	var calm := _toggle("game", "reduce_motion")
	calm.tooltip_text = "Stops all shaking and keeps the title picture still."
	_row(page, "Reduce motion blur").add_child(calm)
	_row(page, "Impact pause on heavy hits").add_child(_toggle("game", "hit_stop"))
	var alone := _toggle("game", "autosave")
	alone.tooltip_text = "After quests, new levels and every few minutes, to your own save slot."
	_row(page, "The game saves itself").add_child(alone)


func _toggle(section: String, key: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.button_pressed = SettingsManager.get_value(section, key)
	toggle.toggled.connect(func(on: bool) -> void:
		SettingsManager.set_value(section, key, on)
		AudioManager.play_sfx(&"ui_confirm"))
	return toggle


func _build_controls() -> void:
	var page := _page("Controls")
	page.add_child(UIBuild.label("Select an action, then press the key or mouse button to use. Esc cancels.", &"MutedLabel", true))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIBuild.expand(scroll)
	scroll.custom_minimum_size.y = 200
	page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("v_separation", 6)
	grid.add_theme_constant_override("h_separation", 24)
	var clear := MarginContainer.new()  # keeps the buttons off the scroll bar
	clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clear.add_theme_constant_override("margin_right", 14)
	clear.add_child(grid)
	scroll.add_child(clear)
	for spec in InputManager.actions():
		var action: StringName = spec.id
		var name_label := UIBuild.label(spec.label)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name_label)
		var b := UIBuild.button(InputManager.binding_label(action), 200)
		b.pressed.connect(_start_listening.bind(action))
		AudioManager.wire_button(b)
		grid.add_child(b)
		_binding_buttons[action] = b
	var reset := UIBuild.button("Reset to defaults", 220)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	AudioManager.wire_button(reset)
	reset.pressed.connect(InputManager.reset_to_defaults)
	page.add_child(reset)


func _start_listening(action: StringName) -> void:
	if _listening != &"":
		_refresh_binding(_listening)
	_listening = action
	_binding_buttons[action].text = "Press a key…"


func _input(event: InputEvent) -> void:
	if _listening == &"":
		return
	var accepted: bool = (event is InputEventKey and event.pressed and not event.echo) \
		or (event is InputEventMouseButton and event.pressed)
	if not accepted or InputManager.spec_from_event(event).is_empty():
		return  # the scroll wheel still scrolls the list
	get_viewport().set_input_as_handled()
	var action := _listening
	_listening = &""
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE and action != &"pause":
		_refresh_binding(action)
		return
	# Ignore the click that started listening, which lands on the button itself.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and _binding_buttons[action].get_global_rect().has_point(event.position) \
			and action != &"attack":
		_listening = action
		return
	InputManager.rebind(action, event)
	AudioManager.play_sfx(&"ui_confirm")


func _refresh_binding(action: StringName) -> void:
	if _binding_buttons.has(action):
		_binding_buttons[action].text = InputManager.binding_label(action)


func _page(title: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = title
	page.add_theme_constant_override("separation", 16)
	add_child(page)
	return page


func _row(page: Container, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var l := UIBuild.label(text)
	l.custom_minimum_size.x = 240
	row.add_child(l)
	page.add_child(row)
	return row
