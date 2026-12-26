class_name QuestLog
extends CenterContainer
## The quest window (J): active, coming and finished quests on the left, the
## chosen one's story, objectives and rewards on the right.

signal closed
signal changed
signal walk_wanted(id: StringName)  # the hero shall walk there by themself

const TABS := ["Active", "Upcoming", "Completed"]

var tab := 0
var selected: StringName = &""
var _box: VBoxContainer
var _list: VBoxContainer
var _page: VBoxContainer
var _foot: HBoxContainer  # the buttons, which stay in place while the page scrolls


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1000, 610)
	UIBuild.window_frame(panel, 26.0)
	add_child(panel)
	UIBuild.fit_screen(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	panel.add_child(_box)


func open() -> void:
	tab = 0
	selected = &""
	visible = true
	_rebuild()


func _ids() -> Array[StringName]:
	return _in_tab(tab)


func _in_tab(which: int) -> Array[StringName]:
	match which:
		0:
			return QuestManager.ids_in_state(QuestManager.State.ACTIVE)
		1:
			return QuestManager.open_contracts().filter(func(id: StringName) -> bool: return QuestManager.is_available(id)) + QuestManager.upcoming()
	return QuestManager.ids_in_state(QuestManager.State.COMPLETED)


func _rebuild() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var title := UIBuild.label("Quests", &"HeadingLabel")
	title.custom_minimum_size.x = 150
	head.add_child(title)
	for i in TABS.size():
		var count := _in_tab(i).size()
		var b := UIBuild.button("%s  (%d)" % [TABS[i], count], 170)
		UIBuild.style_tab(b, i == tab)
		AudioManager.wire_button(b)
		b.pressed.connect(func() -> void:
			tab = i
			selected = &""
			_rebuild())
		head.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(UIBuild.close_button(func() -> void: closed.emit()))
	_box.add_child(head)
	_box.add_child(HSeparator.new())

	var ids := _ids()
	if not selected in ids:
		selected = ids[0] if not ids.is_empty() else &""
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(row)

	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(296, 440)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	list_scroll.add_child(list)
	_list = list
	var focus: Button = null
	var group := ""
	for id in ids:
		if tab == 1:
			var part := "On the guild's board" if QuestManager.contracts.has(String(id)) else "Ready to start" if QuestManager.is_available(id) else "Valedorn: %s" % QuestManager.definition(id).land if QuestManager.definition(id).has("land") else "Later"
			if part != group:
				group = part
				var heading := UIBuild.label(part, &"GoldLabel")
				heading.add_theme_font_size_override("font_size", 14)
				list.add_child(heading)
		var b := _row(id)
		list.add_child(b)
		if id == selected:
			focus = b

	row.add_child(VSeparator.new())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(detail_scroll)
	_foot = HBoxContainer.new()
	_foot.add_theme_constant_override("separation", 12)
	right.add_child(_foot)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	detail_scroll.add_child(detail)
	_page = detail
	_fill_page()
	if focus != null:
		focus.grab_focus()


## Another quest is chosen. Only its row, the last one's and the page are drawn
## anew, so the list stays where it was scrolled to.
func _choose(id: StringName) -> void:
	var last := selected
	selected = id
	for b in _list.get_children():
		if b.has_meta("quest") and (b.get_meta("quest") == last or b.get_meta("quest") == id):
			var fresh := _row(b.get_meta("quest"))
			var at := b.get_index()
			_list.remove_child(b)
			b.queue_free()
			_list.add_child(fresh)
			_list.move_child(fresh, at)
			if fresh.get_meta("quest") == id:
				fresh.grab_focus()
	_fill_page()


## The page on the right, from its top.
func _fill_page() -> void:
	for c in _page.get_children() + _foot.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	(_page.get_parent() as ScrollContainer).scroll_vertical = 0
	var detail := _page
	if selected == &"":
		var none := "No quests under way. Look for a gold ! over someone's head." if tab == 0 else "Nothing new for now." if tab == 1 else "No quests finished yet."
		detail.add_child(UIBuild.label(none, &"MutedLabel", true))
	else:
		_detail(detail, selected)
	_foot.visible = _foot.get_child_count() > 0


## The giver's own words, and where to go once the quest has begun.
func _words(box: VBoxContainer, id: StringName, giver: String) -> void:
	var def := QuestManager.definition(id)
	var said: Array = def.get("complete" if QuestManager.state(id) == QuestManager.State.COMPLETED else "offer", [])
	if QuestManager.state(id) == QuestManager.State.ACTIVE and not QuestManager.is_ready(id):
		box.add_child(UIBuild.label("Where to go", &"GoldLabel"))
		said = [def.get("progress", "")]
	elif def.has("rank") and QuestManager.state(id) != QuestManager.State.COMPLETED:
		return  # the sheet says it all
	elif not said.is_empty():
		box.add_child(UIBuild.label("What %s said" % giver if QuestManager.state(id) != QuestManager.State.INACTIVE else "Word from %s" % giver, &"GoldLabel"))
		said = said.slice(0, 1)
	for line: String in said:
		var l := UIBuild.label(line, &"MutedLabel", true)
		l.add_theme_font_size_override("font_size", 15)
		box.add_child(l)


## One quest in the list: its level in a small box, then its name.
func _row(id: StringName) -> Button:
	var open := tab != 1 or QuestManager.is_available(id)
	var ready := QuestManager.is_ready(id)
	var b := Button.new()
	b.set_meta("quest", id)
	b.pressed.connect(_choose.bind(id))
	b.custom_minimum_size = Vector2(0, 32)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.toggle_mode = true
	b.button_pressed = id == selected
	for state in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
		var chosen: bool = "pressed" in state or (state == "focus" and id == selected)
		var back := StyleBoxFlat.new()
		back.bg_color = Color(Palette.GOLD, 0.16) if chosen else Color(Palette.BONE, 0.07 if state == "hover" else 0.025)
		back.border_color = Palette.GOLD
		back.border_width_left = 3 if chosen else 0
		back.set_corner_radius_all(3)
		b.add_theme_stylebox_override(state, back)
	AudioManager.wire_button(b)
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 9
	line.offset_right = -6
	line.add_theme_constant_override("separation", 9)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(line)
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(28, 20)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(Palette.OBSIDIAN_DEEP, 0.9)
	edge.border_color = Color(Palette.GOLD if open else Palette.ASHEN, 0.7)
	edge.set_border_width_all(1)
	edge.set_corner_radius_all(3)
	chip.add_theme_stylebox_override("panel", edge)
	var level := UIBuild.label("?" if ready else str(QuestManager.level_of(id)))
	level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level.add_theme_font_size_override("font_size", 13)
	level.add_theme_color_override("font_color", Palette.GOLD if open else Palette.MUTED_TEXT)
	chip.add_child(level)
	line.add_child(chip)
	var title := UIBuild.label(str(QuestManager.definition(id).get("name", id)))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Palette.GOLD.lightened(0.2) if id == selected or ready else Palette.BONE if open else Palette.MUTED_TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(title)
	return b


func _detail(box: VBoxContainer, id: StringName) -> void:
	var def := QuestManager.definition(id)
	var giver: String = GameData.npc(def.get("giver", "")).get("name", "")
	var done := QuestManager.state(id) == QuestManager.State.COMPLETED
	var from: String = def.get("from", giver)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	var face: Control = GuildBoard._picture(Contracts.icon(id), 84) if def.has("contract") else _face_of(str(def.get("giver", "")))
	if face != null:
		head.add_child(face)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	names.add_child(UIBuild.label(str(def.get("name", id)), &"HeadingLabel", true))
	names.add_child(UIBuild.label("%s quest%s  ·  level %d  ·  from %s" % [def.get("category", ""), "  ·  rank %s" % def.rank if def.has("rank") else "", QuestManager.level_of(id), from], &"MutedLabel"))
	var hidden := QuestManager.is_secret(id)
	box.add_child(UIBuild.label(str(def.hint if hidden else def.get("summary", "")), &"", true))
	if hidden:
		box.add_child(UIBuild.label(QuestManager.missing(id), &"GoldLabel", true))
		return
	if def.has("more") and QuestManager.state(id) == QuestManager.State.INACTIVE:
		box.add_child(UIBuild.label(str(def.more), &"MutedLabel", true))
	var todo := _framed(box, "Objectives")
	var counts := QuestManager.progress(id)
	var objs: Array = def.get("objectives", [])
	for i in objs.size():
		var need := int(objs[i].count)
		var n: int = need if done else (counts[i] if i < counts.size() else 0)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		var text := UIBuild.label(str(objs[i].label), &"MutedLabel" if n >= need else &"")
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(text)
		if need > 1:
			var bar := ProgressBar.new()
			bar.show_percentage = false
			bar.custom_minimum_size = Vector2(140, 13)
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.max_value = need
			bar.value = n
			UIBuild.style_progress(bar, Color(0.62, 0.95, 0.6) if n >= need else Color.WHITE)
			line.add_child(bar)
		var num := UIBuild.label("Done" if n >= need else "%d / %d" % [n, need] if need > 1 else "To do", &"GoldLabel" if n >= need else &"")
		num.custom_minimum_size.x = 52
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(num)
		todo.add_child(line)
	var gift := _framed(box, "Rewards")
	gift.add_child(QuestCard.rewards(id))
	var gains := QuestCard.gains(id)
	if gains != "":
		gift.add_child(UIBuild.label("For good: " + gains, &"MutedLabel", true))
	_words(box, id, giver)
	if QuestManager.state(id) == QuestManager.State.INACTIVE:
		var need := QuestManager.missing(id)
		box.add_child(UIBuild.label(need if need != "" else "Take it from the board in the guild, or speak with %s." % giver if def.has("contract") else "Speak with %s to take it on." % giver, &"GoldLabel", true))
		if need == "":
			_foot.add_child(_walk_button(id))
		return
	if done:
		box.add_child(UIBuild.label("Completed.", &"GoldLabel"))
		return
	if QuestManager.is_ready(id):
		box.add_child(UIBuild.label("Ready: return to %s to claim your reward." % giver, &"GoldLabel"))
	var tracked := id in QuestManager.tracked()
	_foot.add_child(_walk_button(id))
	var track := UIBuild.plate_button("Hide from screen" if tracked else "Show on screen")
	track.pressed.connect(func() -> void:
		QuestManager.set_tracked(id, not tracked)
		changed.emit()
		_fill_page())
	_foot.add_child(track)


func _walk_button(id: StringName) -> Button:
	var b := UIBuild.plate_button("Walk there")
	b.pressed.connect(func() -> void: walk_wanted.emit(id))
	return b


## A plate with a heading and room for what belongs to it.
func _framed(box: VBoxContainer, heading: String) -> VBoxContainer:
	var plate := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(Palette.BONE, 0.035)
	back.border_color = Color(Palette.GOLD, 0.32)
	back.set_border_width_all(1)
	back.set_corner_radius_all(4)
	back.content_margin_left = 14
	back.content_margin_right = 14
	back.content_margin_top = 7
	back.content_margin_bottom = 10
	plate.add_theme_stylebox_override("panel", back)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", 5)
	plate.add_child(inside)
	inside.add_child(UIBuild.label(heading, &"GoldLabel"))
	box.add_child(plate)
	return inside


## The painted portrait of whoever gives the quest, or null.
func _face_of(who: String) -> Control:
	var def := GameData.npc(who)
	var painted := Art.codex("portraits/%s.png" % Citizen.painting(who, def))
	if painted == null:
		return null
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(76, 76)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var edge := StyleBoxFlat.new()
	edge.bg_color = Palette.OBSIDIAN_DEEP
	edge.border_color = Palette.GOLD.darkened(0.15)
	edge.set_border_width_all(2)
	edge.set_corner_radius_all(3)
	edge.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", edge)
	var picture := TextureRect.new()
	picture.texture = painted
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(picture)
	return frame
