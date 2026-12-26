class_name CollectionBook
extends BookPage
## The collection in the character window: every monster that was beaten, by land, what
## the bosses left behind, and rare treasures. Written by tools/make_collection.py.
## What has not been found yet is a dark shape without a name.

const PATH := "res://data/progression/collection.json"
const COLUMNS := 5

var _card: PanelContainer
var _about: HBoxContainer
var _tiles := {}


func title() -> String:
	return "Collection"


func emblem() -> String:
	return "achievements/collection_book"


static func entries() -> Array:
	return GameData.load_json(PATH).entries


static func found(e: Dictionary) -> bool:
	return AchievementManager.counted(e.key) > 0


func groups() -> Array:
	return GameData.load_json(PATH).groups


func count(which := "") -> Vector2i:
	var all := entries().filter(func(e: Dictionary) -> bool: return which == "" or e.page == which)
	return Vector2i(all.filter(found).size(), all.size())


## The strip below that tells about the chosen one.
func _more() -> void:
	_scroll.custom_minimum_size.y = TALL - 118
	_card = PanelContainer.new()
	_card.custom_minimum_size.y = 110
	var style := _box(Color(0, 0, 0, 0.32), Color(Palette.ASHEN, 0.7))
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_card.add_theme_stylebox_override("panel", style)
	_about = HBoxContainer.new()
	_about.add_theme_constant_override("separation", 18)
	_card.add_child(_about)
	_side.add_child(_card)


func fill(which: String) -> void:
	_tiles = {}
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_rows.add_child(grid)
	var all := entries().filter(func(e: Dictionary) -> bool: return e.page == which)
	for e: Dictionary in all:
		_tiles[e.id] = _tile(e)
		grid.add_child(_tiles[e.id])
	var has := all.filter(found)
	tell(has[0] if not has.is_empty() else all[0])


func _tile(e: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(130, 122)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("key", "tile_" + str(e.id))
	AudioManager.wire_button(b)
	b.pressed.connect(tell.bind(e))
	b.focus_entered.connect(tell.bind(e))
	var known := found(e)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 8
	box.offset_bottom = -7
	box.offset_left = 5
	box.offset_right = -5
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := _icon(e.icon, 78)
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not known:
		art.modulate = Color(0.03, 0.03, 0.05)
	box.add_child(art)
	var words := _text(str(e.name).trim_prefix("The ") if known else "???", 12, (Palette.GOLD if e.get("great", false) or not e.has("level") and not e.has("drops") else Palette.BONE) if known else Palette.MUTED_TEXT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.clip_text = true
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(words)
	b.add_child(box)
	return b


func tell(e: Dictionary) -> void:
	for id: String in _tiles:
		for state in ["normal", "hover", "pressed", "focus"]:
			var here: bool = id == e.id
			var style := _box(Color(Palette.GOLD, 0.1) if here else Color(0, 0, 0, 0.28), Palette.GOLD if here else Color(Palette.SILVER, 0.55) if state in ["hover", "focus"] else Color(Palette.ASHEN, 0.6))
			style.draw_center = state != "focus"
			_tiles[id].add_theme_stylebox_override(state, style)
	for c in _about.get_children():
		_about.remove_child(c)
		c.queue_free()
	var known := found(e)
	var art := _icon(e.icon, 92)
	if not known:
		art.modulate = Color(0.03, 0.03, 0.05)
	_about.add_child(art)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	_about.add_child(words)
	words.add_child(_text(e.name if known else "???", 18, Palette.GOLD))
	var line := _text(e.text if known else _hint(e), 14, Palette.BONE if known else Palette.MUTED_TEXT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(line)
	if known:
		words.add_child(_text(_facts(e), 13, Palette.MUTED_TEXT))


func _hint(e: Dictionary) -> String:
	if e.has("contest"):
		return "The prize for a gold medal in a festival contest: %s." % e.contest
	if e.has("whose"):
		return "Somebody great carries it. Beat them, and it is yours."
	if e.page == "treasures":
		return "You have not held it in your hands yet."
	return "You have not beaten it yet."


func _facts(e: Dictionary) -> String:
	if e.has("contest"):
		return "%s  ·  %s, for good" % [e.contest, e.words]
	if e.has("whose"):
		return "Taken from %s" % str(e.whose).replace("The ", "the ")
	if e.page == "treasures":
		return ""
	var out := ["Beaten %s" % ("once" if AchievementManager.counted(e.key) == 1 else "%s times" % _number(AchievementManager.counted(e.key)))]
	if e.has("level"):
		out.append("Level %d" % int(e.level[0]) if e.level[0] == e.level[1] else "Level %d to %d" % [int(e.level[0]), int(e.level[1])])
	if not e.drops.is_empty():
		out.append("Leaves behind: %s" % ", ".join(e.drops.map(func(id: String) -> String: return GameData.item_name(id))))
	return "  ·  ".join(out)
