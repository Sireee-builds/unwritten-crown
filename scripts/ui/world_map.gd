class_name WorldMap
extends CenterContainer
## The world map (M): the painted region, places, people and a legend.

signal closed

const KINGDOM := "res://assets/environments/kingdom/worldmap.png"
const IMAGE := "res://assets/environments/greenfield/worldmap.png"
const HIGH := 555.0
## Names moved a little, clear of a neighbour's name or a boss's mark.
const NUDGE := {"Guardian Grove": Vector2(0, 20), "Goblin Camp": Vector2(0, 22), "Fishers' Bank": Vector2(-6, -22), "Old Graveyard": Vector2(0, 8)}
const UNLABELLED := ["Greenfield Forest", "Eastern Wilds", "Southern Reaches"]

var world: Node
var _view: Control
var _size := Vector2.ZERO
var _where: Label
var _quests: VBoxContainer
# Held here: a texture dropped right after a draw call is freed and shows white.
# Loaded when the map is first opened, for the sake of a phone's memory.
var _painting: Texture2D
var _icons := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_size = Vector2(864, HIGH) if world.map_id() == "greenfield" else Vector2(roundf(HIGH * world.size.x / world.size.y), HIGH)
	var panel := PanelContainer.new()
	UIBuild.window_frame(panel, 22.0)
	add_child(panel)
	UIBuild.fit_screen(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(UIBuild.label("Greenfield" if world.map_id() == "greenfield" else "The Kingdom of Valedorn", &"HeadingLabel"))
	_where = UIBuild.label("", &"MutedLabel")
	_where.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_where.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_where)
	head.add_child(UIBuild.close_button(func() -> void: closed.emit()))
	box.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	_view = Control.new()
	_view.custom_minimum_size = _size
	_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_view.clip_contents = true
	_view.draw.connect(_draw_map)
	var mat := PanelContainer.new()  # the parchment the map is laid on
	var parchment := Art.frame("map_background", 20.0, 11.0)
	mat.add_theme_stylebox_override("panel", parchment if parchment != null else StyleBoxEmpty.new())
	mat.add_child(_view)
	row.add_child(mat)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 210
	side.add_theme_constant_override("separation", 4)
	row.add_child(side)
	side.add_child(UIBuild.label("Legend", &"GoldLabel"))
	var there := ["player", "quest", "turnin", "goal"]  # the kingdom has none of the others yet
	for entry in [["player", "You"], ["quest", "Quest to take"], ["turnin", "Quest to hand in"], ["goal", "Quest goal"], ["shop", "Shop"],
			["smith", "Blacksmith"], ["boss", "A boss's lair"], ["royal", "The king's men"], ["door", "Open house"],
			["copper", "Copper"], ["iron", "Iron"], ["wood", "Wood"], ["herb", "Herbs"], ["villager", "Villager"], ["chest", "Opened chest"]]:
		if world.map_id() != "greenfield" and not entry[0] in there:
			continue
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		var swatch := Control.new()
		swatch.custom_minimum_size = Vector2(22, 22)
		swatch.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		swatch.draw.connect(_marker.bind(swatch, entry[0], Vector2(11, 11)))
		line.add_child(swatch)
		var l := UIBuild.label(entry[1])
		l.add_theme_font_size_override("font_size", 14)
		line.add_child(l)
		side.add_child(line)
	side.add_child(HSeparator.new())
	_quests = VBoxContainer.new()
	_quests.add_theme_constant_override("separation", 3)
	side.add_child(_quests)


func open() -> void:
	if _painting == null:
		_painting = load(IMAGE if world.map_id() == "greenfield" else KINGDOM)
	visible = true
	_where.text = "You are in %s" % world.current_area if world.current_area != "" else ""
	for c in _quests.get_children():
		c.queue_free()
	_quests.add_child(UIBuild.label("On your mind", &"GoldLabel"))
	for id in QuestManager.tracked():
		var l := UIBuild.label(str(QuestManager.definition(id).get("name", id)), &"MutedLabel", true)
		l.add_theme_font_size_override("font_size", 14)
		l.custom_minimum_size.x = 200
		_quests.add_child(l)
	_view.queue_redraw()


