class_name SkillTree
extends HBoxContainer
## The skill tree: one column per level step, attribute lines above and below
## the skills. Pointing at a node explains it on the right; points are spent there.

signal changed

## Every level that opens something, and how wide its column is: narrow where
## only attributes open.
const COLUMNS := {1: 56.0, 5: 56.0, 10: 78.0, 15: 56.0, 20: 56.0, 25: 56.0, 30: 56.0, 35: 56.0, 40: 42.0, 45: 56.0, 50: 42.0, 55: 56.0, 60: 42.0, 65: 56.0, 70: 42.0}
const LEFT := 72.0
const PATH_WIDE := 75.0
const ROW := 50.0
const TOP := 26.0
const STAT_ROWS := {"attack": 0, "critical": 1, "haste": 2, "speed": 3, "health": 7, "defence": 8, "mana": 9}
const KEYS := [&"skill_1", &"skill_2", &"skill_3", &"skill_4"]
const SKILL_SIDE := 44.0
const PATH_ROWS := [3.72, 4.5, 5.52, 6.3]  # path, its skill, the other skill, the other path
const STAT_SIDE := 32.0
const AWAKE := Color(0.62, 0.9, 1.0)  # the last upgrade of a skill

var picked := ""
var _map: Control
var _side: VBoxContainer  # the explanation, which can be drawn up and down
var _foot: VBoxContainer  # the buttons under it, always in sight
var _at := {}       # node id -> centre
var _buttons := {}  # node id -> Button
var _sure := false  # the reset button has been pressed once


func _ready() -> void:
	add_theme_constant_override("separation", 18)
	_map = Control.new()
	_map.custom_minimum_size = Vector2(LEFT + _left_of(1000), TOP + ROW * 10)
	_map.draw.connect(_draw_links)
	add_child(_map)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 262
	var style := Art.frame("tooltip", 10.0, 16.0, 12.0)
	if style != null:
		frame.add_theme_stylebox_override("panel", style)
	add_child(frame)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	frame.add_child(column)
	var list := ScrollContainer.new()
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.custom_minimum_size.x = 240
	column.add_child(list)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	list.add_child(_side)
	_foot = VBoxContainer.new()
	_foot.add_theme_constant_override("separation", 6)
	column.add_child(_foot)
	_place()
	refresh()


func _spot(level: int, row: float) -> Vector2:
	return Vector2(LEFT + _left_of(level) + COLUMNS[level] / 2.0, TOP + ROW * (row + 0.5))


## How far from the first column the column of this level begins.
static func _left_of(level: int) -> float:
	var x := 0.0
	for l: int in COLUMNS:
		if l < level:
			x += COLUMNS[l]
	return x


func _place() -> void:
	for level: int in COLUMNS:
		var l := _small(str(level) if level > 1 else "Level 1", Palette.GOLD)
		l.position = Vector2(LEFT + _left_of(level), 2)
		l.size.x = COLUMNS[level]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_map.add_child(l)
	var starting := 4
	for n in Progression.nodes().values():
		if n.kind == "stat":
			var row: int = STAT_ROWS[n.line]
			if int(n.step) == 0:
				var name := _small(n.name, Palette.BONE)
				name.position = Vector2(4, TOP + ROW * row + 15)
				_map.add_child(name)
			_add(n.id, _spot(int(n.level), row), STAT_SIDE, Art.codex(n.icon))
		elif n.get("starting", false):
			_add(n.id, _spot(1, starting), SKILL_SIDE, Art.skill_icon(n.id))
			starting += 1
		else:
			var row := 5.0
			if n.has("path"):
				var first: bool = n.path == Progression.specialization_choices()[0].id
				row = 4.0 if first else 6.0
				if int(n.level) == 10:  # it shares the column with the paths
					row = PATH_ROWS[1] if first else PATH_ROWS[2]
			_add(n.id, _spot(int(n.level), row), SKILL_SIDE, Art.skill_icon(n.id))
	var paths := Progression.specialization_choices()
	for i in paths.size():
		_add("path:" + paths[i].id, _spot(10, PATH_ROWS[i * 3]), SKILL_SIDE, null, paths[i].name)
	_add("signature", _spot(int(Progression.skills().signature_level), 5), SKILL_SIDE, Art.codex("kit/icons/exp.png"))


