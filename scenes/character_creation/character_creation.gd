extends Control
## Character creation in three steps:
##   1 Class: a boy or a girl, a name, and one of five classes
##   2 Traits: choose two
##   3 Begin: review, then start the story
## The classes stand at the left edge, the hero and their name beside them, and
## the frame on the right holds the details. Everyone starts as a villager with
## a plain weapon; armour found later changes how they look.

const STEPS := ["Class", "Traits", "Begin"]
const KEY_STATS := [["hp", "HP", "hp"], ["mp", "MP", "mp"], ["attack", "Attack", "attack"],
	["magic_attack", "Magic", "magic"], ["defense", "Defence", "defence"], ["agility", "Agility", "speed"]]
const LIST_X := 28.0
const LIST_RIGHT := 226.0  # where the class buttons end
const PANEL_WIDTH := 708.0  # from the panel's left edge to the screen's right
const DIFFICULTY_NAMES := ["", "Easy", "Moderate", "Demanding", "Hard", "Expert"]
const CARD_FONT_SIZE := 15
const STRENGTH_COLOR := Color("8fb59a")

var step := 0
var hero := "boy"
var appearance: Dictionary = GameData.hero_look("boy")
var class_id := "warrior"
var chosen_traits: Array[String] = []

var _portrait: CharacterView
var _boy: HeroPortrait  # the painted boy, in place of the portrait
var _stage: Control  # the hero, name and Boy/Girl, kept midway between the classes and the panel
var _class_plate: Label
var _step_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _back: Button
var _next: Button
var _status: Label

var _name_edit: LineEdit
# Step 1
var _class_buttons := {}
var _hero_buttons := {}
var _card: VBoxContainer
var _ability_text: Label
# Step 2
var _trait_buttons := {}
var _trait_detail: Label
var _trait_count: Label
# Step 3
var _summary: VBoxContainer


func _ready() -> void:
	_build_backdrop()
	_build_showcase()
	_build_class_list()
	_build_panel()
	_select_class(class_id)
	_show_step(0)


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
	_stage.add_child(spot)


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
	var gold := Color(0.80, 0.62, 0.32)
	var ruby := Color(0.72, 0.16, 0.16)
	var dark := Color(0.095, 0.10, 0.125)
	var looks := {
		"normal": ButtonBox.create(Color(0.42, 0.41, 0.39), dark, Color(0.24, 0.25, 0.28)),
		"hover": ButtonBox.create(gold, dark.lightened(0.06), ruby, 1.0),
		"pressed": ButtonBox.create(gold, Color(0.20, 0.14, 0.085), ruby, 0.8),
		"disabled": ButtonBox.create(Color(0.22, 0.22, 0.24), Color(0.06, 0.06, 0.075), Color(0.13, 0.13, 0.15)),
	}
	looks["hover_pressed"] = looks.pressed
	for state in looks:
		for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
			looks[state].set_content_margin(side, 10.0)
		b.add_theme_stylebox_override(state, looks[state])
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color(Palette.BONE, 0.0), 1))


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

	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_shadow(Vector2(0, 516), Vector2(270, 46))
	_portrait = CharacterView.new()
	_portrait.kind = CharacterView.Kind.PORTRAIT
	_portrait.pixel_scale = 3
	_portrait.position = Vector2(-144, 94)
	_stage.add_child(_portrait)
	_boy = HeroPortrait.new()
	_boy.position = Vector2(0, 522)
	_stage.add_child(_boy)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name your hero"
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.max_length = CharacterFactory.NAME_MAX
	_name_edit.position = Vector2(-115, 572)
	_name_edit.size = Vector2(230, 40)
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(func(_t): _on_next())
	_stage.add_child(_name_edit)
	_class_plate = _outlined_label("", Palette.GOLD, 16)
	_class_plate.position = Vector2(-115, 620)
	_class_plate.size = Vector2(230, 24)
	_class_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.add_child(_class_plate)
	var group := ButtonGroup.new()
	for i in 2:
		var who: String = ["boy", "girl"][i]
		var b := Button.new()
		b.text = who.capitalize()
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = who == hero
		b.position = Vector2(-115 + i * 120, 652)
		b.size = Vector2(110, 38)
		b.add_theme_font_override("font", UITheme.FONT_HEADING)
		_style_card(b)
		AudioManager.wire_button(b)
		b.pressed.connect(_choose_hero.bind(who))
		_stage.add_child(b)
		_hero_buttons[who] = b
	resized.connect(_place_stage)
	_place_stage()


## Midway between the class list and the panel, whatever the window's shape.
func _place_stage() -> void:
	var gap := size.x - PANEL_WIDTH - LIST_RIGHT
	_stage.position.x = roundf(LIST_RIGHT + gap / 2.0)
	_boy.scale = Vector2.ONE * clampf(gap / 384.0, 0.9, 1.05)


