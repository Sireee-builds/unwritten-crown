extends Control
## Character creation in three steps:
##   1 Hero: a boy or a girl, a name, and the spells they start with
##   2 Traits: choose two
##   3 Begin: review, then start the story
## The hero stands on the left with their name below, and the frame on the right
## holds the details. Everyone is a young mage in worn-out clothes, who casts
## with bare hands; the Archmage and the Necromancer come at level 10.

const STEPS := ["Hero", "Traits", "Begin"]
const PANEL_WIDTH := 708.0  # from the panel's left edge to the screen's right
const CARD_FONT_SIZE := 15
const VALUE_WORDS := {
	"hp": "how much you can take. At 0 you fall.",
	"mp": "every spell costs some. It comes back over time.",
	"magic": "the higher it is, the harder your spells hit.",
	"defence": "makes every hit you take weaker.",
	"ward": "makes enemy spells weaker, on top of Defence.",
}
const FINGER_FONT := 1.3  # on a phone the letters are this much larger

var step := 0
var hero := "boy"
var appearance: Dictionary = GameData.hero_look("boy")
var class_id := "mage"
var chosen_traits: Array[String] = []

var _figure: HeroPortrait  # the large painted hero
var _stage: Control  # the hero, name and Boy/Girl, kept in the middle of the space beside the panel
var _class_plate: Label
var _step_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _back: Button
var _next: Button
var _status: Label

var _name_edit: LineEdit
# Step 1
var _hero_buttons := {}
var _card: VBoxContainer
# Step 2
var _trait_buttons := {}
var _trait_detail: Label
var _trait_count: Label
# Step 3
var _summary: VBoxContainer


func _ready() -> void:
	InputManager.roomy = true
	tree_exiting.connect(func() -> void: InputManager.roomy = false)
	_build_backdrop()
	_build_showcase()
	_build_panel()
	_show_card()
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
	title.add_theme_font_size_override("font_size", 34)
	title.size = Vector2(520, 44)
	title.position = Vector2(-260, 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 8)

	_stage = Control.new()
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_glow(Vector2(0, 320), Vector2(620, 640), Color(0.55, 0.42, 0.75, 0.30))  # moonlight behind the hero
	_glow(Vector2(0, 520), Vector2(420, 120), Color(0.95, 0.72, 0.38, 0.34))  # and candlelight at their feet
	_stage.add_child(title)
	_shadow(Vector2(0, 516), Vector2(270, 46))
	_figure = HeroPortrait.new()
	_figure.position = Vector2(0, 522)
	_stage.add_child(_figure)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Name your hero"
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.max_length = CharacterFactory.NAME_MAX
	_name_edit.position = Vector2(-150, 556)
	_name_edit.size = Vector2(300, 46)
	_name_edit.add_theme_font_override("font", UITheme.FONT_HEADING)
	_name_edit.add_theme_font_size_override("font_size", 20)
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(func(_t): _on_next())
	_stage.add_child(_name_edit)
	PhonePage.lend_keyboard(_name_edit)
	_class_plate = _outlined_label("", Palette.GOLD, 16)
	_class_plate.position = Vector2(-115, 606)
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
		b.position = Vector2(-154 + i * 158, 640)
		b.size = Vector2(150, 44)
		b.add_theme_font_override("font", UITheme.FONT_HEADING)
		b.theme = UITheme.oak()
		b.add_theme_font_size_override("font_size", 18)
		b.theme_type_variation = &"SecondaryButton"
		for state in ["pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, PlateBox.create("tree_main", ButtonBox.create(Palette.GOLD, Palette.OBSIDIAN, Palette.EMBER)))
		b.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.66))
		AudioManager.wire_button(b)
		b.pressed.connect(_choose_hero.bind(who))
		_stage.add_child(b)
		_hero_buttons[who] = b
	resized.connect(_place_stage)
	_place_stage()


## In the middle of the space beside the panel, whatever the window's shape.
func _place_stage() -> void:
	var gap := size.x - PANEL_WIDTH
	_stage.position.x = roundf(gap / 2.0)
	_figure.scale = Vector2.ONE * clampf(gap / 540.0, 0.9, 1.06)


