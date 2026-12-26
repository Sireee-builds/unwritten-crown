class_name UIBuild
extends RefCounted
## Small helpers for building menu layouts in code.

const MENU_BACKGROUND := preload("res://scenes/ui/menu_background.tscn")


## Adds the shared night background, darkened by `dim`.
static func background(parent: Control, dim := 0.55) -> Control:
	var bg: Control = MENU_BACKGROUND.instantiate()
	bg.dim = dim
	parent.add_child(bg)
	return bg


## A centred panel of the given size. Returns the VBox to fill.
static func centered_panel(parent: Control, size: Vector2) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = size
	panel.theme = UITheme.oak()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	return box


static func label(text: String, variation: StringName = &"", wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A text button. `main` marks the choice the player most likely wants.
static func button(text: String, min_width := 160.0, main := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 44)
	b.theme_type_variation = &"PrimaryButton" if main else &"SecondaryButton"
	return b


## A small button with nothing but a thin line around it. `key` stands beside the
## A small plate in the manner of the quest tab: its iron rim, its banner's cloth.
## `key` stands on a round stud beside the words.
static func plate_button(text: String, key := "", lit := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	AudioManager.wire_button(b)
	var plate := NinePatchRect.new()  # painted at twice the size, for sharp screens
	plate.texture = Art.codex("hud/walk_button.png")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		plate.set_patch_margin(side, 15)
	plate.scale = Vector2(0.5, 0.5)
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(plate)
	b.resized.connect(func() -> void: plate.size = b.size * 2.0)
	var plain := Color(1.2, 1.1, 1.0) if lit else Color.WHITE
	plate.modulate = plain
	b.mouse_entered.connect(func() -> void: plate.modulate = plain * Color(1.3, 1.25, 1.2))
	b.mouse_exited.connect(func() -> void: plate.modulate = plain)
	b.button_down.connect(func() -> void: plate.modulate = plain * Color(0.8, 0.8, 0.8))
	b.button_up.connect(func() -> void: plate.modulate = plain)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(row)
	var words := label(text)
	words.add_theme_font_size_override("font_size", 13)
	words.add_theme_color_override("font_color", Color(0.98, 0.88, 0.66))
	words.add_theme_color_override("font_outline_color", Color(0.09, 0.03, 0.03, 0.8))
	words.add_theme_constant_override("outline_size", 3)
	row.add_child(words)
	if key != "":
		var stud := TextureRect.new()
		stud.texture = Art.codex("hud/walk_key.png")
		stud.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stud.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		stud.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		stud.custom_minimum_size = Vector2(22, 22)
		stud.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(stud)
		var letter := label(key)
		letter.set_anchors_preset(Control.PRESET_FULL_RECT)
		letter.add_theme_font_size_override("font_size", 11)
		letter.add_theme_color_override("font_color", Color.WHITE)
		letter.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.02))
		letter.add_theme_constant_override("outline_size", 3)
		letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stud.add_child(letter)
	var wide := words.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + (28.0 if key != "" else 0.0)
	b.custom_minimum_size = Vector2(wide + 34.0, 30 if InputManager.touch else 28)
	return b


## A button that is only a picture from the kit, such as an arrow.
static func icon_button(art: String, side: float, tip: String, hover := "", pressed := "") -> Button:
	var b := Button.new()
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(side, side)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "focus", "pressed", "hover_pressed", "disabled"]:
		var name := art
		if state in ["hover", "focus"] and hover != "":
			name = hover
		elif "pressed" in state and pressed != "":
			name = pressed
		var face := HdBox.create("buttons/" + name, HdBox.Mode.WHOLE)
		if state == "disabled":
			face.tint = Color(0.42, 0.42, 0.45)
		elif "pressed" in state and pressed == "":
			face.tint = Color(0.8, 0.8, 0.8)
		elif state in ["hover", "focus"] and hover == "":
			face.tint = Color(1.3, 1.25, 1.1)
		b.add_theme_stylebox_override(state, face)
	return b


