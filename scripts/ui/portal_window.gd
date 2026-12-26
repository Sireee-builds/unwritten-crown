class_name PortalWindow
extends CenterContainer
## Where a travel portal leads: the seven places, and what the way to each costs.

signal closed

var world: Node
var from := ""
var _rows: VBoxContainer
var _gold: Label
var _here: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	UIBuild.window_frame(panel, 24.0)
	add_child(panel)
	UIBuild.fit_screen(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	head.add_child(UIBuild.label("The Old Portals", &"HeadingLabel"))
	_here = UIBuild.label("", &"MutedLabel")
	_here.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_here.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_here)
	head.add_child(UIBuild.close_button(func() -> void: closed.emit()))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 5)
	box.add_child(_rows)
	_gold = UIBuild.label("", &"MutedLabel")
	box.add_child(_gold)


func open(which: String) -> void:
	from = which
	visible = true
	var all := Portal.places()
	_here.text = "You stand in %s" % str(all[from].name).replace("The ", "the ")
	_gold.text = "You carry %d gold. Go to a portal and activate it once to open the way there." % InventoryManager.gold
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	for id: String in all:
		_rows.add_child(_row(id, all[id]))


func _row(id: String, spec: Dictionary) -> Button:
	var known := Portal.is_awake(id)
	var can: bool = known and id != from and InventoryManager.gold >= int(spec.price)
	var b := Button.new()
	b.name = id
	b.custom_minimum_size = Vector2(560, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not can
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = {"normal": Color(0.11, 0.10, 0.11, 0.95), "hover": Color(0.20, 0.17, 0.13, 0.97), "pressed": Color(0.26, 0.21, 0.14, 1.0), "disabled": Color(0.07, 0.07, 0.08, 0.8)}[state]
		box.border_color = Color(Palette.GOLD, 0.85) if state in ["hover", "pressed"] else Color(Palette.ASHEN, 0.55 if can else 0.25)
		box.set_border_width_all(1)
		box.set_corner_radius_all(6)
		b.add_theme_stylebox_override(state, box)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var color := Color(spec.light[0] / 255.0, spec.light[1] / 255.0, spec.light[2] / 255.0)
	var gem := Control.new()
	gem.custom_minimum_size = Vector2(34, 34)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sign := Art.sign("portal" if known else "portal_asleep")
	gem.draw.connect(func() -> void:
		if known:
			gem.draw_circle(Vector2(17, 17), 17.0, Color(color, 0.5), true, -1.0, true)
		gem.draw_texture_rect(sign, Rect2(1, 1, 32, 32), false))
	row.add_child(gem)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var title := UIBuild.label(spec.name)
	title.add_theme_font_override("font", UITheme.FONT_HEADING)
	title.add_theme_font_size_override("font_size", 17)
	title.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.45) if known else Palette.ASHEN)
	words.add_child(title)
	var under := UIBuild.label(spec.under, &"MutedLabel")
	under.add_theme_font_size_override("font_size", 12)
	words.add_child(under)
	var last := UIBuild.label("You are here" if id == from else "Not activated yet" if not known else "%d gold" % int(spec.price))
	last.add_theme_font_size_override("font_size", 15)
	last.add_theme_color_override("font_color", Palette.GOLD if can else Color("e0705a") if known and id != from else Palette.ASHEN)
	row.add_child(last)
	for l: Label in [title, under, last]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(func() -> void:
		closed.emit()
		world.step_through(from, id))
	return b
