class_name QuestLog
extends CenterContainer
## The quest window (J): active and finished quests on the left, the chosen
## one's story, objectives and rewards on the right.

signal closed
signal changed

const TABS := ["Active", "Completed"]

var tab := 0
var selected: StringName = &""
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(920, 580)
	var frame := Art.frame("panel", 24.0, 26.0)
	if frame != null:
		panel.add_theme_stylebox_override("panel", frame)
	add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	panel.add_child(_box)


func open() -> void:
	tab = 0
	selected = &""
	visible = true
	_rebuild()


func _ids() -> Array[StringName]:
	return QuestManager.ids_in_state(QuestManager.State.ACTIVE if tab == 0 else QuestManager.State.COMPLETED)


func _rebuild() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var title := UIBuild.label("Quests", &"HeadingLabel")
	title.custom_minimum_size.x = 250
	head.add_child(title)
	for i in TABS.size():
		var count := QuestManager.ids_in_state(QuestManager.State.ACTIVE if i == 0 else QuestManager.State.COMPLETED).size()
		var b := UIBuild.button("%s  (%d)" % [TABS[i], count], 170)
		b.disabled = i == tab
		b.add_theme_color_override("font_disabled_color", Palette.GOLD)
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
	list_scroll.custom_minimum_size = Vector2(290, 440)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(list_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	list_scroll.add_child(list)
	var focus: Button = null
	for id in ids:
		var def := QuestManager.definition(id)
		var mark := "?  " if QuestManager.is_ready(id) else ""
		var b := UIBuild.button(mark + str(def.get("name", id)), 280)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.toggle_mode = true
		b.button_pressed = id == selected
		if QuestManager.is_ready(id):
			b.add_theme_color_override("font_color", Palette.GOLD)
		AudioManager.wire_button(b)
		b.pressed.connect(func() -> void:
			selected = id
			_rebuild())
		list.add_child(b)
		if id == selected:
			focus = b

	row.add_child(VSeparator.new())
	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(detail_scroll)
	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	detail_scroll.add_child(detail)
	if selected == &"":
		var none := "No quests under way. Look for a gold ! over someone's head." if tab == 0 else "No quests finished yet."
		detail.add_child(UIBuild.label(none, &"MutedLabel", true))
	else:
		_detail(detail, selected)
	if focus != null:
		focus.grab_focus()


func _detail(box: VBoxContainer, id: StringName) -> void:
	var def := QuestManager.definition(id)
	var giver: String = GameData.npc(def.get("giver", "")).get("name", "")
	var done := QuestManager.state(id) == QuestManager.State.COMPLETED
	box.add_child(UIBuild.label(str(def.get("name", id)), &"HeadingLabel", true))
	box.add_child(UIBuild.label("%s quest  ·  from %s" % [def.get("category", ""), giver], &"MutedLabel"))
	box.add_child(UIBuild.label(str(def.get("summary", "")), &"", true))
	box.add_child(UIBuild.label("Objectives", &"GoldLabel"))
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
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(130, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = need
		bar.value = n
		var back := StyleBoxFlat.new()
		back.bg_color = Palette.OBSIDIAN_DEEP
		back.border_color = Palette.ASHEN
		back.set_border_width_all(1)
		var fill := StyleBoxFlat.new()
		fill.bg_color = Color("6f9a5c") if n >= need else Palette.GOLD
		bar.add_theme_stylebox_override("background", back)
		bar.add_theme_stylebox_override("fill", fill)
		line.add_child(bar)
		var num := UIBuild.label("%d / %d" % [n, need])
		num.custom_minimum_size.x = 52
		line.add_child(num)
		box.add_child(line)
	box.add_child(UIBuild.label("Rewards", &"GoldLabel"))
	var r: Dictionary = def.get("rewards", {})
	var rewards := HBoxContainer.new()
	rewards.add_theme_constant_override("separation", 14)
	rewards.add_child(UIBuild.label("%d EXP" % int(r.get("exp", 0))))
	rewards.add_child(UIBuild.label("%d gold" % int(r.get("gold", 0))))
	for item_id in r.get("items", {}):
		var icon := TextureRect.new()
		icon.texture = Art.item_icon(item_id)
		icon.texture_filter = Art.filter_for(icon.texture)
		icon.custom_minimum_size = Vector2(36, 36)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rewards.add_child(icon)
		var name := GameData.item_name(item_id)
		var n := int(r.items[item_id])
		rewards.add_child(UIBuild.label(name + (" x%d" % n if n > 1 else ""), &"MutedLabel"))
	box.add_child(rewards)
	if done:
		box.add_child(UIBuild.label("Completed.", &"GoldLabel"))
		return
	if QuestManager.is_ready(id):
		box.add_child(UIBuild.label("Ready: return to %s to claim your reward." % giver, &"GoldLabel"))
	var tracked := id in QuestManager.tracked()
	var track := UIBuild.button("Stop showing on screen" if tracked else "Show on screen", 260)
	track.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	AudioManager.wire_button(track)
	track.pressed.connect(func() -> void:
		QuestManager.set_tracked(id, not tracked)
		changed.emit()
		_rebuild())
	box.add_child(track)