## A small picture from the kit (stat, resource or time of day).
static func icon(path: String, side := 18.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Art.codex("kit/%s.png" % path)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The two background tunes to choose from. The gold button is the one playing.
static func theme_picker(width := 142.0, height := 40.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var buttons: Array[Button] = []
	for i in AudioManager.THEMES.size():
		var b := button("Theme %d" % (i + 1), width)
		b.custom_minimum_size.y = height
		b.add_theme_font_size_override("font_size", 15)
		AudioManager.wire_button(b)
		row.add_child(b)
		buttons.append(b)
	var show := func() -> void:
		for i in buttons.size():
			buttons[i].theme_type_variation = &"PrimaryButton" if i == AudioManager.theme_index() else &"SecondaryButton"
	for i in buttons.size():
		buttons[i].pressed.connect(func() -> void:
			SettingsManager.set_value("audio", "theme", i + 1)
			show.call())
	show.call()
	return row


## Gives a tab button its painted look; the open tab is the disabled one.
static func style_tab(b: Button, active: bool) -> void:
	b.custom_minimum_size.x = maxf(b.custom_minimum_size.x, 104.0)  # room for the plate's ends
	b.theme_type_variation = &"SecondaryButton"
	b.add_theme_color_override("font_disabled_color", Palette.GOLD.lightened(0.2))
	b.add_theme_stylebox_override("disabled", PlateBox.create("gold", ButtonBox.create(Color(0.80, 0.62, 0.32), Color(0.17, 0.115, 0.07), Color(0.72, 0.16, 0.16))))
	b.disabled = active


## The window frame used by every pop-up screen.
## Shrinks a window that is larger than the screen (a phone's) until it fits.
## `panel` sits in a container that fills the screen.
static func fit_screen(panel: Control) -> void:
	var around: Container = panel.get_parent()
	around.sort_children.connect(func() -> void:
		var room := panel.get_viewport_rect().size
		var k := minf((room.x - 12.0) / panel.size.x, (room.y - 8.0) / panel.size.y)
		if k < 1.0:
			panel.scale = Vector2.ONE * k
			panel.position = ((room - panel.size * k) / 2.0).round())
	around.get_viewport().size_changed.connect(around.queue_sort)


static func window_frame(panel: PanelContainer, pad := 26.0) -> void:
	var box := Art.frame("window", 24.0, pad)
	if box != null:
		panel.add_theme_stylebox_override("panel", box)


## The silver frame and gold filling of a quest's progress.
static func style_progress(bar: ProgressBar, tint := Color.WHITE) -> void:
	var fill := HdBox.create("ui/progress_fill", HdBox.Mode.ACROSS, 14.0)
	fill.tint = tint
	bar.add_theme_stylebox_override("background", HdBox.create("ui/progress_frame", HdBox.Mode.ACROSS, 14.0))
	bar.add_theme_stylebox_override("fill", fill)


## The round "X" that closes a window.
static func close_button(action: Callable) -> Button:
	var b := icon_button("close", 36, "Close" if InputManager.touch else "Close (Esc)", "close_hover", "close_pressed")
	b.name = "Close"
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("key", "close")
	b.pressed.connect(action)
	return b


## A row with a Back button pushed to the right edge.
static func footer(box: Container, back_text := "Back") -> Button:
	var row := HBoxContainer.new()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var back := button(back_text)
	row.add_child(back)
	box.add_child(row)
	return back


static func expand(control: Control) -> Control:
	control.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return control


## One line describing a save slot from SaveManager.list_slots().
static func save_slot_text(entry: Dictionary) -> String:
	if not entry.exists:
		return "Slot %d  ·  Empty" % entry.slot
	if not entry.ok:
		return "Slot %d  ·  %s" % [entry.slot, entry.error]
	var s: Dictionary = entry.summary
	var cls: String = GameData.get_class_data(str(s.get("class", ""))).get("name", "")
	var who := "%s, Level %d %s" % [s.get("name", "Unnamed"), int(s.get("level", 1)), cls]
	var when := Time.get_datetime_string_from_unix_time(entry.saved_at, true)
	return "Slot %d  ·  %s  ·  Day %d  ·  %s" % [entry.slot, who.strip_edges(), int(s.get("day", 1)), when]
