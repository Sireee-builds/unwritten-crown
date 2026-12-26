class_name CharacterPanel
extends CenterContainer
## The character screen (C): attributes, stats and the hero's look.
## The skill tree (K): see skill_tree.gd. The achievements and the collection: see book_page.gd.

signal changed
signal closed

const TABS := ["Character", "Skill Tree", "Achievements", "Collection"]

var world: Node
var tab := 0
var tree: SkillTree
var _box: VBoxContainer
var _focus_key := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 0)
	panel.minimum_size_changed.connect(func() -> void: panel.set_deferred("size", Vector2.ZERO))
	UIBuild.window_frame(panel, 24.0)
	add_child(panel)
	UIBuild.fit_screen(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	panel.add_child(_box)


func open(which := 0) -> void:
	tab = which
	_focus_key = ""
	visible = true
	_rebuild()


func _rebuild() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var first: Button = null
	for i in TABS.size():
		var b := _button(TABS[i], "tab%d" % i, _show_tab.bind(i), 170)
		UIBuild.style_tab(b, i == tab)
		b.add_theme_color_override("font_disabled_color", Palette.GOLD)
		head.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(UIBuild.close_button(func() -> void: closed.emit()))
	_box.add_child(head)
	if tab == 0:
		_build_character()
	elif tab >= 2:
		var list: BookPage = AchievementList.new() if tab == 2 else CollectionBook.new()
		_box.add_child(list)
		list.focus()
		return
	else:
		tree = SkillTree.new()
		tree.changed.connect(func() -> void: changed.emit())
		_box.add_child(tree)
		tree.focus()
		return
	# keep keyboard focus on the button that was just used
	for b in find_children("*", "Button", true, false):
		if b.disabled or b.focus_mode == Control.FOCUS_NONE:
			continue
		if first == null:
			first = b
		if first != null and str(first.get_meta("key", "")).begins_with("tab") and not str(b.get_meta("key", "")).begins_with("tab"):
			first = b  # prefer a button in the page over the tabs
		if b.get_meta("key", "") == _focus_key:
			first = b
			break
	if first != null:
		first.grab_focus()


func _show_tab(i: int) -> void:
	tab = i
	_rebuild.call_deferred()  # the button that was pressed is still at work


func _button(text: String, key: String, action: Callable, width := 120.0) -> Button:
	var b := UIBuild.button(text, width)
	b.custom_minimum_size.y = 38
	return _keyed(b, key, action)


func _keyed(b: Button, key: String, action: Callable) -> Button:
	b.set_meta("key", key)
	AudioManager.wire_button(b)
	b.pressed.connect(func() -> void:
		_focus_key = key
		action.call())
	return b


## What the hero is called in Valedorn, and how far it is to the next name.
func _name_in_the_city() -> Control:
	var has := Renown.points()
	var from: int = Renown.NAMES[Renown.rank()][1]
	var note := ("%d of %d to \"%s\"" % [has, Renown.next(), Renown.NAMES[Renown.rank() + 1][0]] if Renown.next() > 0 else "The whole city knows you") + ("  ·  shops %d%% cheaper" % roundi(Renown.discount() * 100) if Renown.discount() > 0.0 else "")
	return _climb("Your name in Valedorn", Renown.title(), has - from, Renown.next() - from, note, 310)


## The rank in the guild, with its badge.
func _rank_in_the_guild() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_art(load("res://assets/ui/kingdom/%s.png" % GuildRank.BADGES[GuildRank.rank()]), 56))
	var from: int = GuildRank.RANKS[GuildRank.rank()][1]
	var note := "The highest there is" if GuildRank.next() == 0 else "The trial hangs on the board" if GuildRank.trial() > 0 else "%d of %d to %s" % [GuildRank.points(), GuildRank.next(), GuildRank.RANKS[GuildRank.rank() + 1][0]]
	row.add_child(_climb("Guild rank", GuildRank.title(), GuildRank.points() - from, GuildRank.next() - from, note, 190))
	return row


func _climb(title: String, name_now: String, has: int, needs: int, words: String, wide: float) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.custom_minimum_size.x = wide
	var line := HBoxContainer.new()
	line.add_child(_wide(UIBuild.label(title, &"MutedLabel")))
	line.add_child(UIBuild.label(name_now, &"GoldLabel"))
	box.add_child(line)
	box.add_child(BookPage._bar(has if needs > 0 else 1, maxi(1, needs), 8.0))
	var note := UIBuild.label(words, &"MutedLabel")
	note.add_theme_font_size_override("font_size", 13)
	box.add_child(note)
	return box


