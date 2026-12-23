class_name CharacterPanel
extends CenterContainer
## The character screen (C) and skills (K): attributes and point allocation,
## specialisation, and each skill's rank, mastery and upgrade.

signal changed
signal closed

const TABS := ["Character", "Skills"]

var world: Node
var tab := 0
var picked := 0  # the skill being looked at
var _box: VBoxContainer
var _focus_key := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 0)
	UIBuild.window_frame(panel, 24.0)
	add_child(panel)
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
	else:
		_build_skills()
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
	_rebuild()


func _button(text: String, key: String, action: Callable, width := 120.0) -> Button:
	var b := UIBuild.button(text, width)
	b.custom_minimum_size.y = 34
	return _keyed(b, key, action)


func _keyed(b: Button, key: String, action: Callable) -> Button:
	b.set_meta("key", key)
	AudioManager.wire_button(b)
	b.pressed.connect(func() -> void:
		_focus_key = key
		action.call())
	return b


func _build_character() -> void:
	var ch := GameManager.character
	var a: Dictionary = ch.attributes
	var cls: String = GameData.get_class_data(str(ch.get("class", ""))).get("name", "")
	var spec := Progression.specialization()
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 14)
	who.add_child(_art(Art.codex("emblems/%s.png" % ch.get("class", "warrior")), 52))
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.add_child(UIBuild.label(str(ch.get("name", "")), &"HeadingLabel"))
	names.add_child(UIBuild.label("Level %d %s" % [int(ch.level), spec.get("name", cls)], &"MutedLabel"))
	who.add_child(names)
	_box.add_child(who)

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	_box.add_child(columns)
	var points := Progression.attribute_points()
	var left := _card(columns, "Attributes", "%d to spend" % points if points > 0 else "")
	var gives := {"strength": "Physical damage", "agility": "Critical chance and speed",
		"intelligence": "Magic damage and MP", "vitality": "HP and defence"}
	for key in Progression.ALLOCATABLE:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 34
		row.add_theme_constant_override("separation", 10)
		row.tooltip_text = gives[key]
		row.add_child(UIBuild.icon("icons/" + {"strength": "attack", "agility": "speed", "intelligence": "magic", "vitality": "hp"}[key], 24))
		row.add_child(_wide(UIBuild.label(key.capitalize())))
		row.add_child(UIBuild.label(str(int(a.get(key, 0))), &"GoldLabel"))
		var plus := _keyed(UIBuild.icon_button("plus", 28, gives[key]), key, _allocate.bind(key))
		plus.disabled = points <= 0
		row.add_child(plus)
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

	var level := int(Progression.skills().specialization_level)
	var path := _card(_box, "Specialisation", "" if not spec.is_empty() or Progression.can_specialize() else "At level %d" % level)
	if not spec.is_empty():
		path.add_child(UIBuild.label("%s  ·  %s" % [spec.name, spec.description]))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	path.add_child(row)
	for s in Progression.specialization_choices():
		var choice := VBoxContainer.new()
		choice.add_theme_constant_override("separation", 2)
		_wide(choice)
		var b := _button(s.name, s.id, _specialize.bind(s.id), 180)
		b.custom_minimum_size.y = 38
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.tooltip_text = "The choice is permanent."
		b.disabled = not Progression.can_specialize()
		choice.add_child(b)
		var what := _note(s.description)
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		choice.add_child(what)
		row.add_child(choice)


## The four skills side by side; the chosen one is explained below.
func _build_skills() -> void:
	var known: Array = GameData.get_class_data(str(GameManager.character.get("class", ""))).get("abilities", []).duplicate()
	var all := known + [Progression.advanced_ability()]
	picked = clampi(picked, 0, all.size() - 1)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_box.add_child(row)
	for i in all.size():
		var a: Dictionary = all[i]
		var learned: bool = i < known.size() or Progression.advanced_unlocked()
		var tile := Button.new()
		tile.custom_minimum_size = Vector2(134, 142)
		tile.tooltip_text = a.name
		for state in ["normal", "hover", "pressed", "focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color(Palette.GOLD, 0.1) if i == picked else Color(0, 0, 0, 0.3)
			style.draw_center = state != "focus"
			style.border_color = Palette.GOLD if i == picked or state != "normal" else Color(Palette.ASHEN, 0.7)
			style.set_border_width_all(1)
			style.set_corner_radius_all(5)
			tile.add_theme_stylebox_override(state, style)
		AudioManager.wire_button(tile)
		_keyed(tile, "skill%d" % i, func() -> void:
			picked = i
			_rebuild())
		var stack := VBoxContainer.new()
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		stack.alignment = BoxContainer.ALIGNMENT_CENTER
		stack.add_theme_constant_override("separation", 5)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(stack)
		var pic := _art(Art.skill_icon(a.id), 56)
		pic.modulate = Color.WHITE if learned else Color(0.35, 0.35, 0.4)
		stack.add_child(pic)
		var name := UIBuild.label(a.name)
		name.add_theme_font_size_override("font_size", 14)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(name)
		var under := _note("Rank %d" % (Progression.rank(a.id) + 1) if learned else "Level %d" % int(Progression.skills().advanced_level))
		under.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(under)
		row.add_child(tile)

	var a: Dictionary = all[picked]
	var learned: bool = picked < known.size() or Progression.advanced_unlocked()
	var points := Progression.skill_points()
	var card := _card(_box, a.name, "%d skill point%s" % [points, "" if points == 1 else "s"])
	var text := UIBuild.label(a.description, &"", true)
	text.custom_minimum_size = Vector2(580, 48)
	card.add_child(text)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 26)
	card.add_child(foot)
	for fact in [["Key", ["Q", "R", "F", "V"][picked]], ["Cost", "%d MP" % int(a.cost)], ["Wait", "%.1f s" % Progression.ability_cooldown(a)],
			["Rank", "%d / %d" % [Progression.rank(a.id) + 1, Progression.MAX_RANK + 1]], ["Mastery", "%d / %d" % [Progression.mastery(a.id), Progression.MAX_MASTERY]]]:
		var pair := VBoxContainer.new()
		pair.add_theme_constant_override("separation", -2)
		pair.add_child(_note(fact[0]))
		pair.add_child(UIBuild.label(fact[1], &"GoldLabel"))
		foot.add_child(pair)
	foot.add_child(_wide(Control.new()))
	var up := UIBuild.button("Upgrade", 130, true)
	_keyed(up, "upgrade", _upgrade.bind(a.id))
	AudioManager.wire_button(up)
	up.tooltip_text = "Each rank: 15% more power, 5% shorter wait"
	up.disabled = not learned or points <= 0 or Progression.rank(a.id) >= Progression.MAX_RANK
	up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(up)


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


func _allocate(key: String) -> void:
	if Progression.allocate(key):
		changed.emit()
	_rebuild()


func _specialize(id: String) -> void:
	if Progression.choose_specialization(id):
		AudioManager.play_sfx(&"level_up")
		changed.emit()
	_rebuild()


func _upgrade(id: String) -> void:
	if Progression.upgrade(id):
		changed.emit()
	_rebuild()
