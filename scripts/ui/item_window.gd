class_name ItemWindow
extends CenterContainer
## Shared layout for the bag, the shop and the blacksmith: a framed window
## with tabs, a grid of item slots and a description with its action.

signal changed
signal closed

const RARITY := {"common": Color("aeb2b7"), "uncommon": Color("7fb069"), "rare": Color("6f9fd8"), "epic": Color("b48ad6"), "legendary": Color("f0a63c")}
const WARNING := Color("e06a5a")
const KIND_NAMES := {"food": "Food", "potion": "Potion", "elixir": "Elixir", "special": "Curio", "material": "Material", "key": "Keepsake"}

var world: Node
var tab := 0
var selected := ""
var _box: VBoxContainer
var _panel: PanelContainer
var _detail_host: VBoxContainer  # where _details() writes
var _info_width := 600.0
var _title_width := 250.0
var _tab_width := 130.0
var _focus_key := ""
var _show_count := false
var _name: Label
var _info: Label
var _action: Button
var _warning := ""  # why it cannot be worn, for the next _details()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(860, 560)
	UIBuild.window_frame(_panel, 26.0)
	add_child(_panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 8)
	_panel.add_child(_box)


func _clear() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_name = null
	_detail_host = _box


func _title(text: String, tabs: Array) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var title := UIBuild.label(text, &"HeadingLabel")
	title.custom_minimum_size.x = _title_width
	head.add_child(title)
	for i in tabs.size():
		var b := _button(tabs[i], "tab%d" % i, _show_tab.bind(i), _tab_width)
		UIBuild.style_tab(b, i == tab)
		b.add_theme_color_override("font_disabled_color", Palette.GOLD)
		head.add_child(b)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	if _show_count:
		head.add_child(_tally("bag_space", "%d / %d" % [InventoryManager.items().size(), InventoryManager.open_slots()], "Kinds of items you carry, and open slots"))
	head.add_child(_tally("gold", str(InventoryManager.gold), "Your gold"))
	head.add_child(UIBuild.close_button(func() -> void: closed.emit()))
	_box.add_child(head)


## A small icon with its number.
func _tally(art: String, n: String, tip: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.tooltip_text = tip
	row.add_child(UIBuild.icon("icons/" + art, 22))
	row.add_child(UIBuild.label(n, &"GoldLabel"))
	return row


func _show_tab(i: int) -> void:
	tab = i
	selected = ""
	_rebuild()


func _rebuild() -> void:
	pass  # each window builds itself


func _button(text: String, key: String, action: Callable, width := 120.0, main := false) -> Button:
	var b := UIBuild.button(text, width, main)
	b.custom_minimum_size.y = 38
	return _keyed(b, key, action)


## Wires a button and remembers it, so it keeps the focus when the window redraws.
func _keyed(b: Button, key: String, action: Callable) -> Button:
	b.set_meta("key", key)
	AudioManager.wire_button(b)
	b.pressed.connect(func() -> void:
		_focus_key = key
		action.call())
	return b


## One square item slot. `corner` is a count or a price.
func _slot(id: String, key: String, corner: String, on_pick: Callable, dim := false, caption := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(62, 62)
	b.set_meta("key", key)
	var style := Art.frame("slot", 10.0, 4.0)
	if style != null:
		b.add_theme_stylebox_override("normal", style)
	if id != "":
		var icon := TextureRect.new()
		icon.texture = Art.item_icon(id)
		icon.texture_filter = Art.filter_for(icon.texture)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.modulate = Color(0.45, 0.45, 0.5) if dim else Color.WHITE
		b.add_child(icon)
		if GameData.item(id).get("type", "") == "gear":
			b.add_child(_tier_edge(id, dim))
	var text := corner if id != "" else caption
	if text != "":
		var l := Label.new()
		l.text = text
		l.add_theme_font_size_override("font_size", 12)
		l.add_theme_color_override("font_color", Palette.BONE if id != "" else Palette.MUTED_TEXT)
		l.add_theme_color_override("font_outline_color", Palette.OBSIDIAN)
		l.add_theme_constant_override("outline_size", 5)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 3)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if id != "" else HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	if id != "" and id == selected and key.begins_with("worn_") == _worn_selected():
		var corners := UIBuild.icon("ui/slot_selected", 0)
		corners.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, -2)
		b.add_child(corners)
	b.pressed.connect(func() -> void:
		_focus_key = key
		AudioManager.play_sfx(&"ui_hover")
		on_pick.call())
	return b


## A thin edge in the colour of the piece's tier.
func _tier_edge(id: String, dim: bool) -> Control:
	var edge := Panel.new()
	var line := StyleBoxFlat.new()
	var color := color_of(id)
	line.bg_color = Color(color, 0.03 if dim else 0.09)
	line.border_color = Color(color, 0.45 if dim else 0.95)
	line.set_border_width_all(2)
	line.set_corner_radius_all(3)
	edge.add_theme_stylebox_override("panel", line)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.show_behind_parent = false
	return edge