func _draw_map() -> void:
	_view.draw_texture_rect(_painting, Rect2(Vector2.ZERO, _size), false)
	_view.draw_rect(Rect2(Vector2.ZERO, _size), Color(Palette.GOLD, 0.8), false, 2.0)
	var k: Vector2 = _size / Vector2(world.size)
	var font: Font = UITheme.FONT_HEADING
	_minor_markers(k)
	if world.map.has("names"):
		_kingdom_names(k)
	for a in ([] if world.map.has("names") else world.map.areas):
		if a.name in UNLABELLED:
			continue
		var r := Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3])
		var at: Vector2 = r.get_center() * k + Vector2(-100, 4)
		at.x = clampf(at.x, -40.0, _size.x - 160.0)
		at.y = maxf(at.y, 16.0)
		at += NUDGE.get(a.name, Vector2.ZERO)
		_view.draw_string_outline(font, at, a.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 6, Color(Palette.OBSIDIAN_DEEP, 0.95))
		_view.draw_string(font, at, a.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Palette.BONE)
	for c in get_tree().get_nodes_in_group("chests"):
		if c.is_opened():
			_marker(_view, "chest", c.position * k)
	for n: Npc in get_tree().get_nodes_in_group("npcs"):
		if not n.on_map(true):
			continue
		var at: Vector2 = n.map_position() * k
		var service := str(n.def.get("service", ""))
		if service != "":
			_marker(_view, "smith" if service in ["smith", "forge"] else "shop", at)
		var m: String = n.marker()
		if m == "!" or m == "?":
			_marker(_view, "quest" if m == "!" else "turnin", at + Vector2(0, -12 if service != "" else 0))
		elif service == "":
			_marker(_view, "villager", at)
	for boss in get_tree().get_nodes_in_group("boss"):
		if boss.is_alive():
			_marker(_view, "boss", boss.home * k)
	if world.attack_at() != Vector2.INF:
		var red: Vector2 = world.attack_at() * k
		_view.draw_circle(red, 17.0, Color(0.86, 0.2, 0.12, 0.45))
		_marker(_view, "boss", red)
		_view.draw_string_outline(font, red + Vector2(-90, 32), "Under attack", HORIZONTAL_ALIGNMENT_CENTER, 180, 14, 6, Color(Palette.OBSIDIAN_DEEP, 0.95))
		_view.draw_string(font, red + Vector2(-90, 32), "Under attack", HORIZONTAL_ALIGNMENT_CENTER, 180, 14, Color("f0866a"))
	for at in world.quests.places():
		_marker(_view, "goal", at * k)
	for s in get_tree().get_nodes_in_group("soldiers"):
		if s.is_alive() and s.position.x < world.size.x:
			royal_dot(_view, s.position * k, 4.5)
	_marker(_view, "player", world.map_position() * k)


const CRESTS := {"Royal Fields": "fields", "The Scorchlands": "scorchlands", "Ironridge": "ironridge", "Shadowfen": "shadowfen", "Forgotten Crownlands": "crownlands", "Valedorn": "valedorn"}


## The five lands with their crests and levels, and the places in them. A place's
## name moves aside when another word is already there.
func _kingdom_names(k: Vector2) -> void:
	var taken: Array[Rect2] = []
	for n: Array in world.map.names:
		var at := Vector2(n[2], n[3]) * k
		var word := _place(at, n[0], 21)
		var middle := word.get_center().x
		var crest := Rect2(middle - 17, word.position.y - 35, 34, 34)
		_view.draw_texture_rect(Art.crest(CRESTS[n[0]]), crest, false)
		_word(word, n[0], 21, Palette.GOLD)
		var under := _place(Vector2(middle, word.end.y + 12), n[1], 11)
		_word(under, n[1], 11, Palette.BONE)
		taken.append(crest.merge(word).merge(under) if n[0] != "Valedorn" else word.merge(under))
	for p: Array in world.map.spots:
		var at := Vector2(p[1], p[2]) * k
		var best := _place(at, p[0], 10)
		for off in [0, 12, -12, 24, -24, 36, -36, 48, -48]:
			var word := _place(at + Vector2(0, off), p[0], 10)
			if not taken.any(func(t: Rect2) -> bool: return t.intersects(word)):
				best = word
				break
		taken.append(best)
		_word(best, p[0], 10, Palette.BONE)