func _add(id: String, at: Vector2, side: float, tex: Texture2D, text := "") -> void:
	var b := Button.new()
	b.set_meta("key", id)
	if text != "":
		b.text = text
		b.add_theme_font_size_override("font_size", 11)
		b.size = Vector2(PATH_WIDE, 30)
	else:
		b.size = Vector2(side, side)
	b.position = at - b.size / 2.0
	_map.add_child(b)
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(pic)
	var pips := Control.new()  # one dot for each rank
	pips.set_anchors_preset(Control.PRESET_FULL_RECT)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.draw.connect(_draw_pips.bind(pips, id))
	b.add_child(pips)
	AudioManager.wire_button(b)
	b.pressed.connect(_press.bind(id))
	b.mouse_entered.connect(_pick.bind(id))
	b.focus_entered.connect(_pick.bind(id))
	_at[id] = at
	_buttons[id] = b


## Known, buyable now, or still closed.
func _state(id: String) -> String:
	if id.begins_with("path:"):
		var mine := str(Progression.specialization().get("id", ""))
		return "known" if mine == id.trim_prefix("path:") else "open" if Progression.can_specialize() else "closed"
	if id == "signature":
		return "known" if Progression.signature() != "" else "open" if Progression.level() >= int(Progression.skills().signature_level) else "closed"
	if Progression.knows(id):
		return "known"
	return "open" if Progression.refusal(id) == "" else "closed"


func refresh() -> void:
	for id in _buttons:
		var state := _state(id)
		var b: Button = _buttons[id]
		var round := 18 if id.contains("_") and Progression.node(id).get("kind", "") == "stat" else 6
		for s in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = {"known": Color(0.24, 0.19, 0.10), "open": Color(0.10, 0.11, 0.14), "closed": Color(0.05, 0.05, 0.07)}[state]
			box.border_color = {"known": Palette.GOLD, "open": Palette.BONE, "closed": Color(Palette.ASHEN, 0.45)}[state]
			if id == picked or s != "normal":
				box.border_color = box.border_color.lightened(0.35)
			box.set_border_width_all(2 if state == "known" or id == picked else 1)
			box.set_corner_radius_all(round)
			box.draw_center = s != "focus"
			b.add_theme_stylebox_override(s, box)
		var color: Color = {"known": Palette.GOLD, "open": Palette.BONE, "closed": Palette.DISABLED_TEXT}[state]
		for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(c, color)
		if id.begins_with("path:"):  # no wider than its column
			b.size = Vector2(PATH_WIDE, 28)
			b.position = _at[id] - b.size / 2.0
		for child in b.get_children():
			if child is TextureRect:
				child.modulate = {"known": Color.WHITE, "open": Color(0.8, 0.8, 0.85), "closed": Color(0.32, 0.32, 0.38)}[state]
			else:
				child.queue_redraw()
	_map.queue_redraw()
	if picked == "" or not _buttons.has(picked):
		picked = _first_open()
	_explain()


## Where to start looking: something that can be bought or chosen now.
func _first_open() -> String:
	for id in _buttons:
		if _state(id) == "open" and Progression.node(id).get("kind", "") != "stat":
			return id
	return Progression.nodes().keys()[0]


func focus() -> void:
	_buttons[picked].grab_focus()


func _draw_links() -> void:
	var link := func(a: String, b: String) -> void:
		var lit: bool = _state(a) == "known" and _state(b) == "known"
		var from: Vector2 = _at[a]
		var to: Vector2 = _at[b]
		var bend := to.x - (PATH_WIDE if b.begins_with("path:") else SKILL_SIDE) / 2.0 - 5.0
		if from.x == to.x:
			_map.draw_line(from, to, Palette.GOLD if lit else Color(Palette.ASHEN, 0.55), 2.0 if lit else 1.0)
			return
		_map.draw_polyline(PackedVector2Array([from, Vector2(bend, from.y), Vector2(bend, to.y), to]),
			Palette.GOLD if lit else Color(Palette.ASHEN, 0.55), 2.0 if lit else 1.0)
	for n in Progression.nodes().values():
		var after := false  # on its own path already
		for need in n.needs:
			var other := str(Progression.node(need).get("path", ""))
			if not n.has("path") or other == "" or other == n.path:
				link.call(need, n.id)
				after = after or other != ""
		if n.has("path") and not after:
			link.call("path:" + n.path, n.id)
	var first := ""
	for n in Progression.nodes().values():
		if n.kind != "stat" and int(n.level) == 5:
			first = n.id
	for n in Progression.nodes().values():
		if n.get("starting", false):
			link.call(n.id, first)


func _draw_pips(on: Control, id: String) -> void:
	var n := Progression.node(id)
	if n.is_empty() or int(n.max) < 2:
		return
	var have := Progression.tree_rank(id)
	var gap := 8.0
	for i in int(n.max):
		var at := Vector2(on.size.x / 2.0 + (i - (int(n.max) - 1) / 2.0) * gap, on.size.y)
		on.draw_circle(at, 3.4, Palette.OBSIDIAN)
		var last: bool = i > Progression.MAX_RANK  # the awakening
		on.draw_circle(at, 2.9 if last else 2.4, (AWAKE if last else Palette.GOLD) if i < have else Palette.ASHEN)


