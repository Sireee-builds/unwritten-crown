extends Control
## Character creation (GDD section 6) in four steps:
##   1 Appearance: name, presentation, hairstyle, hair colour, skin tone, face, outfit
##   2 Class: searchable list and a full class card
##   3 Traits: choose two
##   4 Confirm: review, then begin the story
## A live illustration and the in-game sprite on the left follow every choice.
## The backdrop, class emblems and frames use the Codex paintings when imported.

const STEPS := ["Appearance", "Class", "Traits", "Begin"]
const APPEARANCE_FIELDS := [
	["presentation", "Presentation"],
	["hairstyle", "Hairstyle"],
	["hair_color", "Hair colour"],
	["skin_tone", "Skin tone"],
	["face", "Face"],
	["outfit", "Starting outfit"],
]
const DIFFICULTY_NAMES := ["", "Easy", "Moderate", "Demanding", "Hard", "Expert"]
const CARD_FONT_SIZE := 15
const STRENGTH_COLOR := Color("8fb59a")

var step := 0
var appearance: Dictionary = GameData.default_appearance()
var class_id := ""
var chosen_traits: Array[String] = []

var _rng := RandomNumberGenerator.new()
var _portrait: CharacterView
var _sprite: CharacterView
var _name_plate: Label
var _class_plate: Label
var _step_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _back: Button
var _next: Button
var _status: Label

# Step 1
var _name_edit: LineEdit
var _value_labels := {}
# Step 2
var _search: LineEdit
var _class_list: VBoxContainer
var _class_buttons := {}
var _no_results: Label
var _card: VBoxContainer
var _card_scroll: ScrollContainer
# Step 3
var _trait_buttons := {}
var _trait_detail: Label
var _trait_count: Label
# Step 4
var _summary: VBoxContainer


func _ready() -> void:
	_rng.randomize()
	_build_backdrop()
	_build_showcase()
	_build_panel()
	_show_step(0)
	_refresh_preview()
	_name_edit.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


# ---------------------------------------------------------------------------
# Layout
# ---------------------------------------------------------------------------
func _build_backdrop() -> void:
	var painted := Art.codex("backgrounds/creation.png")
	var bg := TextureRect.new()
	bg.texture = painted if painted != null else load("res://assets/ui/creation_bg.png")
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if painted != null else CanvasItem.TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	for at: Vector2 in [Vector2(60, 470), Vector2(460, 470)]:
		var embers := CPUParticles2D.new()
		embers.position = at
		embers.amount = 18
		embers.lifetime = 2.6
		embers.preprocess = 2.6
		embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		embers.emission_rect_extents = Vector2(16, 4)
		embers.direction = Vector2.UP
		embers.spread = 20.0
		embers.gravity = Vector2(0, -12)
		embers.initial_velocity_min = 16.0
		embers.initial_velocity_max = 48.0
		embers.scale_amount_min = 2.0
		embers.scale_amount_max = 4.0
		var fade := Gradient.new()
		fade.colors = PackedColorArray([Color(1.0, 0.75, 0.35, 0.95), Color(0.75, 0.25, 0.15, 0.0)])
		embers.color_ramp = fade
		if painted == null:
			add_child(embers)
		else:
			embers.free()
	if painted != null:  # the painting has no dais, so ground the two figures
		_shadow(Vector2(204, 522), Vector2(250, 46))
		_shadow(Vector2(406, 530), Vector2(100, 22))


