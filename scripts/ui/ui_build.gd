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


static func button(text: String, min_width := 160.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 44)
	return b


## Gives a tab button its painted look; the open tab is the disabled one.
static func style_tab(b: Button, active: bool) -> void:
	b.add_theme_color_override("font_disabled_color", Palette.GOLD)
	var idle := Art.frame("tab", 9.0, 16.0, 8.0)
	var open := Art.frame("tab_active", 9.0, 16.0, 8.0)
	if idle != null:
		b.add_theme_stylebox_override("normal", idle)
	if open != null:
		b.add_theme_stylebox_override("disabled", open)
	b.disabled = active


## The window frame used by every pop-up screen.
static func window_frame(panel: PanelContainer, pad := 26.0) -> void:
	var box := Art.frame("window", 24.0, pad)
	if box != null:
		panel.add_theme_stylebox_override("panel", box)


## The round "X" that closes a window.
static func close_button(action: Callable) -> Button:
	var b := Button.new()
	b.name = "Close"
	b.text = "X"
	b.tooltip_text = "Close (Esc)"
	b.custom_minimum_size = Vector2(36, 36)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("key", "close")
	for state in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("8e3935") if state != "normal" else Color(0.16, 0.08, 0.09, 0.95)
		s.border_color = Palette.GOLD
		s.set_border_width_all(1)
		s.set_corner_radius_all(18)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_font_override("font", UITheme.FONT_BODY_BOLD)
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
