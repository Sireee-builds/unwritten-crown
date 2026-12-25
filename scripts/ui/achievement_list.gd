class_name AchievementList
extends BookPage
## The achievements in the character window: the groups on the left, and on the right
## every achievement of the chosen one, with how far it has come.


func title() -> String:
	return "Achievements"


func groups() -> Array:
	return AchievementManager.groups()


func count(which := "") -> Vector2i:
	return Vector2i(AchievementManager.how_many(which), AchievementManager.in_group(which).size() if which != "" else AchievementManager.all().size())


func fill(which: String) -> void:
	for a: Dictionary in AchievementManager.in_group(which):
		_rows.add_child(_row(a))


func _row(a: Dictionary) -> Control:
	var done := AchievementManager.is_earned(a.id)
	var hidden: bool = a.group == "secret" and not done
	var card := PanelContainer.new()
	card.custom_minimum_size.y = 62
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var style := _box(Color(Palette.GOLD, 0.09) if done else Color(0, 0, 0, 0.28), Color(Palette.GOLD, 0.65) if done else Color(Palette.ASHEN, 0.6))
	style.content_margin_left = 12
	style.content_margin_right = 14
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	card.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	var icon := _icon(a.icon, 40)
	if not done:
		icon.modulate = Color(0.05, 0.05, 0.07) if hidden else Color(0.42, 0.42, 0.46)
	line.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(_text("???" if hidden else a.name, 17, Palette.GOLD if done else Palette.BONE))
	var what := _text("It shows itself when you have earned it" if hidden else a.text, 13, Palette.MUTED_TEXT)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(what)
	line.add_child(words)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 168
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 5)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(side)
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation", 5)
	facts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var how := _text("Day %d" % AchievementManager.day_of(a.id) if done else "" if hidden else "%s / %s" % [_number(AchievementManager.progress(a)), _number(int(a.need))], 13, Palette.GOLD if done else Palette.BONE)
	how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_child(how)
	facts.add_child(_icon("kit/icons/gold", 16))
	facts.add_child(_text(_number(int(a.gold)), 13, Palette.MUTED_TEXT))
	side.add_child(facts)
	if not done and not hidden:
		side.add_child(_bar(AchievementManager.progress(a), int(a.need)))
	return card


## The small card that tells of a new one, among the messages.
static func news(ids: Array, gold: int) -> Control:
	var a: Dictionary = AchievementManager.all().filter(func(x: Dictionary) -> bool: return x.id == ids[0])[0]
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := _box(Color(Palette.OBSIDIAN_DEEP, 0.92), Palette.GOLD)
	style.content_margin_left = 10
	style.content_margin_right = 16
	style.content_margin_top = 7
	style.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", style)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	line.add_child(_icon(a.icon, 38))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -1)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(words)
	var one := ids.size() == 1
	words.add_child(_text(("Achievement" if one else "Achievements") + "  ·  +%s gold" % _number(gold), 12, Palette.GOLD))
	words.add_child(_text(a.name if one else "%d earned at once" % ids.size(), 16, Palette.BONE))
	return card