func _grid(columns := 7) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(columns * 68, 264)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(grid)
	return grid


## Whether what is selected is something worn (the bag) rather than carried.
func _worn_selected() -> bool:
	return false


## The description area under the grid.
func _details(title: String, info: String, color := Palette.GOLD, action_text := "", action := Callable(), enabled := true, extra: Control = null) -> void:
	var line := HSeparator.new()
	_detail_host.add_child(line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	_name = UIBuild.label(title, &"GoldLabel")
	_name.add_theme_color_override("font_color", color)
	text.add_child(_name)
	if _warning != "":
		var no := UIBuild.label(_warning, &"MutedLabel")
		no.add_theme_color_override("font_color", WARNING)
		text.add_child(no)
		_warning = ""
	_info = UIBuild.label(info, &"MutedLabel", true)
	_info.custom_minimum_size = Vector2(_info_width, 72)
	text.add_child(_info)
	row.add_child(text)
	if extra != null:
		row.add_child(extra)
	if action_text != "":
		_action = _button(action_text, "action", action, 150, true)
		_action.custom_minimum_size.y = 44
		_action.disabled = not enabled
		_action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(_action)
	_detail_host.add_child(row)


static func stat_text(stats: Dictionary) -> String:
	var names := {"attack": "attack", "magic_attack": "magic", "defense": "defence", "magic_defense": "ward",
		"hp": "HP", "mp": "MP", "strength": "strength", "agility": "agility", "intelligence": "intelligence", "vitality": "vitality"}
	var parts: Array = []
	for k in stats:
		parts.append("+%d %s" % [int(stats[k]), names.get(k, k)])
	return ",  ".join(parts)


## What an item is and does, and how it compares with what is worn.
static func describe(id: String) -> String:
	var item := GameData.item(id)
	var out := kind_line(id) + "\n" + str(item.get("description", ""))
	if item.get("type", "") != "gear":
		var does := effect(item)
		return out + ("\n" + does if does != "" else "")
	out += "\n" + stat_text(Equipment.stats_of(id))
	if item.has("trait"):
		out += "\n%s%s." % [item.trait, "  (Waits for a skill still to come)" if item.get("later", false) else ""]
	var current := Equipment.item_in(str(item.slot))
	if current != "" and current != id:
		out += "\nWorn: %s (%s)" % [Equipment.item_name(current), stat_text(Equipment.stats_of(current))]
	return out


## "Rare ring  ·  level 25  ·  Archmage"
static func kind_line(id: String) -> String:
	var item := GameData.item(id)
	if item.get("type", "") != "gear":
		return KIND_NAMES.get(str(item.get("type", "")), "")
	return "%s %s  ·  level %d%s" % [str(item.rarity).capitalize(), str(Equipment.SLOT_NAMES[item.slot]).to_lower(), int(item.level),
		"  ·  " + Equipment.PATH_NAMES[item.path] if item.has("path") else ""]


## What eating, drinking or keeping it does.
static func effect(item: Dictionary) -> String:
	if item.has("over"):
		var o: Dictionary = item.over
		var gives := []
		for what: String in ["hp", "mp"]:
			if o.has(what):
				gives.append(("%d%% of your %s" % [roundi(o[what] * 100), what.to_upper()]) if o.has("part") else "%d %s" % [int(o[what]), what.to_upper()])
		return "Gives back %s over %d seconds." % [" and ".join(gives), int(o.seconds)]
	if item.has("buff"):
		return "%s for %d minutes." % [str(item.buff.text)[0].to_upper() + str(item.buff.text).substr(1), int(item.buff.seconds) / 60]
	if item.get("use", "") == "return":
		return "Takes you home."
	if item.get("use", "") == "keep":
		return "Works by itself, once: you get up again with half your health."
	if int(item.get("heal", 0)) > 0:
		return "Gives back %d HP." % int(item.heal)
	return "Gives back %d MP." % int(item.mana) if int(item.get("mana", 0)) > 0 else ""


static func color_of(id: String) -> Color:
	return RARITY.get(str(GameData.item(id).get("rarity", "common")), Palette.BONE)


func _focus_saved() -> void:
	var first: Button = null
	for b in find_children("*", "Button", true, false):
		if b.disabled or b.is_queued_for_deletion() or b.focus_mode == Control.FOCUS_NONE:
			continue
		if first == null or (str(first.get_meta("key", "")).begins_with("tab") and not str(b.get_meta("key", "")).begins_with("tab")):
			first = b
		if b.get_meta("key", "") == _focus_key:
			first = b
			break
	if first != null:
		first.grab_focus()
