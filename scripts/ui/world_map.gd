class_name WorldMap
extends CenterContainer
## The world map (M): the painted region, places, people and a legend.

signal closed

const IMAGE := "res://assets/environments/greenfield/worldmap.png"
const VIEW := Vector2(864, 555)
## Names moved a little, clear of a neighbour's name or a boss's mark.
const NUDGE := {"Guardian Grove": Vector2(0, 20), "Goblin Camp": Vector2(0, 22), "Fishers' Bank": Vector2(-6, -22), "Old Graveyard": Vector2(0, 8)}
const UNLABELLED := ["Greenfield Forest", "Eastern Wilds", "Southern Reaches"]

var world: Node
var _view: Control
var _where: Label
var _quests: VBoxContainer
# Held here: a texture dropped right after a draw call is freed and shows white.
# Loaded when the map is first opened, for the sake of a phone's memory.
var _painting: Texture2D
var _icons := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	UIBuild.window_frame(panel, 22.0)
	add_child(panel)
	UIBuild.fit_screen(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	head.add_child(UIBuild.label("Greenfield", &"HeadingLabel"))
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
	_view.custom_minimum_size = VIEW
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
	for entry in [["player", "You"], ["quest", "Quest to take"], ["turnin", "Quest to hand in"], ["goal", "Quest goal"], ["shop", "Shop"],
			["smith", "Blacksmith"], ["boss", "A boss's lair"], ["royal", "The king's men"], ["door", "Open house"],
			["copper", "Copper"], ["iron", "Iron"], ["wood", "Wood"], ["herb", "Herbs"], ["villager", "Villager"], ["chest", "Opened chest"]]:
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
		_painting = load(IMAGE)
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
	_view.draw_texture_rect(_painting, Rect2(Vector2.ZERO, VIEW), false)
	_view.draw_rect(Rect2(Vector2.ZERO, VIEW), Color(Palette.GOLD, 0.8), false, 2.0)
	var k: Vector2 = VIEW / Vector2(world.size)
	var font: Font = UITheme.FONT_HEADING
	_minor_markers(k)
	for a in world.map.areas:
		if a.name in UNLABELLED:
			continue
		var r := Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3])
		var at: Vector2 = r.get_center() * k + Vector2(-100, 4)
		at.x = clampf(at.x, -40.0, VIEW.x - 160.0)
		at.y = maxf(at.y, 16.0)
		at += NUDGE.get(a.name, Vector2.ZERO)
		_view.draw_string_outline(font, at, a.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 6, Color(Palette.OBSIDIAN_DEEP, 0.95))
		_view.draw_string(font, at, a.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Palette.BONE)
	for c in get_tree().get_nodes_in_group("chests"):
		if c.is_opened():
			_marker(_view, "chest", c.position * k)
	for n in get_tree().get_nodes_in_group("npcs"):
		var at: Vector2 = n.map_position() * k
		var service := str(n.def.get("service", ""))
		if service != "":
			_marker(_view, service, at)
		var m: String = n.marker()
		if m == "!" or m == "?":
			_marker(_view, "quest" if m == "!" else "turnin", at + Vector2(0, -12 if service != "" else 0))
		elif service == "":
			_marker(_view, "villager", at)
	for boss in get_tree().get_nodes_in_group("boss"):
		if boss.is_alive():
			_marker(_view, "boss", boss.home * k)
	for at in world.quests.places():
		_marker(_view, "goal", at * k)
	for s in get_tree().get_nodes_in_group("soldiers"):
		if s.is_alive() and s.position.x < world.size.x:
			royal_dot(_view, s.position * k, 4.5)
	_marker(_view, "player", world.map_position() * k)


## Houses and things to gather, where there is room for them.
func _minor_markers(k: Vector2) -> void:
	var taken: Array[Vector2] = []
	for n in get_tree().get_nodes_in_group("npcs"):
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