func _shadow(at: Vector2, size: Vector2) -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0, 0, 0, 0.7), Color(0, 0, 0, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var spot := TextureRect.new()
	spot.texture = tex
	spot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spot.position = at - size / 2.0
	spot.size = size
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(spot)


static func _box(bg: Color, border: Color, width := 1, radius := 6, pad := 8.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


## A selectable card: quiet until hovered, edged in gold when chosen.
func _style_card(b: Button) -> void:
	var frame := Art.frame("card", 20.0, 10.0)
	var chosen := _box(Color(0.20, 0.17, 0.13, 0.96), Palette.GOLD, 2)
	b.add_theme_stylebox_override("normal", frame if frame != null else _box(Color(0.10, 0.11, 0.14, 0.9), Color(Palette.ASHEN, 0.7)))
	b.add_theme_stylebox_override("hover", _box(Color(0.15, 0.15, 0.19, 0.95), Color(Palette.GOLD, 0.65)))
	b.add_theme_stylebox_override("pressed", chosen)
	b.add_theme_stylebox_override("hover_pressed", chosen)
	b.add_theme_stylebox_override("disabled", _box(Color(0.08, 0.08, 0.10, 0.6), Color(Palette.ASHEN, 0.3)))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color(Palette.BONE, 0.5), 1))


func _build_showcase() -> void:
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	g.colors = PackedColorArray([Color(Palette.OBSIDIAN_DEEP, 0.55), Color(Palette.OBSIDIAN_DEEP, 0.3), Color(Palette.OBSIDIAN_DEEP, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_to = Vector2(1, 0)
	shade.texture = tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.anchor_bottom = 1.0
	shade.anchor_right = 0.42
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var title := UIBuild.label("Create Your Character", &"HeadingLabel")
	title.position = Vector2(48, 22)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 8)
	add_child(title)

	_portrait = CharacterView.new()
	_portrait.kind = CharacterView.Kind.PORTRAIT
	_portrait.pixel_scale = 3
	_portrait.position = Vector2(60, 100)
	add_child(_portrait)

	_sprite = CharacterView.new()
	_sprite.kind = CharacterView.Kind.SPRITE
	_sprite.pixel_scale = 2
	_sprite.position = Vector2(372, 436)
	add_child(_sprite)
	var plate := Panel.new()
	plate.add_theme_stylebox_override("panel", _box(Color(0.07, 0.07, 0.09, 0.88), Color(Palette.GOLD, 0.8), 2))
	plate.position = Vector2(104, 612)
	plate.size = Vector2(200, 70)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plate)

	_name_plate = UIBuild.label("", &"GoldLabel")
	_name_plate.add_theme_font_size_override("font_size", 21)
	_name_plate.position = Vector2(104, 619)
	_name_plate.custom_minimum_size.x = 200
	_name_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name_plate)
	_class_plate = UIBuild.label("", &"MutedLabel")
	_class_plate.position = Vector2(104, 650)
	_class_plate.custom_minimum_size.x = 200
	_class_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_class_plate)


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -768
	panel.offset_right = -28
	panel.offset_top = 24
	panel.offset_bottom = -24
	var frame := Art.frame("panel", 24.0, 22.0)
	if frame != null:
		panel.add_theme_stylebox_override("panel", frame)
	else:
		var style := _box(Color(0.06, 0.065, 0.085, 0.94), Color(Palette.GOLD, 0.75), 2, 10, 20.0)
		style.shadow_color = Color(0, 0, 0, 0.55)
		style.shadow_size = 16
		panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var steps := HBoxContainer.new()
	steps.add_theme_constant_override("separation", 6)
	box.add_child(steps)
	for i in STEPS.size():
		var b := Button.new()
		b.text = "%d  %s" % [i + 1, STEPS[i]]
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UITheme.FONT_HEADING)
		b.pressed.connect(_on_step_tab.bind(i))
		steps.add_child(b)
		_step_buttons.append(b)
	box.add_child(HSeparator.new())

	var pages := Control.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(pages)
	for builder in [_build_appearance, _build_class, _build_traits, _build_confirm]:
		var page: Control = builder.call()
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.visible = false
		pages.add_child(page)
		_pages.append(page)

	box.add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	box.add_child(footer)
	_back = UIBuild.button("Main Menu", 140)
	footer.add_child(_back)
	_status = UIBuild.label("", &"MutedLabel", true)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_status)
	_next = UIBuild.button("Next", 140, true)
	footer.add_child(_next)
	AudioManager.wire_button(_back, &"ui_back")
	AudioManager.wire_button(_next)
	_back.pressed.connect(_on_back)
	_next.pressed.connect(_on_next)