func _glow(at: Vector2, size: Vector2, color: Color) -> void:
	_shadow(at, size)
	var spot: TextureRect = _stage.get_child(-1)
	var g := Gradient.new()
	g.colors = PackedColorArray([color, Color(color, 0.0)])
	(spot.texture as GradientTexture2D).gradient = g


func _outlined_label(text: String, color: Color, size: int) -> Label:
	var l := UIBuild.label(text)
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", _fs(size))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -PANEL_WIDTH
	panel.offset_right = -28
	panel.offset_top = 8 if InputManager.touch else 24
	panel.offset_bottom = -8 if InputManager.touch else -24
	var frame := Art.frame("window", 24.0, 28.0)
	if frame != null:
		panel.add_theme_stylebox_override("panel", frame)
	else:
		var style := _box(Color(0.06, 0.065, 0.085, 0.94), Color(Palette.GOLD, 0.75), 2, 10, 20.0)
		style.shadow_color = Color(0, 0, 0, 0.55)
		style.shadow_size = 16
		panel.add_theme_stylebox_override("panel", style)
	panel.theme = UITheme.oak()
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6 if InputManager.touch else 12)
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
		b.add_theme_font_size_override("font_size", _fs(17))
		b.custom_minimum_size.y = 44
		b.pressed.connect(_on_step_tab.bind(i))
		steps.add_child(b)
		_step_buttons.append(b)

	var pages := Control.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(pages)
	for builder in [_build_hero, _build_traits, _build_confirm]:
		var page: Control = builder.call()
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.visible = false
		pages.add_child(page)
		_pages.append(page)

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


# --- step 1: hero ------------------------------------------------------------
func _build_hero() -> Control:
	_card = VBoxContainer.new()
	_card.add_theme_constant_override("separation", 7)
	return _card


static func _emblem(id: String) -> Texture2D:
	var painted := Art.codex("emblems/%s.png" % id)
	return painted if painted != null else load("res://assets/ui/emblem/%s.png" % id) as Texture2D


## What a young mage can do on the first day, on one page without scrolling.
func _show_card() -> void:
	_clear(_card)
	var c := GameData.get_class_data(class_id)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(_icon(_emblem(class_id), 60 if InputManager.touch else 58))
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 2)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	titles.add_child(UIBuild.label("Young Mage", &"HeadingLabel"))
	titles.add_child(_card_label("Magic answers your bare hands." if InputManager.touch else "Magic answers your bare hands. Nobody ever taught you why.", &"MutedLabel", true))
	head.add_child(titles)
	_card.add_child(head)
	_card.add_child(_values(c.attributes))
	_card.add_child(_card_label("Your first spells", &"GoldLabel"))
	for a in c.abilities:
		_card.add_child(_spell_row(a))
	if InputManager.touch:
		return
	_card.add_child(_card_label("At level 10 you choose your path", &"GoldLabel"))
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override("separation", 12)
	_card.add_child(ways)
	ways.add_child(_way("archmage", "Archmage", "Stars, lightning and light. Strikes many at once."))
	ways.add_child(_way("necromancer", "Necromancer", "Bones, curses and stolen life. The dead fight at your side."))


## The numbers of the first day, each with its sign.
func _values(all: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for v: Array in [["hp", "Health", all.hp], ["mp", "Mana", all.mp], ["magic", "Magic", all.magic_attack], ["defence", "Defence", all.defense], ["ward", "Ward", all.magic_defense]]:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.3), Color(Palette.GOLD, 0.28), 1, 4, 6.0))
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 7)
		line.add_child(UIBuild.icon("icons/" + v[0], 24))
		if not InputManager.touch:  # the larger letters leave room for the sign and the number only
			line.add_child(_card_label(v[1], &"MutedLabel"))
		line.add_child(_card_label(str(int(v[2])), &"GoldLabel"))
		cell.add_child(line)
		_explain(cell, "%s: %s" % [v[1], VALUE_WORDS[v[0]]])
		row.add_child(cell)
	return row


