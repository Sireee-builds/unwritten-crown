class_name GuildHiring
extends CenterContainer
## Ravenna Pryce's page: the eight adventurers of the guild, what they can do beside the
## hero, and what they ask for it. Two at most walk with one hero (GuildLife.hire).

signal closed
signal changed

const CARD := Vector2(214, 118)
const FULL := {"hp": 150.0, "attack": 120.0, "defence": 150.0}  # the best of them fills the bar

var world: Node
var selected := "garrick"
var _box: VBoxContainer
var _hired_one := false
var _asked := ""  # of whom the hero has just asked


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


func open() -> void:
	_hired_one = false
	_asked = ""
	var with := GuildLife.hired()
	var free := GuildLife.people().keys().filter(func(id: String) -> bool: return world.guild.refusal(id) == "")
	selected = with[0] if not with.is_empty() else free[0] if not free.is_empty() else selected
	visible = true
	rebuild()


## Ravenna's word when the hero goes.
func farewell() -> void:
	if _hired_one:
		AudioManager.play_npc_line("val_ravenna_12")


func rebuild() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	head.add_child(UIBuild.label("Adventurers for Hire", &"HeadingLabel"))
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(space)
	head.add_child(UIBuild.icon("icons/gold", 22))
	head.add_child(GuildBoard._small("%s gold" % BookPage._number(InventoryManager.gold), Palette.GOLD))
	head.add_child(UIBuild.close_button(func() -> void: closed.emit()))
	_box.add_child(head)
	_box.add_child(HSeparator.new())
	_box.add_child(GuildBoard._small("With you: %d of %d. You pay once, and they stay until they fall in battle or you send them home." % [GuildLife.hired().size(), GuildLife.MOST], Palette.MUTED_TEXT, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_box.add_child(row)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	row.add_child(grid)
	var ids := GuildLife.people().keys()
	var order := {"Gold": 0, "Silver": 1, "Bronze": 2}
	ids.sort_custom(func(a: String, b: String) -> bool: return [order[GuildLife.trade(a).rank], -GuildLife.price(a), a] < [order[GuildLife.trade(b).rank], -GuildLife.price(b), b])
	for id: String in ids:
		grid.add_child(_card(id))
	row.add_child(VSeparator.new())
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	row.add_child(side)
	_details(side)


func _card(id: String) -> Button:
	var def := GuildLife.trade(id)
	var color: Color = CompanionCards.RANKS[def.rank]
	var why: String = world.guild.refusal(id)
	var with := id in GuildLife.hired()
	var away := why != "" and not with and not why.begins_with("You need") and not why.begins_with("Two")
	var b := Button.new()
	b.name = id
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_NONE
	for state in ["normal", "hover", "pressed", "focus"]:
		var back := StyleBoxFlat.new()
		back.bg_color = Color(color, 0.17) if id == selected else Color(Palette.BONE, 0.09 if state == "hover" else 0.04)
		back.border_color = Color(color, 1.0 if id == selected else 0.6 if state == "hover" else 0.35)
		back.set_border_width_all(2 if id == selected else 1)
		back.set_corner_radius_all(5)
		b.add_theme_stylebox_override(state, back)
	AudioManager.wire_button(b)
	b.pressed.connect(func() -> void:
		selected = id
		var word := word_about(id)
		if word != "":
			AudioManager.play_npc_line(word)
		rebuild())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 9)
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var face := GuildBoard._picture(GuildArt.face(id), 88)
	face.modulate = Color(0.6, 0.6, 0.65, 0.8) if away else Color.WHITE
	row.add_child(face)
	var words := VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 1)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(_with_class(id, GuildBoard._small(GuildLife.name_of(id), Palette.BONE), 24.0))
	for line: Array in [[def.role, Palette.MUTED_TEXT], [def.rank, color],
			["With you", Color("8fc27a")] if with else ["Resting", Color("d98a6a")] if GuildLife.recovers_in(id) > 0 else ["On a quest", Color("d98a6a")] if away else ["%s gold" % BookPage._number(GuildLife.price(id)), Palette.GOLD if InventoryManager.gold >= GuildLife.price(id) else Palette.MUTED_TEXT]]:
		var l := GuildBoard._small(str(line[0]), line[1])
		l.add_theme_font_size_override("font_size", 13)
		words.add_child(l)
	if away:
		var mark := GuildBoard._picture(load("res://assets/ui/guild/mark_%s.png" % ("resting" if GuildLife.recovers_in(id) > 0 else "hunting")), 34)
		mark.position = Vector2(66, 76)
		mark.size = Vector2(34, 34)
		b.add_child(mark)
	return b