func _pick(id: String) -> void:
	if id == picked:
		return
	picked = id
	_sure = false
	refresh()


## A click on a node buys it when that is possible.
func _press(id: String) -> void:
	_pick(id)
	if InputManager.touch:
		return  # a finger only looks: points are spent with the button on the right
	if not id.begins_with("path:") and id != "signature" and Progression.refusal(id) == "":
		_buy()


func _buy() -> void:
	var fresh := Progression.tree_rank(picked) == 0
	if Progression.learn(picked):
		AudioManager.play_sfx(&"level_up" if fresh and Progression.node(picked).kind != "stat" else &"pickup")
		changed.emit()
	refresh()


# --- the explanation on the right ---------------------------------------------------
func _explain() -> void:
	for c in _side.get_children() + _foot.get_children():
		c.get_parent().remove_child(c)
		c.queue_free()
	var points := Progression.points()
	var purse := UIBuild.label("%d point%s to spend" % [points, "" if points == 1 else "s"], &"GoldLabel" if points > 0 else &"MutedLabel")
	_side.add_child(purse)
	_side.add_child(HSeparator.new())
	if picked.begins_with("path:"):
		_explain_path(picked.trim_prefix("path:"))
	elif picked == "signature":
		_explain_signature()
	else:
		_explain_node(Progression.node(picked))
	var again := _action("Press again to confirm" if _sure else "Start over  ·  %d gold" % Progression.reset_cost(), false, func() -> void:
		if not _sure:
			_sure = true
			refresh()
			return
		_sure = false
		if Progression.reset_tree():
			AudioManager.play_sfx(&"level_up")
			changed.emit()
		refresh())
	again.tooltip_text = "Get every point and your path back"
	again.disabled = InventoryManager.gold < Progression.reset_cost() or (GameManager.character.get("tree", {}).is_empty() and Progression.specialization().is_empty())


func _title(text: String, under: String) -> void:
	var name := UIBuild.label(text, &"HeadingLabel", true)
	name.add_theme_font_size_override("font_size", 20)
	_side.add_child(name)
	_side.add_child(_small(under, Palette.DISABLED_TEXT.lightened(0.25)))


func _text(text: String, color := Palette.BONE) -> void:
	var l := _small(text, color, 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 228
	_side.add_child(l)


func _explain_node(n: Dictionary) -> void:
	var have := Progression.tree_rank(n.id)
	if n.kind == "stat":
		_title("%s %s" % [n.name, ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][n.step]], "Attribute  ·  level %d" % int(n.level))
		_text("Each rank: %s." % _gives(n, 1))
		if have > 0:
			_text("Now: %s." % _gives(n, have), Palette.GOLD)
	else:
		var kind: String = {"skill": "Skill", "passive": "Always on", "ultimate": "Ultimate"}[n.kind]
		_title(n.name, "%s  ·  level %d" % [kind, int(n.level)])
		_text(n.description)
		if n.kind == "skill" and have > 0:
			_show_places(n.id)
		if n.kind != "passive":
			_text("%d MP  ·  ready again after %.1f s" % [int(n.cost), Progression.ability_cooldown(n)], Palette.DISABLED_TEXT.lightened(0.25))
			_text("Each upgrade: 15% stronger, ready 5% sooner.", Palette.DISABLED_TEXT.lightened(0.25))
			_text(("Awake: %s" if Progression.is_awake(n.id) else "Awakening, level %d: " % Progression.awakens_at(n) + "%s") % ("25% stronger. " + Progression.awakening(n.id)).strip_edges(), AWAKE if Progression.is_awake(n.id) else Palette.DISABLED_TEXT.lightened(0.25))
			_text("Practice %d / %d" % [Progression.mastery(n.id), Progression.MAX_MASTERY], Palette.DISABLED_TEXT.lightened(0.25))
	_text("Rank %d / %d" % [have, int(n.max)], Palette.GOLD)
	var why := Progression.refusal(n.id)
	if why == "":
		_action("Learn  ·  1 point" if have == 0 else "Awaken  ·  1 point" if n.kind != "stat" and have > Progression.MAX_RANK else "Upgrade  ·  1 point", true, _buy)
	else:
		_text(why, Palette.EMBER.lightened(0.4) if have < int(n.max) else Palette.DISABLED_TEXT.lightened(0.25))
	if n.kind == "ultimate":
		_text("It has its own button." if InputManager.touch else "Sits on its own key: %s" % InputManager.binding_label(&"skill_5"))