func _build_character() -> void:
	var ch := GameManager.character
	var a: Dictionary = ch.attributes
	var cls: String = GameData.get_class_data(str(ch.get("class", ""))).get("name", "")
	var spec := Progression.specialization()
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 20)
	who.add_child(_art(Art.codex("emblems/mage.png"), 52))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.add_child(UIBuild.label(str(ch.get("name", "")), &"HeadingLabel"))
	names.add_child(UIBuild.label("Level %d %s" % [int(ch.level), spec.get("name", cls)], &"MutedLabel"))
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_child(names)
	if EventManager.get_flag(&"seen_valedorn"):
		if GuildRank.rank() > 0:
			who.add_child(_rank_in_the_guild())
		who.add_child(_name_in_the_city())
	_box.add_child(who)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	_box.add_child(columns)
	var left := _card(columns, "Attributes", "")
	for key in ["strength", "agility", "intelligence", "vitality"]:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 34
		row.add_theme_constant_override("separation", 10)
		row.add_child(UIBuild.icon("icons/" + {"strength": "attack", "agility": "speed", "intelligence": "magic", "vitality": "hp"}[key], 24))
		row.add_child(_wide(UIBuild.label(key.capitalize())))
		row.add_child(UIBuild.label(str(int(a.get(key, 0))), &"GoldLabel"))
		left.add_child(row)

	var right := GridContainer.new()
	right.columns = 2
	right.add_theme_constant_override("h_separation", 26)
	right.add_theme_constant_override("v_separation", 5)
	_card(columns, "Stats", "").add_child(right)
	for s in [["hp", "HP", "hp"], ["mp", "MP", "mp"], ["attack", "Attack", "attack"], ["magic", "Magic", "magic_attack"],
			["defence", "Defence", "defense"], ["defence", "Ward", "magic_defense"]]:
		right.add_child(_stat(s[0], s[1], str(int(Equipment.stat(s[2])))))
	right.add_child(_stat("attack", "Critical", "%d%%" % roundi((float(a.crit_rate) + Progression.modifier("crit_bonus")) * 100)))
	right.add_child(_stat("exp", "Crit hit", "%d%%" % roundi((float(a.crit_damage) + Progression.modifier("crit_damage_bonus")) * 100)))

	_festivals(columns)

	var presets := _card(_box, "Skill presets", "Keep how your skills are laid out, and change with one press")
	var four := HBoxContainer.new()
	four.add_theme_constant_override("separation", 10)
	presets.add_child(four)
	for i in Progression.PRESETS:
		four.add_child(_preset_tile(i))

	var all := Looks.wardrobe()
	var more := all.any(func(l): return not Looks.unlocked(l))
	var wardrobe := _card(_box, "Look", "Better clothes as you grow" if more else "")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	wardrobe.add_child(row)
	for look in all:
		row.add_child(_look_tile(look))


## When the next festival is in the village and in the city, or how long this one lasts.
func _festivals(columns: Container) -> void:
	var box := _card(columns, "Festivals", "")
	box.add_theme_constant_override("separation", 14)
	(box.get_parent() as Control).size_flags_stretch_ratio = 1.35
	for place: Array in [["greenfield", "Ashbrook"], ["kingdom", "Valedorn"]]:
		var t := Festival.timer(place[0])
		var one := _climb(place[1], t.name, int(t.part * 1000), 1000, t.words, 330)
		if t.on:
			(one.get_child(2) as Label).add_theme_color_override("font_color", Palette.GOLD)
		box.add_child(one)


