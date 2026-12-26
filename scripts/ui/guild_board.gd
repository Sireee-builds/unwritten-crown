class_name GuildBoard
extends CenterContainer
## The board in the hall of the Adventurers Guild: a tab for each rank of quest, the sheets
## that hang there today, and the chosen one's words, goals and pay beside them.

signal closed
signal taken(id: StringName)
signal walk_wanted(id: StringName)

const TRIAL := "Trial"
const CARD := Vector2(214, 206)

var rank := "F"
var selected: StringName = &""
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1000, 620)
	UIBuild.window_frame(panel, 26.0)
	add_child(panel)
	UIBuild.fit_screen(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	panel.add_child(_box)


## Opens at the trial if one waits, else at the highest rank the hero may take.
func open() -> void:
	rank = "F"
	selected = &""
	for r: String in Contracts.RANKS:
		if _sheets(r).any(func(id: StringName) -> bool: return QuestManager.is_available(id) or QuestManager.state(id) == QuestManager.State.ACTIVE):
			rank = r
	if not _sheets(TRIAL).is_empty():
		rank = TRIAL
	visible = true
	rebuild()


func _sheets(of: String) -> Array:
	if of == TRIAL:
		return QuestManager.contracts.keys().filter(func(id: String) -> bool: return QuestManager.contracts[id].has("trial")).map(func(id: String) -> StringName: return StringName(id))
	return Contracts.today(of).filter(func(id: String) -> bool: return QuestManager.contracts.has(id)).map(func(id: String) -> StringName: return StringName(id))


func rebuild() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := UIBuild.label("Guild Board", &"HeadingLabel")
	title.custom_minimum_size.x = 168
	head.add_child(title)
	for r: String in Contracts.RANKS + ([TRIAL] if not _sheets(TRIAL).is_empty() else []):
		head.add_child(_tab(r))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(space)
	head.add_child(UIBuild.close_button(func() -> void: closed.emit()))
	_box.add_child(head)
	_box.add_child(HSeparator.new())
	var standing := HBoxContainer.new()
	standing.add_theme_constant_override("separation", 10)
	standing.add_child(_picture(load("res://assets/ui/kingdom/%s.png" % GuildRank.BADGES[GuildRank.rank()]), 34))
	var words := _small(GuildRank.words(), Palette.MUTED_TEXT)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	standing.add_child(words)
	if rank != TRIAL:
		standing.add_child(_small("Rank %s  ·  levels %d to %d" % [rank, Contracts.LEVELS[rank][0], Contracts.LEVELS[rank][1]], Contracts.COLORS[rank]))
	_box.add_child(standing)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(row)
	var ids := _sheets(rank)
	if not selected in ids:
		var open := ids.filter(func(id: StringName) -> bool: return QuestManager.is_available(id))
		selected = open[0] if not open.is_empty() else ids[0] if not ids.is_empty() else &""
	var grid := GridContainer.new()
	grid.columns = 2
	grid.custom_minimum_size.x = CARD.x * 2 + 10
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	row.add_child(grid)
	for id: StringName in ids:
		grid.add_child(_card(id))
	if rank != TRIAL and ids.size() < 4:
		grid.add_child(_empty())
	row.add_child(VSeparator.new())
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	if selected != &"":
		_details(side)


func _tab(r: String) -> Button:
	var b := UIBuild.button(r if r == TRIAL else "", 60)
	b.name = "Tab" + r
	UIBuild.style_tab(b, r == rank)
	b.custom_minimum_size.x = 96.0 if r == TRIAL else 64.0
	if r != TRIAL:
		b.tooltip_text = "Rank " + r
		var seal := _seal(r, 30)
		b.add_child(seal)
		seal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	AudioManager.wire_button(b)
	b.pressed.connect(func() -> void:
		rank = r
		selected = &""
		rebuild())
	return b


## The seal of a rank of quest, from F to S.
static func _seal(r: String, side: float) -> TextureRect:
	return _picture(load("res://assets/ui/guild/rank_%s.png" % r.to_lower()), side)


## One sheet: its picture, its name and how it stands.
func _card(id: StringName) -> Button:
	var def := QuestManager.definition(id)
	var free := QuestManager.is_available(id)
	var b := Button.new()
	b.name = String(id)
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_NONE
	var color: Color = Contracts.COLORS.get(rank, Palette.GOLD)
	for state in ["normal", "hover", "pressed", "focus"]:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(color, 0.16) if id == selected else Color(Palette.BONE, 0.09 if state == "hover" else 0.04)
		back.border_color = Color(color, 1.0 if id == selected else 0.6 if state == "hover" else 0.3)
		back.set_border_width_all(2 if id == selected else 1)
		back.set_corner_radius_all(5)
		b.add_theme_stylebox_override(state, back)
	AudioManager.wire_button(b)
	b.pressed.connect(func() -> void:
		if id != selected and Contracts.taken_by(String(id)) != "":
			AudioManager.play_npc_line("val_elspeth_5")
		selected = id
		rebuild())
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var picture := _picture(Contracts.icon(id), 92)
	picture.modulate = Color.WHITE if free or QuestManager.state(id) == QuestManager.State.ACTIVE else Color(0.62, 0.62, 0.66, 0.75)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(picture)
	var name := _small(str(def.name), Palette.BONE if free else Palette.MUTED_TEXT, true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name.custom_minimum_size.y = 44
	box.add_child(name)
	var state := _standing(id)
	var note := _small(state[0], state[1])
	note.add_theme_font_size_override("font_size", 13)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	if rank != TRIAL:
		var seal := _seal(rank, 38)
		seal.position = Vector2(8, 8)
		seal.size = Vector2(38, 38)
		b.add_child(seal)
	if state[2] != "":
		var stamp := _picture(Contracts.mark(state[2]), 42)
		stamp.position = Vector2(CARD.x - 50, 8)
		stamp.size = Vector2(42, 42)
		b.add_child(stamp)
	return b


## How a sheet stands: the words under it, their colour, and a stamp.
func _standing(id: StringName) -> Array:
	var by := Contracts.taken_by(String(id))
	if by != "":
		return ["Taken by %s" % GuildLife.name_of(by), Palette.MUTED_TEXT, "taken"]
	match QuestManager.state(id):
		QuestManager.State.COMPLETED:
			return ["Done for today", Palette.MUTED_TEXT, "done"]
		QuestManager.State.ACTIVE:
			return ["Ready to hand in" if QuestManager.is_ready(id) else "You have taken this", Palette.GOLD, ""]
	var def := QuestManager.definition(id)
	if QuestManager.is_available(id):
		return ["Level %d" % QuestManager.level_of(id), Contracts.COLORS.get(rank, Palette.GOLD), ""]
	if int(def.get("needs", 0)) > GuildRank.rank():
		return ["Needs rank %s" % GuildRank.RANKS[int(def.needs)][0], Color("d98a6a"), ""]
	return ["Level %d, too hard yet" % QuestManager.level_of(id), Color("d98a6a"), ""]


## Where the fourth sheet of the day will hang.
func _empty() -> Control:
	var plate := PanelContainer.new()
	plate.custom_minimum_size = CARD
	var back := StyleBoxFlat.new()
	back.bg_color = Color(Palette.BONE, 0.015)
	back.border_color = Color(Palette.ASHEN, 0.25)
	back.set_border_width_all(1)
	back.set_corner_radius_all(5)
	back.set_content_margin_all(16)
	plate.add_theme_stylebox_override("panel", back)
	var words := _small("One more is pinned up here at noon.", Palette.ASHEN, true)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	plate.add_child(words)
	return plate


func _details(side: VBoxContainer) -> void:
	var id := selected
	var def := QuestManager.definition(id)
	# all of it is written in dark ink on an old sheet
	var sheet := PanelContainer.new()
	sheet.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var paper := StyleBoxTexture.new()
	paper.texture = load("res://assets/ui/guild/quest_sheet.png")
	paper.content_margin_left = 30
	paper.content_margin_right = 26
	paper.content_margin_top = 32
	paper.content_margin_bottom = 28
	sheet.add_theme_stylebox_override("panel", paper)
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	side.add_child(sheet)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 5)
	scroll.add_child(page)
	var title := UIBuild.label(str(def.name), &"HeadingLabel", true)
	title.add_theme_font_size_override("font_size", 25)
	page.add_child(title)
	var kind := "The trial" if def.has("trial") else str(Contracts.KINDS[def.kind])
	page.add_child(_small("%s  ·  level %d  ·  %s" % [kind, QuestManager.level_of(id), def.land], Palette.GOLD, true))
	page.add_child(_small("\"%s\"" % def.summary if not def.has("trial") else str(def.summary), Palette.BONE, true))
	if def.has("from"):
		var from := _small(str(def.from), Palette.MUTED_TEXT, true)
		from.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		page.add_child(from)
	page.add_child(_small("What to do", Palette.GOLD))
	page.add_child(QuestCard.goals(id))
	page.add_child(_small("Your reward", Palette.GOLD))
	page.add_child(QuestCard.rewards(id))
	if def.has("points"):
		page.add_child(_small("%d points for your rank in the guild" % int(def.points), Palette.SILVER))
	_in_ink(page)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	side.add_child(foot)
	var state := QuestManager.state(id)
	if QuestManager.is_available(id):
		var b := UIBuild.plate_button("Take this quest", "", true)
		b.name = "Take"
		b.pressed.connect(func() -> void: taken.emit(id))
		foot.add_child(b)
	elif state == QuestManager.State.ACTIVE:
		var b := UIBuild.plate_button("Walk there")
		b.pressed.connect(func() -> void: walk_wanted.emit(id))
		foot.add_child(b)
		if QuestManager.is_ready(id):
			foot.add_child(_small("Hand it in at %s's table." % str(GameData.npc(Contracts.MASTER).name).get_slice(" ", 0), Palette.GOLD, true))
	elif state == QuestManager.State.COMPLETED:
		foot.add_child(_small("Done. It will hang here again in a few days.", Palette.MUTED_TEXT, true))
	else:
		foot.add_child(_small(QuestManager.missing(id), Color("d98a6a"), true))
	for c in foot.get_children():
		if c is Label:
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL


## Light words become dark ones: headings and gold in brown, the quiet ones greyer.
static func _in_ink(of: Node) -> void:
	for c in of.get_children():
		if c is Label:
			var was: Color = c.get_theme_color("font_color")
			var ink := Color("2f2115")
			if was.is_equal_approx(Palette.GOLD) or c.theme_type_variation in [&"HeadingLabel", &"GoldLabel"]:
				ink = Color("7c2f16")
			elif was.is_equal_approx(Palette.MUTED_TEXT) or was.is_equal_approx(Palette.ASHEN) or was.is_equal_approx(Palette.SILVER):
				ink = Color("6b563c")
			c.add_theme_color_override("font_color", ink)
			c.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
			c.add_theme_constant_override("outline_size", 0)
		_in_ink(c)


static func _picture(texture: Texture2D, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = texture
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.custom_minimum_size = Vector2(side, side)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func _small(text: String, color: Color, wrap := false) -> Label:
	var l := UIBuild.label(text, &"", wrap)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", color)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