func _outlined_label(text: String, color: Color, size: int) -> Label:
	var l := UIBuild.label(text)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	return l


## The five classes, outside the frame at the left edge.
func _build_class_list() -> void:
	var list := VBoxContainer.new()
	list.position = Vector2(LIST_X, 108)
	list.add_theme_constant_override("separation", 12)
	add_child(list)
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
		b.custom_minimum_size = Vector2(196, 70)
		AudioManager.wire_button(b)
		b.pressed.connect(_select_class.bind(c.id))
		list.add_child(b)
		_class_buttons[c.id] = b


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_WIDTH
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
	for builder in [_build_class, _build_traits, _build_confirm]:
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


# --- step 1: class -----------------------------------------------------------
func _build_class() -> Control:
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 10)
	return _card


static func _emblem(id: String) -> Texture2D:
	var painted := Art.codex("emblems/%s.png" % id)
	return painted if painted != null else load("res://assets/ui/emblem/%s.png" % id) as Texture2D


## Everything that matters about a class, on one page without scrolling.
func _show_card(id: String) -> void:
	_clear(_card)
	var c := GameData.get_class_data(id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(_icon(_emblem(id), 64))
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(UIBuild.label(c.name, &"HeadingLabel"))
	titles.add_child(_card_label(c.role, &"MutedLabel"))
	head.add_child(titles)
	head.add_child(_difficulty(int(c.difficulty)))
	_card.add_child(head)
	_card.add_child(_card_label(c.description, &"", true))

	var middle := HBoxContainer.new()
	middle.add_theme_constant_override("separation", 14)
	_card.add_child(middle)
	var stats := _tile(middle, "Attributes")
	for entry in KEY_STATS:
		stats.add_child(_stat_row(c, entry))
	var feel := _tile(middle, "In a fight")
	for pair in [[c.strengths, "+  ", STRENGTH_COLOR, 3], [c.weaknesses, "-  ", Palette.EMBER.lightened(0.35), 2]]:
		for line: String in pair[0].slice(0, pair[3]):
			var l := _card_label(pair[1] + line)
			l.add_theme_color_override("font_color", pair[2])
			l.add_theme_font_size_override("font_size", 14)
			feel.add_child(l)

	var kit := HBoxContainer.new()
	kit.add_theme_constant_override("separation", 14)
	_card.add_child(kit)
	var weapon := _tile(kit, "Weapon")
	weapon.get_parent().size_flags_stretch_ratio = 0.42
	weapon.alignment = BoxContainer.ALIGNMENT_BEGIN
	weapon.add_child(_picture_button(Art.item_icon(c.starting_weapon.id), c.starting_weapon.name,
		"%s  Only %ss can use %s." % [c.starting_weapon.description, str(c.name).to_lower(), {"warrior": "swords", "archer": "bows", "mage": "staffs", "assassin": "daggers", "paladin": "maces and hammers"}[id]]))
	var skills := _tile(kit, "Starting skills")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	skills.add_child(row)
	for a in c.abilities:
		row.add_child(_picture_button(Art.skill_icon(a.id), a.name,
			"%s  %d MP, ready again after %s s." % [a.description, int(a.cost), str(a.cooldown).trim_suffix(".0")]))
	_ability_text = _card_label("", &"MutedLabel", true)
	_ability_text.custom_minimum_size.y = 42
	_card.add_child(_ability_text)
	_ability_text.text = "Point at the weapon or a skill to read about it."


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _icon(tex: Texture2D, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if Art.filter_for(tex) == CanvasItem.TEXTURE_FILTER_LINEAR else CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A quiet box with a gold title. Returns the column to fill.
func _tile(parent: Container, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.28), Color(Palette.ASHEN, 0.45), 1, 4, 12.0))
	parent.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	panel.add_child(col)
	col.add_child(_card_label(title, &"GoldLabel"))
	return col


func _stat_row(c: Dictionary, entry: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(UIBuild.icon("icons/" + entry[2], 16))
	var name := _card_label(entry[1], &"MutedLabel")
	name.custom_minimum_size.x = 62
	row.add_child(name)
	var top := 0.0
	for other in GameData.classes():
		top = maxf(top, float(other.attributes[entry[0]]))
	var bar := _bar(float(c.attributes[entry[0]]) / top)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	var value := _card_label(str(int(c.attributes[entry[0]])))
	value.custom_minimum_size.x = 30
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	return row


## A picture over its name. Pointing at it explains it below.
func _picture_button(tex: Texture2D, text: String, about: String) -> Control:
	var b := Button.new()
	b.flat = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 78)
	b.add_theme_stylebox_override("hover", _box(Color(Palette.GOLD, 0.10), Color(Palette.GOLD, 0.5), 1, 4))
	b.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0), Color(Palette.GOLD, 0.5), 1, 4))
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var pic := _icon(tex, 48)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var l := _card_label(text)
	l.add_theme_font_size_override("font_size", 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l)
	var explain := func() -> void: _ability_text.text = about
	b.mouse_entered.connect(explain)
	b.focus_entered.connect(explain)
	b.pressed.connect(explain)
	return b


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