## What a number is good for: beside the mouse, or for a finger in the line at the page's foot.
func _explain(cell: PanelContainer, words: String) -> void:
	cell.tooltip_text = words
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	cell.mouse_default_cursor_shape = Control.CURSOR_HELP
	var plain := cell.get_theme_stylebox("panel")
	var lit := _box(Color(Palette.GOLD, 0.12), Palette.GOLD, 1, 4, 6.0)
	cell.mouse_entered.connect(func() -> void: cell.add_theme_stylebox_override("panel", lit))
	cell.mouse_exited.connect(func() -> void: cell.add_theme_stylebox_override("panel", plain))
	cell.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_status.text = words
			_status.add_theme_font_size_override("font_size", 15)
			_status.add_theme_color_override("font_color", Palette.BONE))


## One of the two paths, with the clothes that belong to it.
func _way(art: String, title: String, words: String) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.3), Color(Palette.ASHEN, 0.45), 1, 4, 6.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var figure := AtlasTexture.new()
	figure.atlas = load("res://assets/ui/creation/%s_%s.png" % [art, hero])
	figure.region = Rect2(12, 4, 56, 100)
	var picture := _icon(figure, 58)
	picture.custom_minimum_size.y = 84
	row.add_child(picture)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	col.add_child(_card_label(title, &"GoldLabel"))
	var what := _card_label(words, &"MutedLabel", true)
	what.add_theme_font_size_override("font_size", 14)
	col.add_child(what)
	return panel


## One spell: its picture, its name and price, and what it does.
func _spell_row(a: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.28), Color(Palette.ASHEN, 0.45), 1, 4, 8.0 if InputManager.touch else 6.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	row.add_child(_icon(Art.skill_icon(a.id), 76 if InputManager.touch else 44))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var name := _card_label(a.name)
	name.add_theme_font_override("font", UITheme.FONT_HEADING)
	name.add_theme_font_size_override("font_size", _fs(18))
	name.add_theme_color_override("font_color", Palette.GOLD.lightened(0.18))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name)
	top.add_child(_card_label("%d MP  ·  every %s s" % [int(a.cost), str(a.cooldown).trim_suffix(".0")], &"MutedLabel"))
	col.add_child(_card_label(a.description, &"", true))
	return panel


## A size of letters: larger on a phone, where the whole page is 7 cm high.
static func _fs(size: int) -> int:
	return roundi(size * FINGER_FONT) if InputManager.touch else size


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


func _card_label(text: String, variation: StringName = &"", wrap := false, bold := false) -> Label:
	var l := UIBuild.label(text, variation, wrap)
	if variation != &"GoldLabel" and variation != &"HeadingLabel":
		l.add_theme_font_size_override("font_size", _fs(CARD_FONT_SIZE))
	if bold:
		l.add_theme_font_override("font", UITheme.FONT_BODY_BOLD)
	return l


# --- step 2: traits ----------------------------------------------------------
func _build_traits() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 6 if InputManager.touch else 10)
	page.add_child(_card_label("Choose two traits. None is best for everyone.", &"", true))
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
		b.add_theme_font_size_override("font_size", _fs(15))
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
	_trait_detail = _card_label("", &"MutedLabel", true)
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
	crest.visible = not InputManager.touch  # the letters need the room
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
		detail.add_theme_font_size_override("font_size", _fs(14))
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail.custom_minimum_size.y = 40
		line.add_child(detail)
		col.add_child(line)

	var kit := HBoxContainer.new()
	kit.add_theme_constant_override("separation", 14)
	_summary.add_child(kit)
	var bag := _pictures(_tile(kit, "You set out with"))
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
	l.add_theme_font_size_override("font_size", _fs(12))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(_fs(66), 34)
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
		var plate := PlateBox.create("tree_main" if b == i else "tree", ButtonBox.create(Palette.GOLD, Palette.OBSIDIAN, Palette.EMBER),
			Color.WHITE if b <= _furthest_step() or b == i else Color(0.6, 0.6, 0.64))
		for state in ["normal", "hover", "pressed", "disabled"]:
			btn.add_theme_stylebox_override(state, plate)
	_back.text = "Main Menu" if i == 0 else "Back"
	_next.text = "Begin Your Story" if i == STEPS.size() - 1 else "Next"
	_status.text = ""
	match i:
		0:
			if not InputManager.touch:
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
	_show_card()
	_refresh_preview()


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
	_figure.show_hero(hero)
	_class_plate.text = "Level 1 Mage"