## Every place a skill can have, with the skill that is there now. A press puts
## the picked one there; the two change places.
func _show_places(id: String) -> void:
	_text("Tap where it should go:" if InputManager.touch else "Put it on a key (%s turns to the next row):" % InputManager.binding_label(&"skill_set"))
	var grid := GridContainer.new()
	grid.columns = Progression.SLOTS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_side.add_child(grid)
	if not InputManager.touch:
		for key: StringName in KEYS:
			var l := _small(InputManager.binding_label(key), Palette.DISABLED_TEXT.lightened(0.25), 12)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			grid.add_child(l)
	var slots := Progression.loadout()
	for i in slots.size():
		var b := _picture_button(slots[i], slots[i] == id, 50.0)
		b.tooltip_text = Progression.node(slots[i]).name if slots[i] != "" else "Empty"
		b.pressed.connect(func() -> void:
			if Progression.set_slot(i, id):
				AudioManager.play_sfx(&"ui_confirm")
				changed.emit()
			refresh())
		grid.add_child(b)


## A square button with a skill's picture ("" for an empty one).
func _picture_button(id: String, mine: bool, side: float) -> Button:
	var b := Button.new()
	if id != "":
		b.icon = Art.skill_icon(id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.custom_minimum_size = Vector2(side, side)
	for s in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.10, 0.11, 0.14)
		box.draw_center = s != "focus"
		box.border_color = Palette.GOLD if mine or s != "normal" else Palette.ASHEN
		box.set_border_width_all(2 if mine else 1)
		box.set_corner_radius_all(5)
		box.set_content_margin_all(4)
		b.add_theme_stylebox_override(s, box)
	return b


func _gives(n: Dictionary, ranks: int) -> String:
	var amount := float(n.gives) * ranks
	if n.has("stat"):
		return n.text % int(amount)
	return n.text % String.num(amount * 100.0, 1).trim_suffix(".0")


func _explain_path(id: String) -> void:
	for s in Progression.specialization_choices():
		if s.id != id:
			continue
		_title(s.name, "Path  ·  level %d  ·  free" % int(Progression.skills().specialization_level))
		_text(s.description)
		var leads := Progression.nodes().values().filter(func(n: Dictionary) -> bool: return n.get("path", "") == id)
		if leads.size() < 3:
			for n: Dictionary in leads:
				_text("Leads to %s at level %d: %s" % [n.name, int(n.level), n.description], Palette.DISABLED_TEXT.lightened(0.25))
		else:
			_text("Its own skills:", Palette.DISABLED_TEXT.lightened(0.25))
			_text("\n".join(leads.map(func(n: Dictionary) -> String: return "%d  %s" % [int(n.level), n.name])), Palette.DISABLED_TEXT.lightened(0.25))
		var mine := str(Progression.specialization().get("id", ""))
		if mine == id:
			_text("This is your path.", Palette.GOLD)
		elif mine != "":
			_text("You chose the other path.", Palette.DISABLED_TEXT.lightened(0.25))
		elif Progression.can_specialize():
			_action("Take this path", true, func() -> void:
				if Progression.choose_specialization(id):
					Looks.wear(Looks.best().id)  # the path has its own clothes
					AudioManager.play_sfx(&"level_up")
					changed.emit()
				refresh())
		else:
			_text("Opens at level %d." % int(Progression.skills().specialization_level), Palette.EMBER.lightened(0.4))


func _explain_signature() -> void:
	_title("Signature", "Level %d  ·  free" % int(Progression.skills().signature_level))
	_text("Make one skill your own: 30% stronger and ready 20% sooner. You can change it at any time.")
	if Progression.level() < int(Progression.skills().signature_level):
		_text("Opens at level %d." % int(Progression.skills().signature_level), Palette.EMBER.lightened(0.4))
		return
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	_side.add_child(grid)
	for id in Progression.known_skills():
		var b := _picture_button(id, id == Progression.signature(), 50.0)
		b.tooltip_text = Progression.node(id).name
		b.pressed.connect(func() -> void:
			Progression.choose_signature(id)
			AudioManager.play_sfx(&"ui_confirm")
			changed.emit()
			refresh())
		grid.add_child(b)
	if Progression.signature() != "":
		_text("Yours: %s" % Progression.node(Progression.signature()).name, Palette.GOLD)


func _action(text: String, main: bool, what: Callable) -> Button:
	var b := UIBuild.button(text, 220, main)
	b.custom_minimum_size.y = 38
	AudioManager.wire_button(b)
	b.pressed.connect(what)
	_foot.add_child(b)
	return b


func _small(text: String, color: Color, size := 13) -> Label:
	var l := UIBuild.label(text)
	l.add_theme_font_size_override("font_size", size + (2 if InputManager.touch else 0))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