# --- step 2: traits ----------------------------------------------------------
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


# --- step 3: begin -----------------------------------------------------------
func _build_confirm() -> Control:
	_summary = VBoxContainer.new()
	_summary.add_theme_constant_override("separation", 12)
	return _summary


func _fill_summary() -> void:
	_clear(_summary)
	var c := GameData.get_class_data(class_id)
	var crest := _icon(_emblem(class_id), 84)
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_summary.add_child(crest)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	_summary.add_child(titles)
	var name := UIBuild.label(CharacterFactory.clean_name(_name_edit.text), &"HeadingLabel")
	name.add_theme_font_size_override("font_size", 32)
	var what := _card_label("Level 1 %s" % c.name, &"GoldLabel")
	var story := _card_label("Born to a poor family in a small village. No coin, no name, no connections.\nOnly what you make of yourself.", &"MutedLabel", true)
	for l: Label in [name, what, story]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(name)
	titles.add_child(what)
	_summary.add_child(story)

	var traits := HBoxContainer.new()
	traits.add_theme_constant_override("separation", 14)
	_summary.add_child(traits)
	for id in chosen_traits:
		var t := GameData.get_trait(id)
		var col := _tile(traits, t.name)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.add_child(_icon(Art.trait_icon(id), 40))
		var detail := _card_label(t.detail, &"", true)
		detail.add_theme_font_size_override("font_size", 14)
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.custom_minimum_size.y = 40
		line.add_child(detail)
		col.add_child(line)

	var kit := HBoxContainer.new()
	kit.add_theme_constant_override("separation", 14)
	_summary.add_child(kit)
	var bag := _pictures(_tile(kit, "You set out with"))
	bag.add_child(_labelled(Art.item_icon(c.starting_weapon.id), c.starting_weapon.name))
	bag.add_child(_labelled(Art.codex("kit/icons/gold.png"), "%d gold" % CharacterFactory.STARTING_GOLD))
	for item: StringName in CharacterFactory.STARTING_ITEMS:
		bag.add_child(_labelled(Art.item_icon(item), "%d × %s" % [CharacterFactory.STARTING_ITEMS[item], "Bread" if item == &"bread" else "Potion"]))
	var skills := _pictures(_tile(kit, "Skills"))
	for a in c.abilities:
		skills.add_child(_labelled(Art.skill_icon(a.id), a.name))


func _pictures(col: VBoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	return row


func _labelled(tex: Texture2D, text: String) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pic := _icon(tex, 40)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	var l := _card_label(text, &"MutedLabel", true)
	l.add_theme_font_size_override("font_size", 12)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(62, 34)
	col.add_child(l)
	return col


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
			_trait_buttons.values()[0].grab_focus()
		2:
			_fill_summary()
			_next.grab_focus()
	_refresh_preview()


## The furthest step the player may jump to with the step tabs.
func _furthest_step() -> int:
	if CharacterFactory.name_error(_name_edit.text) != "":
		return 0
	return 1 if chosen_traits.size() != GameData.trait_pick_count() else 2


func _step_error(i: int) -> String:
	match i:
		0:
			return CharacterFactory.name_error(_name_edit.text)
		1:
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
	if step == STEPS.size() - 1:
		if CharacterFactory.name_error(_name_edit.text) == "":
			_fill_summary()
	_show_step_tabs_only()


func _show_step_tabs_only() -> void:
	for b in _step_buttons.size():
		_step_buttons[b].disabled = b > _furthest_step()


func _choose_hero(who: String) -> void:
	hero = who
	_hero_buttons[who].button_pressed = true
	appearance = GameData.hero_look(who)
	_refresh_preview()


func _select_class(id: String) -> void:
	class_id = id
	_class_buttons[id].button_pressed = true
	_show_card(id)
	_status.text = ""
	_refresh_preview()
	_show_step_tabs_only()
	if step == STEPS.size() - 1:
		_fill_summary()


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
	_portrait.show_character(appearance, class_id, true)
	_portrait.visible = hero != "boy"
	_boy.visible = hero == "boy"
	if _boy.visible:
		_boy.show_class(class_id)
	_class_plate.text = "Villager  ·  %s" % GameData.get_class_data(class_id).name