## One kept arrangement: its skills as they lie on the keys, a row for each set of four.
func _preset_tile(i: int) -> Control:
	var kept := Progression.preset(i)
	var used := Progression.preset_in_use(i)
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.GOLD, 0.1) if used else Color(0, 0, 0, 0.3)
	style.border_color = Palette.GOLD if used else Color(Palette.ASHEN, 0.7)
	style.set_border_width_all(2 if used else 1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(9)
	tile.add_theme_stylebox_override("panel", style)
	var across := HBoxContainer.new()
	across.add_theme_constant_override("separation", 10)
	tile.add_child(across)
	var grid := GridContainer.new()
	grid.columns = Progression.SLOTS
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for gap in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(gap, 3)
	across.add_child(grid)
	for at in Progression.SLOTS * Progression.SETS:
		var id: String = kept[at] if not kept.is_empty() else ""
		var place := Panel.new()
		place.custom_minimum_size = Vector2(25, 25)
		place.mouse_filter = Control.MOUSE_FILTER_PASS
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.10, 0.11, 0.14)
		box.border_color = Color(Palette.ASHEN, 0.7)
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		place.add_theme_stylebox_override("panel", box)
		if id != "":
			var pic := _art(Art.skill_icon(id), 0)
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
			pic.modulate = Color.WHITE if Progression.knows(id) else Color(0.35, 0.35, 0.4)
			place.add_child(pic)
			place.tooltip_text = str(Progression.node(id).get("name", ""))
		grid.add_child(place)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 4)
	across.add_child(side)
	var title := UIBuild.label("Preset %d" % (i + 1), &"GoldLabel" if used else &"MutedLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(title)
	var use := _button("In use" if used else "Use", "use_%d" % i, func() -> void:
		if Progression.use_preset(i):
			changed.emit()
		_rebuild.call_deferred(), 84)
	use.disabled = used or kept.is_empty()
	var keep := _button("Save", "keep_%d" % i, func() -> void:
		Progression.save_preset(i)
		AudioManager.play_sfx(&"ui_confirm")
		_rebuild.call_deferred(), 84)
	keep.tooltip_text = "Keep your skills here as they lie on the keys now"
	keep.disabled = used
	for b: Button in [use, keep]:
		b.custom_minimum_size.y = 32
		side.add_child(b)
	return tile


## The hero in one look. Pressing it changes clothes.
func _look_tile(look: Dictionary) -> Button:
	var unlocked := Looks.unlocked(look)
	var chosen: bool = Looks.current().id == look.id
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(92, 154)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL  # few or many, they fill the row
	tile.disabled = not unlocked
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(Palette.GOLD, 0.1) if chosen else Color(0, 0, 0, 0.3)
		style.draw_center = state != "focus"
		style.border_color = Palette.GOLD if chosen else Color(Palette.SILVER, 0.55) if state in ["hover", "focus"] else Color(Palette.ASHEN, 0.7)  # gold is only for the one that is worn
		style.set_border_width_all(2 if chosen else 1)
		style.set_corner_radius_all(5)
		tile.add_theme_stylebox_override(state, style)
	AudioManager.wire_button(tile)
	_keyed(tile, "look_" + str(look.id), func() -> void:
		if Looks.wear(look.id):
			world.player.refresh_gear()
			changed.emit()
		_rebuild())
	var rig := CharacterRig.new()
	Looks.dress(rig, look, true)
	tile.resized.connect(func() -> void: rig.position = Vector2(tile.size.x / 2.0, 104))
	rig.scale = Vector2.ONE * (1.8 if rig.is_grown() else 2.0)
	rig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not unlocked:
		rig.modulate = Color(0.08, 0.08, 0.1)
	tile.add_child(rig)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	names.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	names.offset_top = -48
	names.offset_left = 4
	names.offset_right = -4
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line in [look.name] if unlocked else [look.name, "Level %d" % int(look.level)]:
		var l := _note(line)
		if chosen:
			l.add_theme_color_override("font_color", Palette.GOLD)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.add_theme_constant_override("line_spacing", -2)
		names.add_child(l)
	tile.add_child(names)
	return tile


## A titled box with room to breathe. Returns what to fill.
func _card(parent: Container, title: String, aside: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var frame := Art.frame("tooltip", 10.0, 18.0, 12.0)
	if frame != null:
		card.add_theme_stylebox_override("panel", frame)
	parent.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	var head := HBoxContainer.new()
	head.add_child(_wide(UIBuild.label(title, &"GoldLabel")))
	if aside != "":
		head.add_child(_note(aside))
	box.add_child(head)
	return box


func _stat(art: String, title: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(142, 31)
	row.add_theme_constant_override("separation", 8)
	row.add_child(UIBuild.icon("icons/" + art, 20))
	row.add_child(_wide(UIBuild.label(title, &"MutedLabel")))
	row.add_child(UIBuild.label(value))
	return row


func _note(text: String) -> Label:
	var l := UIBuild.label(text, &"MutedLabel")
	l.add_theme_font_size_override("font_size", 13)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _wide(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func _art(tex: Texture2D, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = Art.filter_for(tex)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