func _section(text: String) -> Label:
	var l := UIBuild.label(text, &"GoldLabel")
	return l


# --- step 1: appearance ------------------------------------------------------
func _build_appearance() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.add_child(_section("Name"))
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "What are you called?"
	_name_edit.max_length = CharacterFactory.NAME_MAX
	_name_edit.custom_minimum_size = Vector2(300, 38)
	_name_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(func(_t): _on_next())
	page.add_child(_name_edit)

	page.add_child(_section("Appearance"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	page.add_child(grid)
	for entry in APPEARANCE_FIELDS:
		var field: String = entry[0]
		var label := UIBuild.label(entry[1])
		label.custom_minimum_size.x = 190
		grid.add_child(label)
		var prev := UIBuild.icon_button("arrow_left", 38, "Previous %s" % entry[1].to_lower(), "arrow_left_hover")
		grid.add_child(prev)
		var value := UIBuild.label("")
		value.add_theme_stylebox_override("normal", _box(Color(0, 0, 0, 0.35), Color(Palette.ASHEN, 0.5), 1, 4, 6.0))
		value.custom_minimum_size.x = 280
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(value)
		_value_labels[field] = value
		var nxt := UIBuild.icon_button("arrow_right", 38, "Next %s" % entry[1].to_lower(), "arrow_right_hover")
		grid.add_child(nxt)
		for b: Button in [prev, nxt]:
			AudioManager.wire_button(b, &"ui_hover")
		prev.pressed.connect(_cycle.bind(field, -1))
		nxt.pressed.connect(_cycle.bind(field, 1))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var randomize_button := UIBuild.button("Randomise", 140)
	randomize_button.custom_minimum_size.y = 40
	AudioManager.wire_button(randomize_button)
	randomize_button.pressed.connect(_on_randomize)
	row.add_child(randomize_button)
	var note := UIBuild.label("Your outfit is what you wear at home.\nYour class decides the gear you set out with.", &"MutedLabel", true)
	note.add_theme_font_size_override("font_size", 14)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(note)
	page.add_child(row)
	return page


# --- step 2: class -----------------------------------------------------------
func _build_class() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	_search = LineEdit.new()
	_search.placeholder_text = "Search classes: try \"archer\", \"ranged\", \"healing\" or \"stealth\""
	_search.clear_button_enabled = true
	_search.custom_minimum_size.y = 38
	_search.text_changed.connect(_on_search_changed)
	_search.text_submitted.connect(_on_search_submitted)
	page.add_child(_search)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(row)
	_class_list = VBoxContainer.new()
	_class_list.custom_minimum_size.x = 196
	_class_list.add_theme_constant_override("separation", 8)
	row.add_child(_class_list)
	var group := ButtonGroup.new()
	group.allow_unpress = false
	for c in GameData.classes():
		var b := Button.new()
		b.text = c.name
		b.icon = _emblem(c.id)
		b.add_theme_constant_override("icon_max_width", 48)
		b.texture_filter = Art.filter_for(b.icon)
		b.add_theme_constant_override("h_separation", 14)
		b.add_theme_font_override("font", UITheme.FONT_HEADING)
		b.add_theme_font_size_override("font_size", 19)
		_style_card(b)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(196, 68)
		AudioManager.wire_button(b)
		b.pressed.connect(_select_class.bind(c.id))
		b.focus_entered.connect(_show_card.bind(c.id))
		_class_list.add_child(b)
		_class_buttons[c.id] = b
	_no_results = UIBuild.label("", &"MutedLabel", true)
	_no_results.custom_minimum_size.x = 196
	_class_list.add_child(_no_results)

	_card_scroll = ScrollContainer.new()
	_card_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(_card_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 16)
	_card_scroll.add_child(margin)
	_card = VBoxContainer.new()
	_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_card.add_theme_constant_override("separation", 8)
	margin.add_child(_card)
	_show_card("")
	return page


static func _emblem(id: String) -> Texture2D:
	var painted := Art.codex("emblems/%s.png" % id)
	return painted if painted != null else load("res://assets/ui/emblem/%s.png" % id) as Texture2D


func _show_card(id: String) -> void:
	for child in _card.get_children():
		child.queue_free()
	var c := GameData.get_class_data(id)
	if c.is_empty():
		_card.add_child(_card_label("Select a class to read its full description. You can inspect every class before you decide.", &"MutedLabel"))
		return
	_card_scroll.scroll_vertical = 0

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var icon := TextureRect.new()
	icon.texture = _emblem(id)
	icon.texture_filter = Art.filter_for(icon.texture)
	icon.custom_minimum_size = Vector2(72, 72)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.add_child(UIBuild.label(c.name, &"HeadingLabel"))
	titles.add_child(_card_label(c.role, &"GoldLabel", true))
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	head.add_child(_difficulty(int(c.difficulty)))
	_card.add_child(head)

	_card.add_child(_card_label(c.description, &"", true))
	_card_heading("Combat")
	_card.add_child(_card_label(c.characteristics, &"", true))
	_card_heading("Main attributes")
	_card.add_child(_attribute_grid(c))

	var pros_cons := HBoxContainer.new()
	pros_cons.add_theme_constant_override("separation", 16)
	for pair in [["Strengths", c.strengths, "+ ", STRENGTH_COLOR], ["Weaknesses", c.weaknesses, "- ", Palette.EMBER.lightened(0.35)]]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		col.add_child(_card_label(pair[0], &"GoldLabel"))
		for line: String in pair[1]:
			var l := _card_label(pair[2] + line, &"", true)
			l.add_theme_color_override("font_color", pair[3])
			col.add_child(l)
		pros_cons.add_child(col)
	_card.add_child(pros_cons)

	_card_heading("Starting weapon")
	_card.add_child(_card_label(c.starting_weapon.name, &"", false, true))
	_card.add_child(_card_label(c.starting_weapon.description, &"MutedLabel", true))
	_card_heading("Starting abilities")
	for a in c.abilities:
		var line := HBoxContainer.new()
		var n := _card_label(a.name, &"", false, true)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(n)
		line.add_child(_card_label("%d MP  ·  %s s cooldown" % [int(a.cost), str(a.cooldown).trim_suffix(".0")], &"MutedLabel"))
		_card.add_child(line)
		_card.add_child(_card_label(a.description, &"MutedLabel", true))
	_card_heading("Recommended playstyle")
	_card.add_child(_card_label(c.playstyle, &"", true))


func _card_heading(text: String) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 2
	_card.add_child(spacer)
	_card.add_child(_card_label(text, &"GoldLabel"))


func _card_label(text: String, variation: StringName = &"", wrap := false, bold := false) -> Label:
	var l := UIBuild.label(text, variation, wrap)
	if variation != &"GoldLabel" and variation != &"HeadingLabel":
		l.add_theme_font_size_override("font_size", CARD_FONT_SIZE)
	if bold:
		l.add_theme_font_override("font", UITheme.FONT_BODY_BOLD)
	return l


func _difficulty(level: int) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 4)
	pips.alignment = BoxContainer.ALIGNMENT_END
	for i in 5:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(12, 12)
		pip.color = Palette.GOLD if i < level else Palette.ASHEN.darkened(0.3)
		pips.add_child(pip)
	box.add_child(pips)
	var l := _card_label("Difficulty: %s" % DIFFICULTY_NAMES[clampi(level, 0, 5)], &"MutedLabel")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(l)
	return box


func _attribute_grid(c: Dictionary) -> Control:
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	for attr: String in GameData.attribute_order():
		var name := _card_label(GameData.attribute_name(attr), &"MutedLabel")
		name.custom_minimum_size.x = 100
		grid.add_child(name)
		var top := 0.0
		for other in GameData.classes():
			top = maxf(top, float(other.attributes[attr]))
		grid.add_child(_bar(float(c.attributes[attr]) / top))
		var value := _card_label(_format_attr(attr, c.attributes[attr]))
		value.custom_minimum_size.x = 42
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(value)
	return grid


static func _format_attr(attr: String, v: Variant) -> String:
	if attr == "crit_rate":
		return "%d%%" % roundi(float(v) * 100.0)
	if attr == "crit_damage":
		return "%d%%" % roundi(float(v) * 100.0)
	return str(int(v))


func _bar(ratio: float) -> Control:
	var back := ColorRect.new()
	back.color = Palette.OBSIDIAN_DEEP
	back.custom_minimum_size = Vector2(56, 8)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := ColorRect.new()
	fill.color = Palette.SILVER.darkened(0.15)
	fill.anchor_bottom = 1.0
	fill.anchor_right = clampf(ratio, 0.04, 1.0)
	back.add_child(fill)
	return back


# --- step 3: traits ----------------------------------------------------------
func _build_traits() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.add_child(UIBuild.label("Choose two traits. Each gives a modest advantage in its own situation; none is best for everyone.", &"", true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	page.add_child(grid)
	for t in GameData.traits():
		var b := Button.new()
		b.text = "%s\n%s" % [t.name, t.summary]
		b.icon = Art.trait_icon(t.id)
		b.texture_filter = Art.filter_for(b.icon)
		b.add_theme_constant_override("icon_max_width", 40)
		b.add_theme_constant_override("h_separation", 12)
		b.add_theme_font_size_override("font_size", 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_card(b)
		AudioManager.wire_button(b)
		b.toggled.connect(_on_trait_toggled.bind(t.id))
		b.focus_entered.connect(_show_trait.bind(t.id))
		b.mouse_entered.connect(_show_trait.bind(t.id))
		grid.add_child(b)
		_trait_buttons[t.id] = b
	_trait_count = UIBuild.label("", &"GoldLabel")
	page.add_child(_trait_count)
	_trait_detail = UIBuild.label("", &"MutedLabel", true)
	page.add_child(_trait_detail)
	_refresh_traits()
	return page


func _show_trait(id: String) -> void:
	var t := GameData.get_trait(id)
	_trait_detail.text = "%s: %s" % [t.name, t.detail]


# --- step 4: confirm ---------------------------------------------------------
func _build_confirm() -> Control:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_summary = VBoxContainer.new()
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.add_theme_constant_override("separation", 6)
	scroll.add_child(_summary)
	return scroll


func _fill_summary() -> void:
	for child in _summary.get_children():
		child.queue_free()
	var c := GameData.get_class_data(class_id)
	_summary.add_child(UIBuild.label(CharacterFactory.clean_name(_name_edit.text), &"HeadingLabel"))
	_summary.add_child(_card_label("%s  ·  %s" % [c.get("name", ""), c.get("role", "")], &"GoldLabel"))
	_summary.add_child(_card_label(
		"Born to a poor family in a small countryside settlement. No coin, no name, no connections. "
		+ "Only what you make of yourself.", &"", true))

	_card_heading_in(_summary, "Traits")
	for id in chosen_traits:
		var t := GameData.get_trait(id)
		_summary.add_child(_card_label("%s: %s" % [t.name, t.detail], &"", true))

	_card_heading_in(_summary, "Appearance")
	var parts: Array[String] = []
	for entry in APPEARANCE_FIELDS:
		parts.append(GameData.appearance_option(entry[0], appearance[entry[0]]).get("name", ""))
	_summary.add_child(_card_label(", ".join(parts), &"", true))

	_card_heading_in(_summary, "You set out with")
	_summary.add_child(_card_label("%s, %d gold, 3 loaves of bread and 2 minor health potions" % [
		c.starting_weapon.name, CharacterFactory.STARTING_GOLD], &"", true))
	_summary.add_child(_card_label("Abilities: " + ", ".join(c.abilities.map(func(a): return a.name)), &"", true))

	_card_heading_in(_summary, "Level 1 attributes")
	var a: Dictionary = c.attributes
	_summary.add_child(_card_label("HP %d  ·  MP %d  ·  Attack %d  ·  Defense %d  ·  Magic Attack %d  ·  Magic Defense %d" % [
		a.hp, a.mp, a.attack, a.defense, a.magic_attack, a.magic_defense], &"", true))
	_summary.add_child(_card_label("Strength %d  ·  Agility %d  ·  Intelligence %d  ·  Vitality %d  ·  Critical %s / %s" % [
		a.strength, a.agility, a.intelligence, a.vitality, _format_attr("crit_rate", a.crit_rate), _format_attr("crit_damage", a.crit_damage)], &"", true))


func _card_heading_in(box: Container, text: String) -> void:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 4
	box.add_child(spacer)
	box.add_child(_card_label(text, &"GoldLabel"))


# ---------------------------------------------------------------------------
# Behaviour
# ---------------------------------------------------------------------------
func _show_step(i: int) -> void:
	step = i
	for p in _pages.size():
		_pages[p].visible = p == i
	for b in _step_buttons.size():
		var btn := _step_buttons[b]
		var color := Palette.GOLD if b == i else (Palette.BONE if b <= _furthest_step() else Palette.DISABLED_TEXT)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			btn.add_theme_color_override(state, color)
		btn.disabled = b > _furthest_step()
		btn.add_theme_color_override("font_disabled_color", Palette.DISABLED_TEXT)
		var tab := _box(Color(0.20, 0.17, 0.13, 0.95) if b == i else Color(0, 0, 0, 0.0), Palette.GOLD if b == i else Color(Palette.ASHEN, 0.45), 0, 4, 6.0)
		tab.border_width_bottom = 3 if b == i else 1
		for state in ["normal", "hover", "pressed", "disabled"]:
			btn.add_theme_stylebox_override(state, tab)
	_back.text = "Main Menu" if i == 0 else "Back"
	_next.text = "Begin Your Story" if i == STEPS.size() - 1 else "Next"
	_status.text = ""
	match i:
		0:
			_name_edit.grab_focus()
		1:
			_search.grab_focus()
			_show_card(class_id)
		2:
			var first: Button = _trait_buttons.values()[0]
			first.grab_focus()
		3:
			_fill_summary()
			_next.grab_focus()
	_refresh_preview()


## The furthest step the player may jump to with the step tabs.
func _furthest_step() -> int:
	if CharacterFactory.name_error(_name_edit.text) != "":
		return 0
	if class_id == "":
		return 1
	if chosen_traits.size() != GameData.trait_pick_count():
		return 2
	return 3


func _step_error(i: int) -> String:
	match i:
		0:
			return CharacterFactory.name_error(_name_edit.text)
		1:
			return "" if class_id != "" else "Choose a class to continue."
		2:
			var n := GameData.trait_pick_count()
			return "" if chosen_traits.size() == n else "Choose %d traits to continue." % n
	return ""


func _on_next() -> void:
	var err := _step_error(step)
	if err != "":
		_show_error(err)
		return
	if step < STEPS.size() - 1:
		_show_step(step + 1)
	else:
		_begin()


func _on_back() -> void:
	if SceneManager.is_transitioning():
		return
	if step == 0:
		SceneManager.change_scene(SceneManager.MAIN_MENU)
	else:
		_show_step(step - 1)


func _on_step_tab(i: int) -> void:
	if i <= _furthest_step():
		AudioManager.play_sfx(&"ui_confirm")
		_show_step(i)


func _show_error(text: String) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", Palette.EMBER.lightened(0.4))
	AudioManager.play_sfx(&"ui_back")


func _begin() -> void:
	var name := _name_edit.text
	var err := CharacterFactory.validate(name, appearance, class_id, chosen_traits)
	if err != "":
		_show_error(err)
		return
	_next.disabled = true
	AudioManager.play_sfx(&"ui_start")
	GameManager.begin_story(CharacterFactory.create(name, appearance, class_id, chosen_traits))


func _on_name_changed(_text: String) -> void:
	_status.text = ""
	_refresh_preview()
	_show_step_tabs_only()


func _show_step_tabs_only() -> void:
	for b in _step_buttons.size():
		_step_buttons[b].disabled = b > _furthest_step()


func _cycle(field: String, direction: int) -> void:
	var opts := GameData.appearance_options(field)
	var index := 0
	for i in opts.size():
		if opts[i].id == appearance[field]:
			index = i
	appearance[field] = opts[posmod(index + direction, opts.size())].id
	_refresh_preview()


func _on_randomize() -> void:
	appearance = GameData.random_appearance(_rng)
	_refresh_preview()


func _on_search_changed(text: String) -> void:
	var results := GameData.search_classes(text)
	var ids := results.map(func(c): return c.id)
	for id in _class_buttons:
		_class_buttons[id].visible = id in ids
	# Keep the list in relevance order.
	for i in ids.size():
		_class_list.move_child(_class_buttons[ids[i]], i)
	_no_results.text = "" if not ids.is_empty() else "No class matches \"%s\"." % text.strip_edges()
	if ids.size() == 1 or (not ids.is_empty() and text.strip_edges() != "" and not class_id in ids):
		_show_card(ids[0])
	elif class_id in ids or ids.is_empty():
		_show_card(class_id if not ids.is_empty() else "")


func _on_search_submitted(_text: String) -> void:
	var results := GameData.search_classes(_search.text)
	if not results.is_empty():
		_select_class(results[0].id)
		_class_buttons[results[0].id].grab_focus()


func _select_class(id: String) -> void:
	class_id = id
	_class_buttons[id].button_pressed = true
	_show_card(id)
	_status.text = ""
	_refresh_preview()
	_show_step_tabs_only()


func _on_trait_toggled(on: bool, id: String) -> void:
	if on and chosen_traits.size() >= GameData.trait_pick_count() and not id in chosen_traits:
		_trait_buttons[id].set_pressed_no_signal(false)
		return
	if on and not id in chosen_traits:
		chosen_traits.append(id)
	elif not on:
		chosen_traits.erase(id)
	_show_trait(id)
	_refresh_traits()
	_show_step_tabs_only()


func _refresh_traits() -> void:
	var n := GameData.trait_pick_count()
	var full := chosen_traits.size() >= n
	for id in _trait_buttons:
		var b: Button = _trait_buttons[id]
		b.disabled = full and not id in chosen_traits
		b.tooltip_text = "Deselect a trait first to choose this one." if b.disabled else ""
	var names: Array = chosen_traits.map(func(t): return GameData.get_trait(t).name)
	_trait_count.text = "Chosen %d of %d%s" % [chosen_traits.size(), n, (": " + ", ".join(names)) if not names.is_empty() else ""]
	if _status:
		_status.text = ""


func _refresh_preview() -> void:
	if _value_labels.is_empty():
		return
	for field in _value_labels:
		_value_labels[field].text = GameData.appearance_option(field, appearance[field]).get("name", "")
	var shown_class := class_id if step >= 1 else ""
	_portrait.show_character(appearance, shown_class)
	_sprite.show_character(appearance, shown_class)
	var n := CharacterFactory.clean_name(_name_edit.text)
	_name_plate.text = n if n != "" else "Unnamed"
	_class_plate.text = GameData.get_class_data(class_id).get("name", "Villager") if step >= 1 else "Villager"
