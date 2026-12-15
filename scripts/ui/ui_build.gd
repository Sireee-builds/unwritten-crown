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
