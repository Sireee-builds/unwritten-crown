class_name CharacterPanel
extends CenterContainer
## The character screen (C) and skills (K): attributes and point allocation,
## specialisation, and each skill's rank, mastery and upgrade.

signal changed
signal closed

const TABS := ["Character", "Skills"]

var world: Node
var tab := 0
var _box: VBoxContainer
var _focus_key := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780, 560)
	var frame := Art.frame("panel", 24.0, 24.0)
	if frame != null:
		panel.add_theme_stylebox_override("panel", frame)
	add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 7)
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
		b.disabled = i == tab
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
	_box.add_child(UIBuild.label("C or Esc to close", &"MutedLabel"))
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
	_box.add_child(UIBuild.label(str(ch.get("name", "")), &"HeadingLabel"))
	_box.add_child(UIBuild.label("Level %d %s%s   ·   EXP %d / %d" % [int(ch.level), cls,
		"  (%s)" % spec.name if not spec.is_empty() else "", int(ch.exp), Progression.exp_to_next(int(ch.level))], &"MutedLabel"))
	var points := Progression.attribute_points()
	_box.add_child(UIBuild.label("Attribute points: %d" % points, &"GoldLabel"))
	var gives := {"strength": "physical damage", "agility": "critical chance, speed",
		"intelligence": "magic damage, MP", "vitality": "HP, defence"}
	for key in Progression.ALLOCATABLE:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var name := UIBuild.label(key.capitalize())
		name.custom_minimum_size.x = 140
		row.add_child(name)
		var value := UIBuild.label(str(int(a.get(key, 0))), &"GoldLabel")
		value.custom_minimum_size.x = 44
		row.add_child(value)
		var plus := _button("+1", key, _allocate.bind(key), 56)
		plus.disabled = points <= 0
		row.add_child(plus)
		row.add_child(UIBuild.label(gives[key], &"MutedLabel"))
		_box.add_child(row)
	_box.add_child(UIBuild.label("HP %d   MP %d   Attack %d   Magic attack %d   Defence %d   Magic defence %d" % [
		int(Equipment.stat("hp")), int(Equipment.stat("mp")), int(Equipment.stat("attack")), int(Equipment.stat("magic_attack")),
		int(Equipment.stat("defense")), int(Equipment.stat("magic_defense"))]))
	_box.add_child(UIBuild.label("Critical chance %d%%   Critical damage %d%%" % [
		roundi((float(a.crit_rate) + Progression.modifier("crit_bonus")) * 100),
		roundi((float(a.crit_damage) + Progression.modifier("crit_damage_bonus")) * 100)]))
	var traits: Array = []
	for id in ch.get("traits", []):
		traits.append(str(id).capitalize())
	_box.add_child(UIBuild.label("Traits: " + ", ".join(traits), &"MutedLabel"))
	_box.add_child(UIBuild.label("Specialisation", &"GoldLabel"))
	if not spec.is_empty():
		_box.add_child(UIBuild.label("%s: %s" % [spec.name, spec.description]))
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for s in Progression.specialization_choices():
		var b := _button("%s  ·  %s" % [s.name, s.description], s.id, _specialize.bind(s.id), 360)
		b.disabled = not Progression.can_specialize()
		row.add_child(b)
	_box.add_child(row)
	if not Progression.can_specialize():
		_box.add_child(UIBuild.label("Choose one at level %d. The choice is permanent." % int(Progression.skills().specialization_level), &"MutedLabel"))


func _build_skills() -> void:
	_box.add_child(UIBuild.label("Skill points: %d" % Progression.skill_points(), &"GoldLabel"))
	_box.add_child(UIBuild.label("One point every second level. A rank gives +15% power and a 5% shorter cooldown. Using a skill also builds mastery.", &"MutedLabel", true))
	var ids: Array = []
	for a in GameData.get_class_data(str(GameManager.character.get("class", ""))).get("abilities", []):
		ids.append([a, true])
	ids.append([Progression.advanced_ability(), Progression.advanced_unlocked()])
	for i in ids.size():
		var a: Dictionary = ids[i][0]
		var known: bool = ids[i][1]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var icon := TextureRect.new()
		icon.texture = load("res://assets/ui/icons/ability/%s.png" % a.id)
		icon.custom_minimum_size = Vector2(48, 48)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.modulate = Color.WHITE if known else Color(0.35, 0.35, 0.4)
		row.add_child(icon)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 0)
		var status := "Rank %d/%d   Mastery %d/%d" % [Progression.rank(a.id) + 1, Progression.MAX_RANK + 1,
			Progression.mastery(a.id), Progression.MAX_MASTERY] if known else "Learned at level %d" % int(Progression.skills().advanced_level)
		text.add_child(UIBuild.label("%s  ·  %s   %d MP, %.1f s   %s" % [["Q", "R", "F", "V"][i], a.name,
			int(a.cost), Progression.ability_cooldown(a), status]))
		var desc := UIBuild.label(a.description, &"MutedLabel", true)
		desc.custom_minimum_size.x = 540
		text.add_child(desc)
		row.add_child(text)
		var up := _button("Upgrade", a.id, _upgrade.bind(a.id), 100)
		up.disabled = not known or Progression.skill_points() <= 0 or Progression.rank(a.id) >= Progression.MAX_RANK
		up.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(up)
		_box.add_child(row)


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