## The sign of somebody's class, and beside it their name.
func _with_class(id: String, name: Label, side: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(GuildBoard._picture(load("res://assets/ui/guild/class_%s.png" % id), side))
	row.add_child(name)
	return row


func _details(side: VBoxContainer) -> void:
	var id := selected
	var def := GuildLife.trade(id)
	var color: Color = CompanionCards.RANKS[def.rank]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	side.add_child(top)
	var frame := PanelContainer.new()
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(color, 0.08)
	edge.border_color = color
	edge.set_border_width_all(2)
	edge.set_corner_radius_all(6)
	edge.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", edge)
	frame.add_child(GuildBoard._picture(GuildArt.face(id), 128))
	top.add_child(frame)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 4)
	top.add_child(names)
	names.add_child(_with_class(id, UIBuild.label(GuildLife.name_of(id), &"HeadingLabel"), 38.0))
	names.add_child(GuildBoard._small("%s  ·  %s rank" % [def.role, def.rank], color))
	names.add_child(GuildBoard._small(def.text, Palette.BONE, true))
	var hero: Player = world.player
	for s: Array in [["Health", "hp", int(hero.max_hp() * def.hp / 100.0), GameHud.HP_COLOR], ["Attack", "attack", int((Equipment.stat("magic_attack") + Equipment.stat("intelligence") * 0.5) * def.attack / 100.0), Color("d9a441")], ["Defence", "defence", int(Equipment.stat("defense") * def.defence / 100.0), Color("7fa8c9")]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var name := GuildBoard._small(s[0], Palette.MUTED_TEXT)
		name.custom_minimum_size.x = 66
		row.add_child(UIBuild.icon("icons/" + s[1], 22))
		row.add_child(name)
		var bar: ProgressBar = world.hud._bar(s[3], 210.0, 11.0)
		bar.value = 100.0 * def[s[1]] / FULL[s[1]]
		row.add_child(bar)
		row.add_child(GuildBoard._small(BookPage._number(s[2]), Palette.BONE))
		side.add_child(row)
	var line := HSeparator.new()
	side.add_child(line)
	var skills := VBoxContainer.new()
	skills.size_flags_vertical = Control.SIZE_EXPAND_FILL
	skills.add_theme_constant_override("separation", 5)
	side.add_child(skills)
	for k: String in def.skills:
		skills.add_child(_skill(def.skills[k][0], def.skills[k][1], Palette.GOLD))
	var great: Dictionary = GuildLife.people()[id].ultimate
	skills.add_child(_skill(great.name + "  (ultimate)", great.text, Color("d98a6a")))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	side.add_child(foot)
	var why: String = world.guild.refusal(id)
	if id in GuildLife.hired():
		var home := UIBuild.plate_button("Send home")
		home.name = "Home"
		home.pressed.connect(_send_home.bind(id))
		foot.add_child(home)
		foot.add_child(_foot_words("Walks with you. Whoever goes home has to be paid again.", Palette.MUTED_TEXT))
		return
	var b := UIBuild.plate_button("Recruit for %s" % BookPage._number(GuildLife.price(id)), "", true)
	b.name = "Recruit"
	b.disabled = why != ""
	b.modulate.a = 1.0 if why == "" else 0.5
	b.pressed.connect(_hire.bind(id))
	foot.add_child(b)
	var next := GuildLife.STEPS.filter(func(l: int) -> bool: return Progression.level() < l)
	var words: String = why if why != "" else "The price goes up at level %d." % next[0] if not next.is_empty() else "This price stays as it is."
	foot.add_child(_foot_words(words, Color("d98a6a") if why != "" else Palette.MUTED_TEXT))


func _foot_words(text: String, color: Color) -> Label:
	var l := GuildBoard._small(text, color, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _skill(name: String, text: String, color: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -1)
	box.add_child(GuildBoard._small(name, color))
	var l := GuildBoard._small(text, Palette.BONE, true)
	l.add_theme_font_size_override("font_size", 14)
	box.add_child(l)
	return box


func _hire(id: String) -> void:
	if not world.guild.hire(id):
		return
	_hired_one = true
	AudioManager.play_sfx(&"quest_accept")
	AudioManager.play_npc_line("val_ravenna_4")
	changed.emit()
	rebuild()


func _send_home(id: String) -> void:
	world.guild.dismiss(id)
	AudioManager.play_npc_line("val_ravenna_10")
	changed.emit()
	rebuild()


## What Ravenna says when somebody is looked at who cannot be had.
func word_about(id: String) -> String:
	if id == _asked or id in GuildLife.hired():
		return ""
	_asked = id
	if GuildLife.recovers_in(id) > 0:
		return "val_ravenna_8" if randf() < 0.5 else "val_ravenna_9"
	var why: String = world.guild.refusal(id)
	return "val_ravenna_7" if why.begins_with("Out") else "val_ravenna_5" if why.begins_with("Two") else "val_ravenna_6" if why.begins_with("You need") else ""