## Where a word goes that should have its middle at `at`, all of it on the map.
func _place(at: Vector2, text: String, height: int) -> Rect2:
	var wide := UITheme.FONT_HEADING.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	return Rect2(clampf(at.x - wide / 2.0, 6.0, _size.x - wide - 6.0), clampf(at.y - height, 4.0, _size.y - height - 6.0), wide, height)


func _word(at: Rect2, text: String, height: int, color: Color) -> void:
	var foot := Vector2(at.position.x, at.end.y - height * 0.12)
	_view.draw_string_outline(UITheme.FONT_HEADING, foot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 6, Color(Palette.OBSIDIAN_DEEP, 0.95))
	_view.draw_string(UITheme.FONT_HEADING, foot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


## Houses and things to gather, where there is room for them.
func _minor_markers(k: Vector2) -> void:
	var taken: Array[Vector2] = []
	for n: Npc in get_tree().get_nodes_in_group("npcs"):
		if n.on_map(true):
			taken.append(n.map_position() * k)
	for group in ["doors", "gather"]:
		for n in get_tree().get_nodes_in_group(group):
			var at: Vector2 = n.position * k
			if taken.any(func(t: Vector2) -> bool: return t.distance_to(at) < 20.0):
				continue
			taken.append(at)
			_marker(_view, "door" if group == "doors" else n.kind, at)


## One legend symbol, centred on `at`.
func _marker(c: Control, kind: String, at: Vector2) -> void:
	match kind:
		"wood", "herb", "copper", "iron", "door":
			c.draw_texture_rect(_icon(kind), Rect2(at - Vector2(8, 8), Vector2(16, 16)), false)
		"royal":
			royal_dot(c, at, 5.0)
		"villager":
			c.draw_texture_rect(_icon(kind), Rect2(at - Vector2(6, 6), Vector2(12, 12)), false)
		"player" when _icon("player") != null:
			c.draw_set_transform(at, world.player.aim.angle() + PI / 2, Vector2.ONE)
			c.draw_texture_rect(_icon("player"), Rect2(-10, -10, 20, 20), false)
			c.draw_set_transform(Vector2.ZERO)
		"quest" when _icon("quest_available") != null:
			c.draw_texture_rect(_icon("quest_available"), Rect2(at - Vector2(11, 11), Vector2(22, 22)), false)
		"turnin" when _icon("quest_turn_in") != null:
			c.draw_texture_rect(_icon("quest_turn_in"), Rect2(at - Vector2(11, 11), Vector2(22, 22)), false)
		"player":
			var dir: Vector2 = world.player.aim
			var tri := PackedVector2Array([at + dir * 10, at + dir.orthogonal() * 6 - dir * 5, at - dir.orthogonal() * 6 - dir * 5])
			c.draw_colored_polygon(tri, Palette.BONE)
			c.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Palette.OBSIDIAN, 2.0)
		"quest", "turnin":
			c.draw_circle(at, 9.0, Palette.OBSIDIAN)
			c.draw_circle(at, 7.5, Palette.GOLD)
			c.draw_string(ThemeDB.fallback_font, at + Vector2(-6, 5), "!" if kind == "quest" else "?",
				HORIZONTAL_ALIGNMENT_CENTER, 12, 14, Palette.OBSIDIAN)
		_:
			c.draw_texture_rect(_icon(kind), Rect2(at - Vector2(11, 11), Vector2(22, 22)), false)


## One of the king's men.
static func royal_dot(c: Control, at: Vector2, r: float) -> void:
	c.draw_circle(at, r, Color("8e1f2b"), true, -1.0, true)
	c.draw_circle(at, r, Palette.GOLD, false, 1.2, true)


## A marker picture, or null for the ones only Codex draws. Cached: see _painting.
func _icon(kind: String) -> Texture2D:
	if not _icons.has(kind):
		var painted := Art.codex("kit/markers/%s.png" % kind)
		if painted == null:
			painted = Art.codex("markers/%s.png" % kind)
		if painted == null and ResourceLoader.exists("res://assets/ui/markers/%s.png" % kind):
			painted = load("res://assets/ui/markers/%s.png" % kind)
		_icons[kind] = painted
	return _icons[kind]
