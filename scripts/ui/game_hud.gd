class_name GameHud
extends CanvasLayer
## The gameplay HUD (GDD section 48) and the in-game windows:
##   always    status (HP, MP, EXP, level, gold), minimap with time and area,
##             quest tracker, skill bar, interaction prompt, toasts
##   windows   dialogue (with portraits), quest journal (J), world map (M),
##             pause menu (Esc) with saving, rest, defeat
## Windows pause the world while they are open.

const KINGDOM_MINIMAP := "res://assets/environments/kingdom/minimap.png"
const MINIMAP := "res://assets/environments/greenfield/minimap.png"
const SLOT := Vector2(54, 60)     # a skill slot; the menu buttons are a smaller copy
const MENU_SLOT := Vector2(44, 48)
const TOUCH_MENU_SLOT := Vector2(58, 58)
const TOUCH_MENU_ICON := 36.0
const SLOT_ICON := 28.0
const SLOT_ICON_TOP := 10.0
const SLOT_KEY_TOP := 40.0
const MINI_ZOOM := 0.8   # minimap px drawn per screen px in the corner
const MINI_SIZE := Vector2(176, 132)  # the whole framed map
const TRACKER_WIDTH := 236.0  # the quests on screen; on a phone as narrow as the map
const MOST_TRACKED := 4  # quests on screen at once; the window (J) has them all
const MINI_INSET := 7.0             # how far the map sits under the frame
const HP_COLOR := Color("b5534a")
const MP_COLOR := Color("4f6fa8")
const EXP_COLOR := Color("c5a36a")

var autosave: Autosave
var _saved_sign: HBoxContainer
var world: Node

var _root: Control
var _hp_bar: ProgressBar
var _hp_text: Label
var _mp_bar: ProgressBar
var _mp_text: Label
var _exp_bar: ProgressBar
var _exp_text: Label
var _level_text: Label
var _gold_text: Label
var _clock: Label
var _area_label: Label
var _minimap: Control
var _dots := {}  # map badges by name
var _reminded := {}  # who spoke last of which quest under way
var _mini_tex: Texture2D
var _mini_scale := 4.0  # world px per minimap px
var _tracker: VBoxContainer
var _character: CharacterPanel
var _bag: BagWindow
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _boss_name: Label
var _boss_face: TextureRect
var _caption: PanelContainer
var _caption_for := 0.0
var _shop: ShopWindow
var _level_hint: Label
var _slots: Array = []  # [icon, shade, ability index or -1/-2/-3, panel]
var _prompt: PanelContainer
var _settings_open := false  # the pause menu is showing the settings
var _saved := false  # nothing has happened since the last save
var _clock_icon: TextureRect
var _toasts: VBoxContainer
var _said: Announcement  # the banner on screen
var _news_place := 0  # it lies under every window
var _news: Array = []  # announcements waiting their turn
var _skillbar: Control
var _minimap_box: Control
var _dialogue: DialogueBox
var _dlg_pages: Array = []  # still to come
var _dlg_all := 0
var _dlg_show: Callable  # shows one page: (page, its number, buttons)
var _dlg_buttons: Array = []
var _refused: Array[StringName] = []  # quests turned down
var _dimmed: Array = []  # parts of the HUD put away while people talk
var _journal: QuestLog
var _map: WorldMap
var _portals: PortalWindow
var _contest: ContestWindow
var _guild: GuildBoard
var _hiring: GuildHiring
var _mates: CompanionCards  # whom the hero has hired
var _buttons: BoxContainer
var _touch: TouchControls
var tutorial: Tutorial  # the first lesson, null when nobody is learning
var _status_panel: PanelContainer
var playing := ""  # see set_playing
var _inside := false  # the hero is in a house
var _tracker_head: TextureRect
var _menu: CenterContainer
var _menu_box: VBoxContainer
var _death: ColorRect
var _death_text: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mini_tex = load(MINIMAP if world.map_id() == "greenfield" else KINGDOM_MINIMAP)
	_mini_scale = 4.0 if world.map_id() == "greenfield" else 8.0
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = get_tree().root.theme  # a CanvasLayer does not inherit the window's theme
	add_child(_root)
	_build_status()
	_build_minimap()
	_build_tracker()
	_build_skillbar()
	_build_feedback()
	_build_dialogue()
	_journal = QuestLog.new()
	_journal.visible = false
	_journal.closed.connect(toggle_journal)
	_journal.changed.connect(_refresh_tracker)
	_journal.walk_wanted.connect(func(id: StringName) -> void:
		toggle_journal()
		QuestManager.set_tracked(id, true)
		_refresh_tracker()
		world.guide.go(id))
	_root.add_child(_journal)
	_map = WorldMap.new()
	_map.world = world
	_map.visible = false
	_map.closed.connect(toggle_map)
	_root.add_child(_map)
	_portals = PortalWindow.new()
	_portals.world = world
	_portals.visible = false
	_portals.closed.connect(close_portal)
	_root.add_child(_portals)
	_contest = ContestWindow.new()
	_contest.world = world
	_contest.visible = false
	_contest.closed.connect(close_contest)
	_root.add_child(_contest)
	_guild = GuildBoard.new()
	_guild.visible = false
	_guild.closed.connect(close_board)
	_guild.taken.connect(_take_from_board)
	_guild.walk_wanted.connect(func(id: StringName) -> void:
		close_board()
		QuestManager.set_tracked(id, true)
		_refresh_tracker()
		world.guide.go(id))
	_root.add_child(_guild)
	_hiring = GuildHiring.new()
	_hiring.world = world
	_hiring.visible = false
	_hiring.closed.connect(close_hiring)
	_hiring.changed.connect(_refresh_status)
	_root.add_child(_hiring)
	_build_menu()
	_character = CharacterPanel.new()
	_character.world = world
	_character.visible = false
	_character.changed.connect(_refresh_status)
	_character.closed.connect(toggle_character)
	_root.add_child(_character)
	InventoryManager.open_slots()  # settled now, with what is carried at the start
	_bag = BagWindow.new()
	_shop = ShopWindow.new()
	for w in [_bag, _shop]:
		w.world = world
		w.visible = false
		w.changed.connect(_refresh_status)
		_root.add_child(w)
	_bag.closed.connect(toggle_bag)
	_shop.closed.connect(close_shop)
	_build_menu_buttons()
	_root.move_child(_buttons, _journal.get_index())  # windows draw over the buttons
	_mates = CompanionCards.new()
	_mates.world = world
	_root.add_child(_mates)
	_root.move_child(_mates, _buttons.get_index())
	_build_boss_bar()
	_build_death()
	_touch = TouchControls.new()
	_touch.hud = self
	_touch.world = world
	_root.add_child(_touch)
	_root.move_child(_touch, _buttons.get_index())
	InputManager.touch_changed.connect(_fit_touch)
	_fit_touch()
	PhonePage.on_away(_step_away)
	autosave = Autosave.new()
	autosave.hud = self
	add_child(autosave)
	InventoryManager.item_changed.connect(func(_i, _n): _refresh_tracker())
	var p: Player = world.player
	p.hp_changed.connect(func(_a, _b): _refresh_status())
	p.mp_changed.connect(func(_a, _b): _refresh_status())
	GameManager.exp_gained.connect(func(_a): _refresh_status())
	GameManager.leveled_up.connect(_on_level_up)
	AchievementManager.earned.connect(_on_achievements)
	InventoryManager.gold_changed.connect(func(_g): _refresh_status())
	QuestManager.quest_progressed.connect(_on_quest_progressed)
	QuestManager.quest_started.connect(func(_q): _refresh_tracker())
	QuestManager.quest_completed.connect(func(_q): _refresh_tracker())
	world.guide.changed.connect(_refresh_tracker)
	InputManager.binding_changed.connect(func(a: StringName) -> void:
		if a == &"walk_to_quest":
			_refresh_tracker())
	TimeManager.time_changed.connect(func(_d, _m): _refresh_clock())
	_refresh_status()
	_refresh_tracker()
	_refresh_clock()


func is_modal() -> bool:
	return _dialogue.visible or _journal.visible or _map.visible or _menu.visible or _character.visible or _bag.visible or _shop.visible or _portals.visible or _contest.visible or _guild.visible or _hiring.visible


func _set_paused() -> void:
	get_tree().paused = is_modal()
	if is_modal():
		Engine.time_scale = 1.0  # a hit's short freeze must not slow the windows down
	_show_tracker()


## In a house or a room the hero's own panel, the quests and the little map are put
## away, and the buttons take the free corner.
func _show_indoors(inside: bool) -> void:
	_inside = inside
	_place_buttons()
	_show_parts()


## While a contest is played only the contest is on the screen: "game" puts everything
## else away, "fight" leaves the skills, "" brings it all back.
func set_playing(what: String) -> void:
	playing = what
	_show_parts()


func _show_parts() -> void:
	_status_panel.visible = not _inside and playing == ""
	_minimap_box.visible = not _inside and playing == ""
	_buttons.visible = playing == ""
	_skillbar.visible = not InputManager.touch and playing != "game"
	_show_tracker()


## The quests on screen make room for a window, and are not shown indoors.
func _show_tracker() -> void:
	var there := playing == "" and not _inside and not _quests_on_screen().is_empty() and not (_journal.visible or _map.visible or _character.visible or _bag.visible or _shop.visible or _portals.visible or _contest.visible or _guild.visible or _hiring.visible)
	_mates.visible = playing == "" and not is_modal()  # never in front of a window
	_tracker.get_parent().visible = there
	_tracker_head.visible = there


## A compact framed panel for the always-on HUD.
func _panel(min_size := Vector2.ZERO, alpha := 0.82, pad := Vector2(12, 8), art := "", margin := 16.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Palette.OBSIDIAN_DEEP, alpha)
	box.border_color = Color(Palette.ASHEN, 0.9)
	box.set_border_width_all(1)
	box.border_width_top = 2
	box.set_corner_radius_all(3)
	box.content_margin_left = pad.x
	box.content_margin_right = pad.x
	box.content_margin_top = pad.y
	box.content_margin_bottom = pad.y
	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = 6
	var painted := Art.frame(art, margin, pad.x, pad.y) if art != "" else null
	p.add_theme_stylebox_override("panel", painted if painted != null else box)
	return p


## A painted picture drawn `side` pixels square (0: the caller sizes it).
func _picture(tex: Texture2D, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size = Vector2(side, side)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _bar(color: Color, width: float, height := 12.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(width, height)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Palette.OBSIDIAN_DEEP
	bg.border_color = Palette.ASHEN
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = color.lightened(0.25)
	fill.border_width_top = 1
	var trough := Art.frame("bar_frame", 4.0, 0.0)
	var liquid := Art.frame("bar_fill", 3.0, 0.0)
	if liquid != null:
		liquid.modulate_color = color.lightened(0.15)
	bar.add_theme_stylebox_override("background", trough if trough != null else bg)
	bar.add_theme_stylebox_override("fill", liquid if liquid != null else fill)
	return bar


func _small(text: String, color := Palette.MUTED_TEXT, size := 13) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# --- status ------------------------------------------------------------------
func _build_status() -> void:
	var ch := GameManager.character
	var panel := _panel(Vector2(318, 0), 0.82, Vector2(16, 12), "status_frame")
	panel.position = Vector2(16, 14)
	panel.resized.connect(func() -> void:  # the buttons hang below it
		if _buttons != null:
			_place_buttons())
	_status_panel = panel
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = Art.codex("emblems/mage.png")
	icon.texture_filter = Art.filter_for(icon.texture)
	icon.custom_minimum_size = Vector2(36, 36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(icon)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -3)
	names.add_child(UIBuild.label(str(ch.get("name", "")), &"GoldLabel"))
	_level_text = _small("")
	names.add_child(_level_text)
	head.add_child(names)
	box.add_child(head)
	var rows := [["HP", HP_COLOR], ["MP", MP_COLOR], ["EXP", EXP_COLOR]]
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var mark := UIBuild.icon("icons/" + r[0].to_lower(), 18)
		mark.tooltip_text = r[0]
		row.add_child(mark)
		var bar := _bar(r[1], 170, 12 if r[0] != "EXP" else 7)
		row.add_child(bar)
		var text := _small("", Palette.BONE, 12)
		row.add_child(text)
		box.add_child(row)
		match r[0]:
			"HP":
				_hp_bar = bar
				_hp_text = text
			"MP":
				_mp_bar = bar
				_mp_text = text
			"EXP":
				_exp_bar = bar
				_exp_text = text
	var purse := HBoxContainer.new()
	purse.add_theme_constant_override("separation", 6)
	purse.add_child(UIBuild.icon("icons/gold", 18))
	_gold_text = _small("", Palette.GOLD, 13)
	purse.add_child(_gold_text)
	box.add_child(purse)
	_level_hint = _small("", Palette.BONE, 12)
	box.add_child(_level_hint)


func _refresh_status() -> void:
	var ch := GameManager.character
	var lvl := int(ch.get("level", 1))
	var cls: String = GameData.get_class_data(str(ch.get("class", ""))).get("name", "")
	_level_text.text = "Level %d %s" % [lvl, cls]
	var max_hp := int(Equipment.stat("hp"))
	var max_mp := int(Equipment.stat("mp"))
	_hp_bar.max_value = max_hp
	_hp_bar.value = float(ch.get("hp", 0))
	_hp_text.text = "%d / %d" % [int(ch.get("hp", 0)), max_hp]
	_mp_bar.max_value = max_mp
	_mp_bar.value = float(ch.get("mp", 0))
	_mp_text.text = "%d / %d" % [int(ch.get("mp", 0)), max_mp]
	var need := Progression.exp_to_next(lvl)
	_exp_bar.max_value = need
	_exp_bar.value = int(ch.get("exp", 0))
	_exp_text.text = "%d / %d" % [int(ch.get("exp", 0)), need]
	_gold_text.text = "%d gold" % InventoryManager.gold
	_level_hint.text = "Points to spend%s" % _press("skills", "  ·  press %s") if Progression.waiting() else ""


# --- minimap ------------------------------------------------------------------
func _build_minimap() -> void:
	var holder := Control.new()
	holder.anchor_left = 1.0
	holder.anchor_right = 1.0
	holder.offset_left = -MINI_SIZE.x - 14
	holder.offset_right = -14
	holder.offset_top = 14
	holder.offset_bottom = 14 + MINI_SIZE.y
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(holder)
	_minimap_box = holder
	_minimap = Control.new()
	_minimap.position = Vector2(MINI_INSET, MINI_INSET)
	_minimap.size = MINI_SIZE - Vector2.ONE * MINI_INSET * 2.0
	_minimap.clip_contents = true
	_minimap.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.draw.connect(_draw_minimap.bind(_minimap))
	holder.add_child(_minimap)
	var rim := Panel.new()
	rim.size = MINI_SIZE
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := Art.frame("minimap_frame", 16.0, 0.0)
	if frame != null:
		frame.draw_center = false
		rim.add_theme_stylebox_override("panel", frame)
	else:
		var line := StyleBoxFlat.new()
		line.draw_center = false
		line.border_color = Palette.ASHEN
		line.set_border_width_all(2)
		rim.add_theme_stylebox_override("panel", line)
	holder.add_child(rim)
	_area_label = _outlined("", Palette.GOLD)
	_area_label.add_theme_font_override("font", UITheme.FONT_HEADING)
	_area_label.add_theme_font_size_override("font_size", 12)
	_area_label.position = Vector2(0, MINI_INSET + 3)
	_area_label.size = Vector2(MINI_SIZE.x, 18)
	_area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(_area_label)
	_clock = _outlined("", Palette.BONE)
	_clock.add_theme_font_size_override("font_size", 11)
	var back := Panel.new()  # so that it can be read over a bright roof
	var dark := StyleBoxFlat.new()
	dark.bg_color = Color(Palette.OBSIDIAN_DEEP, 0.72)
	dark.set_corner_radius_all(4)
	back.add_theme_stylebox_override("panel", dark)
	back.position = Vector2(4, MINI_SIZE.y + 1)
	back.size = Vector2(MINI_SIZE.x - 8, 18)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(back)
	var time := HBoxContainer.new()
	time.alignment = BoxContainer.ALIGNMENT_CENTER
	time.add_theme_constant_override("separation", 5)
	time.position = Vector2(0, MINI_SIZE.y + 1)
	time.size = Vector2(MINI_SIZE.x, 18)
	time.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_icon = UIBuild.icon("icons/day", 17)
	time.add_child(_clock_icon)
	time.add_child(_clock)
	holder.add_child(time)


func _refresh_clock() -> void:
	_clock.text = "Day %d  ·  %s  ·  %s" % [TimeManager.day, TimeManager.time_string(), TimeManager.period_name()]
	var sky: String = {"Morning": "morning", "Afternoon": "day", "Evening": "evening"}.get(TimeManager.period_name(), "night")
	_clock_icon.texture = Art.codex("kit/icons/%s.png" % sky)


## Draws the neighbourhood around the player in the corner.
func _draw_minimap(c: Control) -> void:
	var p: Vector2 = world.map_position()
	var scale := MINI_ZOOM * _mini_scale / 4.0
	var origin := c.size / 2.0 - p / _mini_scale * scale
	var to_screen := func(world_pos: Vector2) -> Vector2: return origin + world_pos / _mini_scale * scale
	var shown := Rect2(origin, Vector2(_mini_tex.get_size()) * scale).intersection(Rect2(Vector2.ZERO, c.size))
	c.draw_texture_rect_region(_mini_tex, shown, Rect2((shown.position - origin) / scale, shown.size / scale))
	# People and quests first; houses and things to gather only where there is room.
	var taken: Array[Vector2] = []
	var people: Array = []
	for n: Npc in get_tree().get_nodes_in_group("npcs"):
		if not n.on_map(false):
			continue
		var at: Vector2 = to_screen.call(n.map_position())
		people.append([n.marker(), at])
		taken.append(at)
	for group in ["doors", "gather"]:
		for n in get_tree().get_nodes_in_group(group):
			var at: Vector2 = to_screen.call(n.position)
			if not shown.grow(6.0).has_point(at) or (group == "gather" and not n.available) \
					or taken.any(func(t: Vector2) -> bool: return t.distance_to(at) < 13.0):
				continue
			taken.append(at)
			_dot(c, "door" if group == "doors" else n.kind, at, 13.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.position.distance_to(p) < 700:
			_dot(c, "enemy", to_screen.call(e.position), 8.0)
	for s in get_tree().get_nodes_in_group("soldiers"):
		if s.is_alive():
			_dot(c, "royal", to_screen.call(s.position), 12.0)
	for p2: Portal in get_tree().get_nodes_in_group("portals"):
		_dot(c, "portal" if Portal.is_awake(p2.id) else "portal_asleep", to_screen.call(p2.position), 16.0)
	if world.attack_at() != Vector2.INF:
		var red: Vector2 = to_screen.call(world.attack_at()).clamp(Vector2(11, 11), c.size - Vector2(11, 11))
		c.draw_circle(red, 11.0 + 3.0 * sin(Time.get_ticks_msec() / 160.0), Color(0.86, 0.2, 0.12, 0.4))
		_dot(c, "attack", red, 19.0)
	for at in world.quests.places():
		var on_map: Vector2 = to_screen.call(at)
		_dot(c, "goal", on_map.clamp(Vector2(9, 9), c.size - Vector2(9, 9)), 15.0)
	if world.festival != null and world.festival._sign != null and world.festival._sign.visible:
		c.draw_texture_rect(world.festival._sign.texture, Rect2(to_screen.call(world.festival.host_place()) - Vector2(9, 9), Vector2(18, 18)), false)
	if world.contest != null:
		for m: Array in world.contest.marks():
			var spot: Vector2 = to_screen.call(m[0])
			spot = spot.clamp(Vector2(9, 9), c.size - Vector2(9, 9))
			c.draw_circle(spot, 9.0, Color(0.05, 0.04, 0.06, 0.7), true, -1.0, true)
			c.draw_texture_rect(m[1], Rect2(spot - Vector2(8, 8), Vector2(16, 16)), false)
	for who in people:
		match who[0]:
			"!":
				_dot(c, "quest", who[1], 16.0)
			"?":
				_dot(c, "turnin", who[1], 16.0)
			_:
				_dot(c, "villager", who[1], 10.0)
	var dir: Vector2 = world.player.aim if world.player.velocity.length() < 5 else world.player.velocity.normalized()
	c.draw_set_transform(to_screen.call(p), dir.angle() + PI / 2.0, Vector2.ONE)
	_dot(c, "player", Vector2.ZERO, 16.0)
	c.draw_set_transform(Vector2.ZERO)


## A map badge, `side` pixels wide. Kept in hand: see WorldMap._painting.
func _dot(c: Control, kind: String, at: Vector2, side: float) -> void:
	c.draw_texture_rect(Art.sign(kind), Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side), false)


# --- quest tracker --------------------------------------------------------------
## The quests at hand: a banner, then each quest with its goals and how far
## along they are. As wide as the mini map above it.
func _build_tracker() -> void:
	var panel := _panel(Vector2(_tracker_width(), 0), 0.6, Vector2(13, 11), "tracker_frame")
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -_tracker_width() - 14
	panel.offset_right = -14
	panel.offset_top = 14 + MINI_SIZE.y + 36
	_tracker = VBoxContainer.new()
	_tracker.add_theme_constant_override("separation", 3)
	_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_tracker)
	_root.add_child(panel)
	# Wrapped text is measured tall before it knows its width; a panel grows by
	# itself but never shrinks, so it is fitted again whenever that changes.
	panel.minimum_size_changed.connect(_fit_tracker, CONNECT_DEFERRED)
	# the banner hangs over the top edge of the frame
	_tracker_head = _picture(Art.codex("ui/banner.png"), 0)
	_tracker_head.stretch_mode = TextureRect.STRETCH_SCALE
	_tracker_head.anchor_left = 1.0
	_tracker_head.anchor_right = 1.0
	_tracker_head.offset_left = -_tracker_width() - 4
	_tracker_head.offset_right = -24
	_tracker_head.offset_top = panel.offset_top - 14
	_tracker_head.offset_bottom = panel.offset_top + 15
	_root.add_child(_tracker_head)
	var word := _heading("Quests", 13, Palette.BONE)
	word.set_anchors_preset(Control.PRESET_FULL_RECT)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tracker_head.add_child(word)


func _heading(text: String, size: int, color: Color) -> Label:
	var l := _outlined(text, color)
	l.add_theme_font_override("font", UITheme.FONT_HEADING)
	l.add_theme_font_size_override("font_size", size)
	return l


## What is on screen: the finished ones first, then the latest. With nothing to do,
## the next one that somebody has to give, so that there is always a way on.
func _quests_on_screen() -> Array[StringName]:
	var ids := QuestManager.tracked()
	ids.reverse()
	var out: Array[StringName] = ids.filter(QuestManager.is_ready)
	out.append_array(ids.filter(func(q: StringName) -> bool: return not QuestManager.is_ready(q)))
	if out.is_empty() and QuestManager.ids_in_state(QuestManager.State.ACTIVE).is_empty():
		for id in QuestManager.upcoming():
			if QuestManager.is_available(id):
				return [id]
	return out


## The key for it: to the first quest on screen, or no further.
func walk_to_quest() -> void:
	if world.guide.walking():
		world.guide.stop()
		return
	var ids := _quests_on_screen()
	if ids.is_empty():
		toast("There is no quest to walk to.")
	else:
		world.guide.go(ids[0])


## One quest on screen. Pressing it anywhere walks the hero to it, or stops them.
func _quest_block(id: StringName) -> VBoxContainer:
	var block := PanelContainer.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var b := Button.new()
	b.name = "Walk"
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "" if InputManager.touch else "Walk there (%s)" % _key(&"walk_to_quest")
	for state in ["normal", "hover", "pressed"]:
		var shine := StyleBoxFlat.new()
		shine.bg_color = Color(Palette.GOLD, 0.0 if state == "normal" else 0.12)
		shine.set_corner_radius_all(4)
		shine.set_expand_margin_all(3)
		b.add_theme_stylebox_override(state, shine)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx(&"ui_confirm")
		_walk_pressed(id))
	block.add_child(b)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(box)
	_tracker.add_child(block)
	return box


## The small button at the foot of a quest: walk there, or stop on the way.
func _go_button(id: StringName, first: bool) -> Button:
	var on_the_way: bool = world.guide.quest == id
	var b := UIBuild.plate_button("Stop" if on_the_way else "Walk there", _key(&"walk_to_quest") if first and not InputManager.touch else "", on_the_way)
	b.name = "Go"
	b.pressed.connect(_walk_pressed.bind(id))
	return b


func _walk_pressed(id: StringName) -> void:
	if not is_modal():
		world.guide.toggle.call_deferred(id)  # it builds this box anew, so not during the press


func _tracker_width() -> float:
	return MINI_SIZE.x if InputManager.touch else TRACKER_WIDTH


func _refresh_tracker() -> void:
	for c in _tracker.get_children():
		_tracker.remove_child(c)  # at once, or the panel still makes room for it
		c.queue_free()
	var ids := _quests_on_screen()
	var most := 1 if InputManager.touch else MOST_TRACKED  # the thumb's buttons begin below
	var more := ids.size() - most
	if more > 0:
		ids.resize(most)
	_show_tracker()
	var room := Control.new()  # under the banner
	room.custom_minimum_size.y = 4
	_tracker.add_child(room)
	for n in ids.size():
		var id: StringName = ids[n]
		var def := QuestManager.definition(id)
		var ready := QuestManager.is_ready(id)
		var whole: bool = n == 0 or world.guide.quest == id  # the others in short, with what comes next
		if n > 0:
			var rule := ColorRect.new()
			rule.color = Color(Palette.GOLD, 0.28)
			rule.custom_minimum_size.y = 1
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_tracker.add_child(rule)
		var block := _quest_block(id)
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 6)
		var mark := _picture(Art.codex("markers/%s.png" % ("quest_turn_in" if ready else "quest_available")), 18)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		top.add_child(mark)
		var title := _heading(str(def.get("name", id)), 13 if InputManager.touch else 14, Palette.GOLD.lightened(0.15 if whole else 0.0))
		_wrap(title)
		if InputManager.touch:  # one line
			title.autowrap_mode = TextServer.AUTOWRAP_OFF
			title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		top.add_child(title)
		if not whole:
			var arrow := _picture(Art.codex("kit/buttons/arrow_right.png"), 18)
			arrow.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			top.add_child(arrow)
		block.add_child(top)
		if ready or QuestManager.state(id) != QuestManager.State.ACTIVE:
			var giver: String = GameData.npc(def.get("giver", "")).get("name", "")
			block.add_child(_goal(("Return to %s" if ready else "Talk to %s") % giver, "", Palette.BONE))
			if whole:
				block.add_child(_go_button(id, n == 0))
			continue
		var counts := QuestManager.progress(id)
		var objs: Array = def.get("objectives", [])
		var lines := 0
		for i in objs.size():
			if InputManager.touch or not whole:  # only the next things to do
				if QuestManager.is_met(id, i) or lines == (2 if whole else 1):
					continue
				lines += 1
			var need := int(objs[i].count)
			var have: int = mini(counts[i], need) if i < counts.size() else 0
			var done := have >= need
			var count := "Done" if done else ("%d/%d" % [have, need] if need > 1 else "")
			block.add_child(_goal(str(objs[i].label), count, Palette.MUTED_TEXT if done else Palette.BONE))
			if whole and need > 1 and not done and not InputManager.touch:
				var bar := _bar(EXP_COLOR, 0, 9)
				UIBuild.style_progress(bar)
				bar.max_value = need
				bar.value = have
				block.add_child(bar)
		if whole:
			block.add_child(_go_button(id, n == 0))
	if more > 0 and not InputManager.touch:
		var rest := _goal("and %d more (%s)" % [more, _key(&"journal")], "", Palette.MUTED_TEXT)
		_tracker.add_child(rest)
	_fit_tracker.call_deferred()


## Exactly as tall as the quests it lists.
func _fit_tracker() -> void:
	_tracker.get_parent().size = Vector2(_tracker_width(), 0)


## One goal: what to do on the left, how many on the right.
func _goal(text: String, count: String, color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var what := _outlined(text, color)
	what.add_theme_font_size_override("font_size", 12 if InputManager.touch else 13)
	_wrap(what)
	row.add_child(what)
	if count != "":
		var how_many := _heading(count, 12, Palette.SILVER if count == "Done" else Palette.GOLD)
		how_many.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(how_many)
	return row


func _wrap(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_constant_override("line_spacing", -2)


func _outlined(text: String, color: Color) -> Label:
	var l := _small(text, color, 13)
	l.add_theme_color_override("font_outline_color", Palette.OBSIDIAN)
	l.add_theme_constant_override("outline_size", 4)
	return l


func _on_quest_progressed(id: StringName) -> void:
	_refresh_tracker()
	if QuestManager.is_ready(id):
		var def := QuestManager.definition(id)
		var giver: String = GameData.npc(QuestManager.ender(id)).get("name", "")
		show_area(str(def.name), "Ready to hand in to %s" % giver, "quest")
		AudioManager.play_sfx(&"pickup")


# --- skill bar -------------------------------------------------------------------
func _build_skillbar() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -260
	bar.offset_right = 260
	bar.offset_top = -74
	bar.offset_bottom = -14
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)
	_skillbar = bar
	_add_slot(bar, Art.codex("skills/light_ball.png"), &"attack", -1)
	for i in 5:
		_add_slot(bar, null, StringName("skill_%d" % (i + 1)), i)
	_add_slot(bar, TouchControls.TURN, &"skill_set", -4)
	var roll := Art.codex("hud/dodge.png")
	_add_slot(bar, roll if roll != null else Art.trait_icon("agile"), &"dodge", -2)
	var flask := Art.codex("hud/potion.png")
	_add_slot(bar, flask if flask != null else load("res://assets/ui/icons/item/potion.png"), &"quick_heal", -3)


func _add_slot(bar: HBoxContainer, tex: Texture2D, key: StringName, index: int) -> Control:
	var panel := _panel(SLOT, 0.9, Vector2.ZERO, "skill_slot", 8.0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_END
	bar.add_child(panel)
	var stack := Control.new()
	stack.custom_minimum_size = SLOT
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stack)
	var icon := _slot_face(stack, tex, key)
	var shade := ColorRect.new()  # drains away as the skill cools down
	shade.color = Color(0.02, 0.02, 0.03, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(shade)
	_slots.append([icon, shade, index, panel])
	return panel


## A key's name, short enough for a slot.
static func _key(action: StringName) -> String:
	if action == &"":
		return ""
	return InputManager.binding_label(action).replace("Left mouse", "LMB").replace("Right mouse", "RMB").replace("Middle mouse", "MMB").replace("Mouse ", "M").replace("Escape", "Esc")


## The picture and the key under it, the same on skill slots and menu buttons.
func _slot_face(parent: Control, tex: Texture2D, action: StringName, k := 1.0) -> TextureRect:
	var icon := _picture(tex, SLOT_ICON * k)
	icon.texture_filter = Art.filter_for(tex)
	icon.position = Vector2((SLOT.x - SLOT_ICON) / 2.0, SLOT_ICON_TOP) * k
	parent.add_child(icon)
	var l := _outlined(_key(action), Palette.BONE)
	InputManager.binding_changed.connect(func(_a: StringName) -> void: l.text = _key(action))
	l.add_theme_font_size_override("font_size", 11 if k == 1.0 else 10)
	l.position = Vector2(0, SLOT_KEY_TOP * k)
	l.size = Vector2(SLOT.x * k, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return icon


func _refresh_skillbar() -> void:
	var p: Player = world.player
	for s in _slots:
		var index: int = s[2]
		var left := 0.0
		var total := 1.0
		var usable := true
		match index:
			-1:
				left = p.cooldown_left("basic")
				total = float(Player.BASIC.cooldown)
			-2:
				left = p.cooldown_left("dodge")
				total = Player.DODGE_COOLDOWN
			-3:
				usable = _has_drink()
			-4:
				s[3].visible = Progression.sets_in_use().size() > 1
			_:
				var a := p.ability(index)
				s[3].visible = not a.is_empty()  # a key joins the bar with its skill
				if a.is_empty():
					continue
				_show_skill(s[0], str(a.id))
				left = p.cooldown_left(a.id)
				total = Progression.ability_cooldown(a)
				usable = p.mp() >= p.cost_of(a)
		var shade: ColorRect = s[1]
		var frac := clampf(left / maxf(0.01, total), 0.0, 1.0)
		shade.position = Vector2((SLOT.x - SLOT_ICON) / 2.0, SLOT_ICON_TOP + SLOT_ICON * (1.0 - frac))
		shade.size = Vector2(SLOT_ICON, SLOT_ICON * frac)
		s[0].modulate = Color.WHITE if usable else Color(0.45, 0.45, 0.6)


## Gives a slot the picture of the skill in it.
func _show_skill(icon: TextureRect, id: String) -> void:
	if icon.get_meta("skill", "-") == id:
		return
	icon.set_meta("skill", id)
	icon.texture = Art.skill_icon(id)
	if icon.texture != null:
		icon.texture_filter = Art.filter_for(icon.texture)


# --- prompt, toasts, banners ------------------------------------------------------
func _build_feedback() -> void:
	_prompt = PanelContainer.new()  # only the key: what it does is in plain sight
	_prompt.custom_minimum_size = Vector2(24, 24)
	_prompt.add_theme_stylebox_override("panel", HdBox.create("ui/key_cap", HdBox.Mode.WHOLE, 0.0, Vector2(6, 0)))
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	_root.add_child(_prompt)
	var key := _small(InputManager.binding_label(&"interact"), Palette.GOLD, 13)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt.add_child(key)
	InputManager.binding_changed.connect(func(_a: StringName) -> void: key.text = InputManager.binding_label(&"interact"))
	_toasts = VBoxContainer.new()
	_toasts.anchor_top = 1.0
	_toasts.anchor_bottom = 1.0
	_toasts.offset_left = 74  # clear of the button column
	_toasts.offset_top = -200
	_toasts.offset_right = 520
	_toasts.offset_bottom = -20
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toasts)
	_news_place = _root.get_child_count()


## A small note at the side: what was found, what was drunk, why something does not work.
## What the player must not miss goes on a banner (show_area).
func toast(text: String, color := Palette.BONE) -> void:
	var l := Announcement.note(text, color, world.region(), absf(_toasts.offset_right - _toasts.offset_left))
	_toasts.add_child(l)
	while _toasts.get_child_count() > 6:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


## The small sign beside the map: the game has saved itself.
func show_saved() -> void:
	if _saved_sign == null:
		_saved_sign = HBoxContainer.new()
		_saved_sign.add_theme_constant_override("separation", 6)
		_saved_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_saved_sign.anchor_left = 1.0
		_saved_sign.anchor_right = 1.0
		_saved_sign.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		_saved_sign.offset_right = -MINI_SIZE.x - 26
		_saved_sign.offset_left = _saved_sign.offset_right
		_saved_sign.offset_top = 16
		_saved_sign.add_child(BookPage._icon("hud/journal", 20))
		_saved_sign.add_child(_outlined("Saved", Palette.GOLD))
		_root.add_child(_saved_sign)
	var tw := _saved_sign.create_tween()
	tw.tween_property(_saved_sign, "modulate:a", 1.0, 0.3).from(0.0)
	tw.tween_interval(1.6)
	tw.tween_property(_saved_sign, "modulate:a", 0.0, 0.6)


## New achievements: a banner of their own.
func _on_achievements(ids: Array, gold: int) -> void:
	var a: Dictionary = AchievementManager.all().filter(func(x: Dictionary) -> bool: return x.id == ids[0])[0]
	var one := ids.size() == 1
	show_area(a.name if one else "%d achievements earned" % ids.size(), ("Achievement  ·  %s" % a.text if one else "They are in your character window") + "  ·  +%s gold" % BookPage._number(gold), "achievement", a.icon if one else "kit/icons/exp")
	AudioManager.play_sfx(&"quest_accept")
	_refresh_status()


## Announces something on a banner, one at a time. `style` is one of assets/ui/banners;
## without it, it is that of the land the hero is in. `icon` stands on top (BookPage.picture).
func show_area(name: String, sub := "", style := "", icon := "") -> void:
	if style == "":
		style = world.region()
	if icon == "" and Announcement.EDGE.keys().find(style) in range(1, 7):  # the lands have crests
		icon = "kingdom/crest_" + style
	var it := [name, sub, style, icon]
	if it in _news:
		return
	if style == "alarm" and _news.size() > 1:
		_news.insert(1, it)  # danger does not wait behind good news
	else:
		_news.append(it)
	if _news.size() == 1:
		_show_news()


func _show_news() -> void:
	var it: Array = _news[0]
	if is_instance_valid(_said):
		_said.queue_free()
	_said = Announcement.create(it[0], it[1], it[2], BookPage.picture(it[3]) if it[3] != "" else null, _root.size.x - 24.0)
	var at := Vector2(roundf((_root.size.x - _said.size.x) / 2.0), 97.0 + _news_drop() - (Announcement.TOP + Announcement.LOW) / 2.0)
	_said.position = at
	_root.add_child(_said)
	_root.move_child(_said, _news_place)
	var tw := _said.create_tween()
	tw.tween_property(_said, "modulate:a", 1.0, 0.35).from(0.0)
	tw.parallel().tween_property(_said, "position:y", at.y, 0.35).from(at.y - 10.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(1.9 if it[1] == "" else 2.8)
	tw.tween_property(_said, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		_said.queue_free()
		_news.pop_front()
		if not _news.is_empty():
			_show_news())


## With fingers the row of menu buttons and the boss's health come first.
func _news_drop() -> float:
	return 68.0 if InputManager.touch else 0.0


func _on_level_up(level: int) -> void:
	show_area("Level %d" % level, "", "level")  # no words, spoken or written
	var news := Progression.news(level)
	if news != "":
		show_area("Something new to learn", news + _press("skills"), "level")
	var look := Looks.opened_at(level)
	if not look.is_empty():
		Looks.wear(look.id)
		world.player.refresh_gear()
		show_area("New look: %s" % look.name, ("In your character window" + _press("character")), "level")
	AudioManager.play_sfx(&"level_up")
	Fx.ring(world.fx_layer, world.player.position, true, 3.0, 0.9)
	_refresh_status()


func _process(delta: float) -> void:
	if _inside != (world.indoors != ""):
		_show_indoors(not _inside)
	_caption_for -= delta
	if _caption_for <= 0.0:
		_caption.visible = false
	if _area_label.text != world.current_area:  # a long name is written smaller
		_area_label.text = world.current_area
		var wide := UITheme.FONT_HEADING.get_string_size(_area_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		_area_label.add_theme_font_size_override("font_size", clampi(int(12.0 * (MINI_SIZE.x - 2 * MINI_INSET - 6) / maxf(wide, 1.0)), 8, 12))
	_minimap.queue_redraw()
	_refresh_skillbar()
	_refresh_boss()
	var it: Variant = world.current_interactable
	if is_instance_valid(it) and not is_modal() and not _death.visible and not InputManager.touch:
		var spot: Vector2 = it.interact_position() + Vector2(0, 20)
		var hero: Vector2 = world.player.position
		if absf(spot.x - hero.x) < 22.0 and spot.y > hero.y - 44.0:
			spot.y = maxf(spot.y, hero.y + 14.0)  # below the hero's feet, not over them
		var screen: Vector2 = world.get_viewport().get_canvas_transform() * spot
		_prompt.position = (screen - Vector2(_prompt.size.x / 2.0, 12)).round()
		_prompt.visible = true
	else:
		_prompt.visible = false


# --- dialogue -----------------------------------------------------------------
func _build_dialogue() -> void:
	_dialogue = DialogueBox.new()
	_root.add_child(_dialogue)
	_dialogue.page_wanted.connect(_next_page)
	_dialogue.close_wanted.connect(close_dialogue)


## Shows pages of text; the last page gets `buttons` ([label, callable] pairs).
## Each page is what is said, or {"words"} with "voice", its recording, or
## "quest", to show the goals and rewards of that quest under it.
func _show_dialogue(speaker: String, title: String, pages: Array, buttons: Array, portrait := {}) -> void:
	_start_pages(pages, buttons, func(page: Variant, n: int, choices: Array) -> void:
		var more: Dictionary = page if page is Dictionary else {}
		var card: Control = QuestCard.card(more.quest, more.get("pay", {})) if more.has("quest") else null
		_dialogue.show_talk(speaker, title, more.get("words", page), n, _dlg_all, choices, portrait, card)
		if more.has("voice"):
			AudioManager.play_npc_line(more.voice))
	_put_away([_skillbar, _toasts, _prompt])


## Story pages: each is {"title", "text"} or {"title", "keys"}, with "voice" when it is read aloud.
func narrate(kicker: String, pages: Array, choices_after := []) -> void:
	_start_pages(pages, choices_after if not choices_after.is_empty() else [["Begin", close_dialogue]], func(page: Dictionary, n: int, choices: Array) -> void:
		_dialogue.show_story(kicker, page.title, page.get("text", ""), n, _dlg_all, choices, page.get("keys", []), page.get("painting", ""))
		if page.has("voice"):
			AudioManager.play_npc_line(page.voice))
	_put_away([_skillbar, _toasts, _prompt, _status_panel, _buttons, _minimap_box, _tracker.get_parent(), _tracker_head])


## The first lesson, for whoever wants it.
func start_tutorial() -> void:
	close_dialogue()
	if tutorial != null:
		tutorial.queue_free()
	tutorial = Tutorial.new()
	tutorial.hud = self
	tutorial.world = world
	tutorial.tree_exited.connect(func() -> void: tutorial = null)
	_root.add_child(tutorial)
	_root.move_child(tutorial, _buttons.get_index())


func _start_pages(pages: Array, buttons: Array, show: Callable) -> void:
	_dlg_pages = pages.duplicate()
	_dlg_all = pages.size()
	_dlg_buttons = buttons
	_dlg_show = show
	AudioManager.hush_street()  # a greeting in passing would be heard over other words
	_next_page()
	_set_paused()


func _next_page() -> void:
	AudioManager.stop_voice()
	if _dlg_pages.is_empty():
		close_dialogue()
		return
	var page: Variant = _dlg_pages.pop_front()
	_dlg_show.call(page, _dlg_all - _dlg_pages.size() - 1, _dlg_buttons if _dlg_pages.is_empty() else [])


func close_dialogue() -> void:
	if not _dialogue.fade_away(_end_dialogue):  # a story fades out first
		_end_dialogue()


func _end_dialogue() -> void:
	_dialogue.close()
	_put_away([])
	AudioManager.stop_voice()
	_set_paused()


## Hides these parts of the HUD, and brings back any hidden before.
func _put_away(parts: Array) -> void:
	for c: CanvasItem in _dimmed:
		c.modulate.a = 1.0
	_dimmed = parts.filter(func(c: Variant) -> bool: return c != null)
	for c: CanvasItem in _dimmed:
		c.modulate.a = 0.0


func open_npc(npc: Npc) -> void:
	npc.say("", 0.0)  # what they called out in passing is over
	var portrait := npc.portrait()
	var title := str(npc.def.get("title", ""))
	var asked := QuestManager.wanted("talk", npc.npc_id)
	if not asked.is_empty():  # somebody sent the hero to hear this
		_show_dialogue(npc.display_name(), title, asked.text, [["Thank you", close_dialogue]], portrait)
		QuestManager.record("talk", npc.npc_id)
		return
	# what is done comes before what is new, and that before what is under way
	var order := npc.quests().map(func(q: String) -> StringName: return StringName(q))
	# (those turned down wait behind the others), the lowest level first
	var rank := func(q: StringName) -> int: return -2 if QuestManager.is_ready(q) else _refused.find(q) if QuestManager.is_available(q) else 999
	order = order.filter(func(q: StringName) -> bool: return QuestManager.state(q) != QuestManager.State.INACTIVE or QuestManager.definition(q).giver == npc.npc_id)
	# what hangs on the guild's board is read there; at the table it is only handed in
	order = order.filter(func(q: StringName) -> bool: return not QuestManager.contracts.has(String(q)) or QuestManager.is_ready(q))
	order.sort_custom(func(a: StringName, b: StringName) -> bool: return [rank.call(a), int(QuestManager.contracts.has(String(a))), QuestManager.level_of(a), String(a)] < [rank.call(b), int(QuestManager.contracts.has(String(b))), QuestManager.level_of(b), String(b)])
	var elspeth: bool = npc.def.get("service", "") == "guild_quests" and Contracts.are_open()
	for id: StringName in order:
		var def := QuestManager.definition(id)
		if QuestManager.is_ready(id) and QuestManager.ender(id) == npc.npc_id:
			var answers: Array = def.get("choices", []).map(func(c: Dictionary) -> Array: return [c.label, _answer.bind(id, npc, c, portrait)])
			_show_dialogue(npc.display_name(), title, def.get("complete", ["Thank you."]) + [_quest_page("Quest finished", id) if answers.is_empty() else str(def.ask)],
				([["Hand in quest", _turn_in.bind(id, npc)]] if answers.is_empty() else answers) + _service(npc), portrait)
			if elspeth:
				AudioManager.play_npc_line("val_elspeth_%d" % (7 if world.player.hp() < world.player.max_hp() * 0.5 else 3))
			return
		if QuestManager.is_available(id) and def.giver == npc.npc_id:
			_show_dialogue(npc.display_name(), title, def.get("offer", []) + [_quest_page("New quest", id)],
				[["Accept", _accept.bind(id)]] + _service(npc) + [["Not now", _refuse.bind(id)]], portrait)
			return
		if QuestManager.state(id) == QuestManager.State.ACTIVE and _reminded.get(npc.npc_id, "") != String(id):
			_reminded[npc.npc_id] = String(id)  # the next time they talk of something else
			_show_dialogue(npc.display_name(), title, [str(def.get("progress", "")), _quest_page("Under way", id)], _service(npc) + [["Farewell", close_dialogue]], portrait)
			return
	_reminded.erase(npc.npc_id)
	if elspeth and GuildRank.trial() > 0 and QuestManager.state(StringName(Contracts._trial_id())) == QuestManager.State.INACTIVE:
		_about_my_rank(npc)
		return
	_show_dialogue(npc.display_name(), title, [_next_words(npc)], _service(npc) + [["Farewell", close_dialogue]], portrait)


## At the end of some quests the hero decides. The answer comes first, then the reward.
func _answer(id: StringName, npc: Npc, choice: Dictionary, portrait: Dictionary) -> void:
	_show_dialogue(npc.display_name(), str(npc.def.get("title", "")), choice.say + [_quest_page("Quest finished", id)],
		[["Hand in quest", _turn_in.bind(id, npc, choice)]], portrait)


func _quest_page(kicker: String, id: StringName) -> Dictionary:
	var def := QuestManager.definition(id)
	return {"words": "%s: %s  (level %d)" % [kicker, def.name, QuestManager.level_of(id)], "quest": id}


## One thing a person says, and another the next time they are spoken to. When all
## has been heard, it begins again. What was heard is kept with the hero.
func _next_words(npc: Npc) -> Dictionary:
	var all := _all_words(npc)
	var kept: Dictionary = GameManager.character.get_or_add("heard", {})
	var heard: Array = kept.get(npc.npc_id, [])
	var fresh := all.filter(func(w: Dictionary) -> bool: return not heard.has(w.id))
	if fresh.is_empty():
		fresh = all.filter(func(w: Dictionary) -> bool: return heard.is_empty() or w.id != heard.back())
		heard = []
	var now: Dictionary = fresh[0] if not fresh.is_empty() else all[0]
	heard.append(now.id)
	kept[npc.npc_id] = heard
	return now


## All a person has to say at this point of the story, in order: a greeting, the
## newest of the longer things on their mind, and the rest of their small talk.
func _all_words(npc: Npc) -> Array:
	var lines: Array = npc.def.get("lines", ["..."])
	var small := []
	for i in lines.size():
		small.append({"id": "l%d" % i, "words": lines[i], "voice": "%s_%d" % [npc.npc_id, i + 1]})
	var aloud := npc.recorded(true)  # the kingdom's people have a few that can be heard
	for words: String in aloud:
		var same := small.filter(func(w: Dictionary) -> bool: return w.words == words)
		if same.is_empty():
			small.append({"id": "r" + str(aloud[words]), "words": words, "voice": aloud[words]})
		else:
			same[0].voice = aloud[words]
	var level := Progression.level()
	var tales: Array = npc.def.get("tales", [])
	var known: Array = tales.filter(func(t: Array) -> bool: return int(t[0]) <= level and (t.size() < 3 or QuestManager.state(StringName(t[2])) == QuestManager.State.COMPLETED) and (t.size() < 4 or QuestManager.choice(StringName(t[2])) == t[3]))
	var long := []
	for tale: Array in known.slice(-3):
		var at := tales.find(tale)
		var one := {"id": "t%d" % at, "words": tale[1]}
		if tale.size() < 3 or tale[2] != "k09_the_unwritten_crown":  # these are only written
			one.voice = "%s_%d" % [npc.npc_id, lines.size() + at + 1]
		long.push_front(one)
	return [small[0]] + long + small.slice(1)


## What a searched place tells.
func open_find(goal: Dictionary) -> void:
	_show_dialogue(str(goal.title), "", goal.text, [["Continue", close_dialogue]])
	AudioManager.play_sfx(&"pickup")


## A page with a line of spoken.json, and more after it that is only written.
func _spoken(who: String, line: String, more := "") -> Dictionary:
	return {"words": GameData.spoken(who, line) + more, "voice": who + "_" + line}


## The king's collectors want their due. `answer` is told whether it was paid.
func open_tax(captain: String, due: int, answer: Callable) -> void:
	var have := InventoryManager.gold
	var reply := func(paid: bool) -> void:
		close_dialogue()
		answer.call(paid)
	var buttons := []
	if have >= due:
		buttons.append(["Pay %d gold" % due, reply.bind(true), &"PayButton"])
	buttons.append(["Refuse and fight", reply.bind(false), &"FightButton"])
	var ask := _spoken("tax_captain", "pay", "\n\nThe tax is %d gold. You carry %d." % [due, have])
	if have < due:
		ask = _spoken("tax_captain", "poor", "\n\nThe tax is %d gold. You carry %d." % [due, have])
	_show_dialogue(captain, "Collector of the Crown", [_spoken("tax_captain", "halt"), "Every soul in Ashbrook owes the crown its tax, and I have the book here to prove it. Your name is new in it. How old are you, by the way?", ask], buttons, {"id": "tax_captain", "appearance": {}, "royal": true})


## The "trade" button of a shopkeeper or smith.
func _service(npc: Npc) -> Array:
	var kind := str(npc.def.get("service", ""))
	var contest := Contests.run_by(world, npc.npc_id)
	var out := [] if contest == "" else [["The contest", open_contest.bind(contest)]]
	if kind == "":
		return out
	if kind == "guild_quests":
		return out + [["See the quests", open_board], ["About my rank", _about_my_rank.bind(npc)]]
	if kind == "guild_hiring":
		return out + [["See the adventurers", open_hiring]]
	return out + [["Open the forge" if kind in ["smith", "forge"] else "Trade", open_shop.bind(kind, npc.display_name())]]


## The rules of the contest at this festival, and the way into it.
func open_contest(id: String) -> void:
	close_dialogue()
	_contest.open(id)
	AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


func show_contest_result(id: String, result: int) -> void:
	close_windows()
	_contest.show_result(id, result)
	_set_paused()
	_refresh_status()


func close_contest() -> void:
	_contest.shut()
	set_playing("")
	AudioManager.play_sfx(&"ui_back")
	_set_paused()


func open_shop(kind: String, keeper: String) -> void:
	close_dialogue()
	_shop.open(kind, keeper)
	AudioManager.play_sfx(&"anvil" if kind in ["smith", "forge"] else &"shop_bell")
	_set_paused()


## Whatever is open, for something that happens in the world.
func close_windows() -> void:
	_bag.visible = false
	_shop.visible = false
	_set_paused()


func close_shop() -> void:
	_shop.visible = false
	AudioManager.play_sfx(&"ui_back")
	_set_paused()


func toggle_bag() -> void:
	if _bag.visible:
		_bag.visible = false
		AudioManager.play_sfx(&"ui_back")
	else:
		_bag.open()
		AudioManager.play_sfx(&"bag")
	_set_paused()


func _refuse(id: StringName) -> void:
	_refused.erase(id)  # the latest goes to the end of the line
	_refused.append(id)
	close_dialogue()


func _accept(id: StringName) -> void:
	QuestManager.start(id)
	AudioManager.play_sfx(&"quest_accept")
	close_dialogue()
	var def := QuestManager.definition(id)
	if def.has("begin"):  # something happens at once
		world.begin_quest(def)
		narrate(str(def.name), def.begin)
		return
	show_area(str(def.name), "New quest" + _press("journal", "  ·  press %s for details"), "quest")


func _turn_in(id: StringName, npc: Npc, choice := {}) -> void:
	var r := QuestManager.turn_in(id, str(choice.get("id", "")))
	if r.is_empty():
		close_dialogue()
		return
	AudioManager.play_sfx(&"quest_complete")
	show_area("Quest complete", str(QuestManager.definition(id).name), "done")
	var def := QuestManager.definition(id)
	var scene: Dictionary = {"title": choice.title, "pages": choice.scene.map(func(p: Dictionary) -> Dictionary: return {"painting": "story/ending_" + str(choice.id)}.merged(p))} if choice.has("scene") else def.get("scene", {})
	_show_dialogue(npc.display_name(), str(npc.def.get("title", "")),
		[{"words": "Quest complete: %s" % def.name, "quest": id, "pay": {"exp": r.exp, "gold": r.gold}}], [["Continue", narrate.bind(scene.title, scene.pages, [["Go on playing", close_dialogue]])] if not scene.is_empty() else ["Farewell", close_dialogue]],
		{"id": npc.npc_id, "appearance": npc.rig_appearance(), "class": str(npc.def.get("class", ""))})
	if npc.def.get("service", "") == "guild_quests":
		var before := GuildRank.rank()
		GuildRank.look(self)
		AudioManager.play_npc_line("val_elspeth_%d" % (9 if GuildRank.rank() > before else 6))
	_refresh_status()
	_refresh_tracker()


## At a shut gate. `may_wait` offers to sit there until it opens.
func open_gate(words: String, may_wait: bool) -> void:
	_show_dialogue("The Gate Watch", "", [_spoken("gate", "knock"), words],
		[["Wait until morning", _wait_at_gate], ["Not now", close_dialogue]] if may_wait else [["Farewell", close_dialogue]])


func _wait_at_gate() -> void:
	close_dialogue()
	await SceneManager.fade_out(0.4)
	world.wait_for_morning()
	await SceneManager.fade_in(0.6)


func open_rest() -> void:
	_show_dialogue("Your bed", "", ["The cottage is warm and smells of bread. The covers are turned back, and somebody has put a hot stone under them for your feet. Sleep until morning? You will wake at six, fully healed, when the village gates open."],
		[["Sleep", _rest], ["Not now", close_dialogue]])


## The guild's board: the quests of today, of every rank.
func open_board() -> void:
	close_dialogue()
	GuildRank.look(self)
	if not Contracts.are_open():
		_show_dialogue("The guild board", "", ["Sheets in seven colours, one over the other. Only those whose name stands in the guild book may take one. Talk to the guild master."], [["Step back", close_dialogue]])
		return
	if Contracts.is_due():
		Contracts.renew()
	_guild.open()
	AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


func close_board() -> void:
	_guild.visible = false
	AudioManager.play_sfx(&"ui_back")
	_set_paused()
	_refresh_tracker()


## Where the hero stands in the guild, from Elspeth's book.
func _about_my_rank(npc: Npc) -> void:
	GuildRank.look(self)
	var line := 8 if GuildRank.trial() > 0 else 10
	if not Contracts.are_open():
		_show_dialogue(npc.display_name(), str(npc.def.title), ["Your name isn't in my book yet. The guild master writes it in, over there on the carpet. Then come back to me."], [["Farewell", close_dialogue]], npc.portrait())
		return
	var words: String = GameData.load_json("res://data/npcs/guild_desk.json").elspeth[line - 1]
	_show_dialogue(npc.display_name(), str(npc.def.title), [{"words": words + "\n\nYou are %s. %s" % [GuildRank.title(), GuildRank.words()], "voice": "val_elspeth_%d" % line}], [["See the quests", open_board], ["Farewell", close_dialogue]], npc.portrait())


## Ravenna's page. She knows only those whose pictures have come (GameParts.guild_there).
func open_hiring() -> void:
	close_dialogue()
	if not GuildArt.is_there():
		_show_dialogue("Ravenna Pryce", "Recruiting", ["They are still putting their boots on. Give them a minute, then ask me again."], [["Step back", close_dialogue]])
		return
	_hiring.open()
	AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


func close_hiring() -> void:
	_hiring.visible = false
	_hiring.farewell()
	AudioManager.play_sfx(&"ui_back")
	_set_paused()


func _take_from_board(id: StringName) -> void:
	AudioManager.play_npc_line("val_elspeth_4")
	QuestManager.start(id)
	AudioManager.play_sfx(&"quest_accept")
	_guild.rebuild()


## A room at the Gilded Goose.
func open_inn() -> void:
	var can := InventoryManager.gold >= Shop.BED
	_show_dialogue("A room at the Goose", "", ["There is a room over the kitchen. It smells of soup, and the pillow has only one feather in it, but it is warm. A night costs %d gold. You will wake at six, fully healed." % Shop.BED + ("" if can else "\n\nYou carry only %d." % InventoryManager.gold)],
		[["Sleep here", _rest_at_inn], ["Not now", close_dialogue]] if can else [["Another time", close_dialogue]])


func _rest_at_inn() -> void:
	if InventoryManager.spend_gold(Shop.BED):
		AchievementManager.note("inn")
		_rest()


# --- the hero's own house (OwnHouse) ----------------------------------------------
func _afford(what: String, words: String, yes: String) -> Array:
	var can := InventoryManager.gold >= OwnHouse.price()
	return [words + " %s costs %d gold.%s" % [what, OwnHouse.price(), "" if can else " You have %d." % InventoryManager.gold], [yes, _build_house] if can else []]


func open_sale() -> void:
	var offer := _afford("It", "The board shows a house and a key. The roof leaks, the windows are broken, and the last to live here was an owl. But the walls are good, there is a chest for everything you carry, and a bed that costs nothing.", "Buy the house")
	_show_dialogue("A house for sale", "", [offer[0]], ([offer[1]] if offer[1] else []) + [["Not now", close_dialogue]])


## Bought, or made better.
func _build_house() -> void:
	close_dialogue()
	if not OwnHouse.build():
		return
	AudioManager.play_sfx(&"coin" if OwnHouse.stage() == 1 else &"anvil")
	await world.rebuild_house()
	show_area(["Your own house", "The house is repaired", "A fine house"][OwnHouse.stage() - 1],
		["The key turns. It is yours: go in.", "New windows, a fire, a good bed and a desk.", "And a shelf for what your enemies left behind."][OwnHouse.stage() - 1])
	autosave.due = true


func open_desk() -> void:
	var words := "The table wobbles, but it will do." if OwnHouse.stage() == 1 else "Books, a candle, and nobody who wants anything. Here one can think."
	var buttons := [["Skill presets", _desk_presets], ["Get up", close_dialogue]]
	if OwnHouse.price() > 0:
		var offer := _afford(["Repairing it", "Making a fine house of it"][OwnHouse.stage() - 1], words + [
			" On it lie the plans of a builder: a tight roof, windows with glass in them, a fire, a good bed and a real desk.",
			" The builder has left new plans: carved beams, coloured glass, a floor of stone, and a shelf for your trophies."][OwnHouse.stage() - 1], "Repair the house" if OwnHouse.stage() == 1 else "Make it fine")
		words = offer[0]
		if offer[1]:
			buttons.push_front(offer[1])
	_show_dialogue("Your desk" if OwnHouse.stage() > 1 else "Your table", "", [words], buttons)


func _desk_presets() -> void:
	close_dialogue()
	toggle_character()


func open_own_bed() -> void:
	_show_dialogue("Your bed", "", ["Sleep until morning? You will wake at six, fully healed." + (" After a night in a bed like this you learn faster: 15%% more experience for %d minutes." % int(OwnHouse.RESTED / 60.0) if OwnHouse.stage() > 1 else " It is hard, and it is yours.")],
		[["Sleep", _rest_at_home], ["Not now", close_dialogue]])


func _rest_at_home() -> void:
	OwnHouse.slept()
	_rest()


func open_trophies() -> void:
	var beaten := OwnHouse.trophies()
	var left := OwnHouse.TROPHIES.size() - beaten.size()
	var words := "The shelf is empty. There is room on it for what the great ones leave behind when you beat them."
	if not beaten.is_empty():
		words = "What is left of %s.%s" % [", ".join(beaten.map(func(who: String) -> String: return str(GameData.enemy(who).get("name", who.capitalize())))), " There is room for %d more." % left if left > 0 else " The shelf is full. Nobody else in the kingdom has one like it."]
	_show_dialogue("Your trophies", "", [words], [["Step back", close_dialogue]])


func _rest() -> void:
	close_dialogue()
	await SceneManager.fade_out(0.4)
	world.rest()
	await SceneManager.fade_in(0.6)
	show_area("Day %d" % TimeManager.day, "You wake at dawn, rested. The village gates are open.")


# --- quests and map -------------------------------------------------------------
func toggle_journal() -> void:
	if _journal.visible:
		_journal.visible = false
		AudioManager.play_sfx(&"ui_back")
	else:
		_journal.open()
		AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


func toggle_map() -> void:
	if _map.visible:
		_map.visible = false
		AudioManager.play_sfx(&"ui_back")
	else:
		_map.open()
		AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


## Where the portal the hero stands at leads.
func open_portal(from: String) -> void:
	if Portal.awake().any(func(id: String) -> bool: return Portal.places()[id].map == "kingdom"):
		GameParts.fetch_kingdom()
	_portals.open(from)
	AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


func close_portal() -> void:
	_portals.visible = false
	AudioManager.play_sfx(&"ui_back")
	_set_paused()


## At the end of the road: to the other map, or not. Anyone may go.
func ask_to_travel(to: String) -> void:
	var go := func() -> void:
		close_dialogue()
		world.travel(to)
	if to == "kingdom":
		var level := int(GameManager.character.get("level", 1))
		var warn := "" if level >= 30 else "\nThe land beyond is meant for level 30 and up. You are level %d. You can come back at any time." % level
		narrate("The King's Border", [{"title": "The Road to Valedorn", "text": "Beyond these towers the king's road goes on to Valedorn, the city of the crown, and to the five lands around it. The gates are open to everyone." + warn}], [["Go to Valedorn", go], ["Turn back", close_dialogue]])
	else:
		narrate("The King's Border", [{"title": "The Road to Ashbrook", "text": "The road leads back through the watchtowers to Greenfield and home to Ashbrook."}], [["Go to Greenfield", go], ["Stay here", close_dialogue]])


## Clickable shortcuts in a column under the character panel, each with its key.
func _build_menu_buttons() -> void:
	_buttons = BoxContainer.new()
	_buttons.add_theme_constant_override("separation", 4)
	_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_buttons)
	for entry in [["fold", &"", "Fold", fold_buttons], ["bag", &"inventory", "Bag", toggle_bag], ["character", &"character", "Character", toggle_character],
			["skills", &"skills", "Skills", toggle_character.bind(1)], ["map", &"world_map", "Map", toggle_map],
			["journal", &"journal", "Quests", toggle_journal], ["menu", &"pause", "Menu", toggle_menu]]:
		var b := Button.new()
		b.name = str(entry[2])
		if entry[0] != "fold":
			b.tooltip_text = "%s (%s)" % ["Settings" if entry[0] == "menu" else entry[2], _key(entry[1])]
		b.custom_minimum_size = MENU_SLOT
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.2, 0.17, 0.13, 0.96) if state != "normal" else Color(Palette.OBSIDIAN_DEEP, 0.9)
			box.border_color = Palette.GOLD if state != "normal" else Color(Palette.ASHEN, 0.9)
			box.set_border_width_all(1)
			box.set_corner_radius_all(5)
			var painted := Art.frame("skill_slot", 8.0, 4.0)
			if painted != null and state != "normal":
				painted.modulate_color = Color(1.45, 1.3, 1.0)
			b.add_theme_stylebox_override(state, painted if painted != null else box)
		_slot_face(b, Art.ui("hud/%s.png" % entry[0]), entry[1], MENU_SLOT.x / SLOT.x)
		b.pressed.connect(_on_menu_button.bind(entry[3]))
		_buttons.add_child(b)
	_place_buttons()


## In a column under the character panel, or for fingers in a row beside it:
## there the left side belongs to the joystick.
func _place_buttons() -> void:
	_show_fold()
	var under := _status_panel.position + Vector2(0, _status_panel.size.y + 8)
	_buttons.vertical = not InputManager.touch
	_buttons.position = _status_panel.position + Vector2(_status_panel.size.x + 10, 0) if InputManager.touch else under
	if _inside:
		_buttons.position = _status_panel.position
	place_companions()
	_buttons.add_theme_constant_override("separation", 6 if InputManager.touch else 4)


## The hired ones stand in the lower left corner, or for fingers under the character
## panel, where no thumb rests. The small notes make room for them.
func place_companions() -> void:
	if _mates == null or _toasts == null:
		return
	var tall := _mates.get_combined_minimum_size().y if _mates.any() else 0.0
	if InputManager.touch:
		var y := _buttons.position.y + TOUCH_MENU_SLOT.y + 8 if _inside else _status_panel.position.y + _status_panel.size.y + 6
		_mates.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_mates.position = Vector2(_status_panel.position.x, y)
		_toasts.offset_top = y + (tall + 6 if tall > 0.0 else 2.0)
	else:
		_mates.anchor_top = 1.0
		_mates.anchor_bottom = 1.0
		_mates.offset_left = 16
		_mates.offset_top = -tall - 14
		_mates.offset_bottom = -14
		_toasts.offset_bottom = -20 - (tall + 6 if tall > 0.0 else 0.0)


## Hides the row of buttons, or brings it back. The first one, with the arrow, stays;
## the keys go on working. The settings remember it.
func fold_buttons() -> void:
	SettingsManager.set_value("game", "buttons_folded", not SettingsManager.get_value("game", "buttons_folded"))
	AudioManager.play_sfx(&"ui_confirm")
	_place_buttons()


## The arrow points where the buttons will go.
func _show_fold() -> void:
	if _buttons.get_child_count() == 0:
		return
	var folded: bool = SettingsManager.get_value("game", "buttons_folded")
	for b: Button in _buttons.get_children().slice(1):
		b.visible = not folded
	var fold: Button = _buttons.get_child(0)
	fold.tooltip_text = "Show the buttons" if folded else "Hide the buttons"
	var arrow: TextureRect = fold.get_child(0)
	arrow.position = (fold.custom_minimum_size - arrow.size) / 2.0  # no key under it
	arrow.pivot_offset = arrow.size / 2.0
	arrow.rotation = (0.0 if InputManager.touch else PI / 2.0) + (PI if folded else 0.0)
	_buttons.reset_size()


## Changes between fingers and keys.
func _fit_touch() -> void:
	var fingers := InputManager.touch
	_skillbar.visible = not fingers and playing != "game"
	for b: Button in _buttons.get_children():
		b.custom_minimum_size = TOUCH_MENU_SLOT if fingers else MENU_SLOT
		b.size = b.custom_minimum_size
		var icon: TextureRect = b.get_child(0)
		var key: Label = b.get_child(1)
		key.visible = not fingers
		var k := MENU_SLOT.x / SLOT.x
		icon.size = Vector2.ONE * (TOUCH_MENU_ICON if fingers else SLOT_ICON * k)
		icon.position = (TOUCH_MENU_SLOT - icon.size) / 2.0 if fingers else Vector2((SLOT.x - SLOT_ICON) / 2.0, SLOT_ICON_TOP) * k
	_place_buttons()
	# news sits where no thumb rests, and clear of the row of buttons
	_toasts.offset_left = 20 if fingers else 74
	_toasts.anchor_top = 0.0 if fingers else 1.0
	_toasts.anchor_bottom = _toasts.anchor_top
	_toasts.offset_top = _status_panel.position.y + _status_panel.size.y + 8 if fingers else -200.0
	_toasts.offset_bottom = 356 if fingers else -20
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN if fingers else BoxContainer.ALIGNMENT_END
	_boss_box.offset_top = 86 if fingers else 18
	place_companions()
	_refresh_tracker()
	_refresh_status()


## Is a finger at `at` on one of the menu buttons?
func has_button_at(at: Vector2) -> bool:
	return _buttons.visible and _buttons.get_children().any(func(b: Button) -> bool: return b.visible and b.get_global_rect().grow(4.0).has_point(at))


## Whether an on-screen button can be used, and how much of its wait is left (0 to 1).
func slot_state(on: String) -> Dictionary:
	var p: Player = world.player
	match on:
		"attack":
			return {"usable": true, "left": 0.0}  # held down it simply goes on
		"dodge":
			return {"usable": true, "left": clampf(p.cooldown_left("dodge") / Player.DODGE_COOLDOWN, 0.0, 1.0)}
		"potion":
			return {"usable": _has_drink(), "left": 0.0}
		"use", "turn":
			return {"usable": true, "left": 0.0}
	var a := p.ability(int(on.trim_prefix("skill_")))
	return {"usable": p.mp() >= p.cost_of(a), "left": clampf(p.cooldown_left(a.id) / maxf(0.01, Progression.ability_cooldown(a)), 0.0, 1.0)}


func _has_drink() -> bool:
	return InventoryManager.count(&"bread") > 0 or Player.POTIONS.any(func(f: Variant) -> bool: return InventoryManager.count(StringName(f)) > 0)


func _on_menu_button(action: Callable) -> void:
	if not is_modal() and world.player.is_alive() and not SceneManager.is_dark():
		action.call()


# --- pause menu -----------------------------------------------------------------
func _build_menu() -> void:
	_menu = CenterContainer.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	_root.add_child(_menu)
	var panel := PanelContainer.new()
	panel.theme = UITheme.oak()
	_menu.add_child(panel)
	UIBuild.fit_screen(panel)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 10)
	panel.add_child(_menu_box)


## Which key to press, for the end of a sentence. Fingers have no keys.
func _press(action: StringName, words := " (%s)") -> String:
	return "" if InputManager.touch else words % InputManager.binding_label(action)


## The phone went to another app, or was turned upright. Phones close pages that
## are not looked at, so the game is saved as well as paused.
func _step_away() -> void:
	if not InputManager.touch or not world.player.is_alive() or SceneManager.is_dark():
		return
	var to: int = own_slot()
	var kept: bool = to > 0 and world.save_to(to)
	if not is_modal():
		toggle_menu()
		_saved = kept
		_show_menu_page("Saved to slot %d." % to if kept else "")


## This game's own slot, or the first empty one; 0 if there is neither.
func own_slot() -> int:
	if GameManager.slot > 0:
		return GameManager.slot
	for entry in SaveManager.list_slots():
		if not entry.exists:
			return entry.slot
	return 0


func toggle_menu() -> void:
	if _menu.visible:
		_menu.visible = false
		AudioManager.play_sfx(&"ui_back")
	else:
		_saved = false
		_show_menu_page()
		_menu.visible = true
		AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


func _clear_menu() -> void:
	_settings_open = false
	for c in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()


func _show_menu_page(status := "") -> void:
	_clear_menu()
	var head := HBoxContainer.new()
	var title := UIBuild.label("Paused", &"HeadingLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UIBuild.close_button(toggle_menu))
	_menu_box.add_child(head)
	var first: Button = null
	for entry in [["Resume", toggle_menu], ["Save Game", _show_save_page], ["Settings", _show_settings_page], ["Change Path", _other_path] if TestHero.on() else ["Tutorial", _again], ["Main Menu", _show_leave_page.bind(_to_main_menu)], ["Exit Game", _show_leave_page.bind(GameManager.quit_game)]]:
		var b := UIBuild.button(entry[0], 210, first == null)
		b.custom_minimum_size.y = 42
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		AudioManager.wire_button(b, &"ui_back" if entry[0] == "Resume" else &"ui_confirm")
		b.pressed.connect(entry[1])
		_menu_box.add_child(b)
		if first == null:
			first = b
	var music := HBoxContainer.new()
	music.alignment = BoxContainer.ALIGNMENT_CENTER
	music.add_theme_constant_override("separation", 12)
	music.add_child(UIBuild.label("Music", &"MutedLabel"))
	music.add_child(UIBuild.theme_picker(142, 40))
	_menu_box.add_child(music)
	if status != "":
		var news := UIBuild.label(status, &"GoldLabel")
		news.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_menu_box.add_child(news)
	var k := func(action: StringName) -> String: return InputManager.binding_label(action)
	var keys := _small("%s%s%s%s move  ·  Left mouse attack  ·  %s %s %s skills  ·  %s dodge  ·  %s interact  ·  %s potion" % [&"move_up", &"move_left", &"move_down", &"move_right",
		&"skill_1", &"skill_2", &"skill_3", &"dodge", &"interact", &"quick_heal"].map(k))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if InputManager.touch:
		keys.text = "Left thumb walks  ·  Hold the light to attack  ·  Pull a skill to aim it"
	_menu_box.add_child(keys)
	first.grab_focus()


func _again() -> void:
	toggle_menu()
	start_tutorial()


func _other_path() -> void:
	toggle_menu()
	ask_test_path()


## Only on the test link: which grown mage to be. See test_hero.gd.
func ask_test_path() -> void:
	var take := func(path: String) -> void:
		TestHero.take_path(path)
		world.player.refresh_gear()
		_refresh_skillbar()
		close_dialogue()
		_news.clear()
		show_area("Level %d %s" % [Progression.level(), Progression.specialization().name], "The bag holds every item.", "level")
	narrate("Test Hero", [{"title": "Which Mage Will You Be?", "text": "Level %d, with every skill of the path, every item and plenty of gold.\nYou can change it at any time: pause menu, Change Path." % Progression.level()}],
			[["Archmage", take.bind("archmage")], ["Necromancer", take.bind("necromancer")]])


func _show_settings_page() -> void:
	_clear_menu()
	var head := HBoxContainer.new()
	var title := UIBuild.label("Settings", &"HeadingLabel")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UIBuild.close_button(toggle_menu))
	_menu_box.add_child(head)
	var tabs := SettingsTabs.new()
	tabs.custom_minimum_size = Vector2(640, 350)
	_menu_box.add_child(tabs)
	var back := UIBuild.footer(_menu_box)
	AudioManager.wire_button(back, &"ui_back")
	back.pressed.connect(_show_menu_page)
	_settings_open = true


## Before the title screen or the way out: what was not saved would be lost.
func _show_leave_page(leave: Callable) -> void:
	if _saved:
		leave.call()
		return
	_clear_menu()
	_menu_box.add_child(UIBuild.label("Leave the game?", &"HeadingLabel"))
	_menu_box.add_child(UIBuild.label("What you did since you last saved is lost if you leave without saving.", &"MutedLabel"))
	var first: Button = null
	for entry in [["Save and leave", _save_and.bind(leave)], ["Leave without saving", leave], ["Back", _show_menu_page]]:
		var b := UIBuild.button(entry[0], 260, first == null)
		b.custom_minimum_size.y = 42
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		AudioManager.wire_button(b, &"ui_back" if entry[0] == "Back" else &"ui_confirm")
		b.pressed.connect(entry[1])
		_menu_box.add_child(b)
		if first == null:
			first = b
	first.grab_focus()


## Saves to this game's own slot, or the first empty one. If there is neither,
## the player says which game to replace.
func _save_and(leave: Callable) -> void:
	var to: int = own_slot()
	if to == 0:
		_show_save_page(leave)
	elif world.save_to(to):
		leave.call()
	else:
		_show_menu_page("Could not save to slot %d." % to)


func _show_save_page(leave := Callable()) -> void:
	_clear_menu()
	_menu_box.add_child(UIBuild.label("Save Game", &"HeadingLabel"))
	_menu_box.add_child(UIBuild.label("Choose a slot. Saving over a slot replaces what was there. From then on the game also saves itself there.", &"MutedLabel", true))
	var first: Button = null
	for entry in SaveManager.list_slots():
		var b := UIBuild.button(UIBuild.save_slot_text(entry), 600)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		AudioManager.wire_button(b)
		b.pressed.connect(save_to.bind(entry.slot, leave))
		_menu_box.add_child(b)
		if first == null:
			first = b
	var back := UIBuild.button("Back", 600)
	AudioManager.wire_button(back, &"ui_back")
	back.pressed.connect(_show_menu_page)
	_menu_box.add_child(back)
	first.grab_focus()


func save_to(slot: int, leave := Callable()) -> void:
	var ok: bool = world.save_to(slot)
	_saved = ok
	if ok and leave.is_valid():
		leave.call()
		return
	_show_menu_page("Saved to slot %d." % slot if ok else "Could not save to slot %d." % slot)


func _to_main_menu() -> void:
	get_tree().paused = false
	SceneManager.change_scene(SceneManager.MAIN_MENU)


# --- defeat ---------------------------------------------------------------------
func _build_death() -> void:
	_death = ColorRect.new()
	_death.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death.color = Color(0.12, 0.02, 0.02, 0.0)
	_death.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death.visible = false
	_root.add_child(_death)
	_death_text = UIBuild.label("You have fallen", &"TitleLabel")
	_death_text.set_anchors_preset(Control.PRESET_CENTER)
	_death_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_text.offset_left = -400
	_death_text.offset_right = 400
	_death_text.offset_top = 10
	_death.add_child(_death_text)
	var emblem := UIBuild.icon("ui/death_emblem", 180)
	emblem.set_anchors_preset(Control.PRESET_CENTER)
	emblem.offset_left = -90
	emblem.offset_right = 90
	emblem.offset_top = -175
	emblem.offset_bottom = 5
	_death.add_child(emblem)


func show_death() -> void:
	_death.visible = true
	_death.color.a = 0.0
	create_tween().tween_property(_death, "color:a", 0.7, 1.2)


func hide_death(gold_lost: int) -> void:
	create_tween().tween_property(_death, "color:a", 0.0, 0.8).finished.connect(func() -> void: _death.visible = false)
	show_area("You wake at home", "Bruised, but alive.%s" % ("  ·  You lost %d gold." % gold_lost if gold_lost > 0 else ""))
	_refresh_status()


# --- boss --------------------------------------------------------------------------
func _build_boss_bar() -> void:
	_boss_box = VBoxContainer.new()
	_boss_box.anchor_left = 0.5
	_boss_box.anchor_right = 0.5
	_boss_box.offset_left = -200
	_boss_box.offset_right = 200
	_boss_box.offset_top = 18
	_boss_box.visible = false
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_name = _outlined("", Palette.GOLD)
	var name := _boss_name
	name.add_theme_font_size_override("font_size", 18)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(name)
	_boss_bar = _bar(Color("a8433c"), 400, 14)
	_boss_box.add_child(_boss_bar)
	if Art.codex("ui/boss_bar_frame.png") != null:
		var rim := _picture(Art.codex("ui/boss_bar_frame.png"), 0)
		rim.stretch_mode = TextureRect.STRETCH_SCALE
		rim.position = Vector2(-22, -13)
		rim.size = Vector2(444, 40)
		_boss_bar.add_child(rim)
	var painted := Art.codex("portraits/ancient_forest_beast.png")
	if painted != null:
		var face := TextureRect.new()
		_boss_face = face
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.position = Vector2(-96, -14)
		face.size = Vector2(62, 62)
		_boss_bar.add_child(face)
		if Art.codex("ui/boss_portrait_frame.png") != null:
			var ring := _picture(Art.codex("ui/boss_portrait_frame.png"), 0)
			ring.position = Vector2(-105, -23)
			ring.size = Vector2(80, 80)
			_boss_bar.add_child(ring)
	_root.add_child(_boss_box)
	_caption = Announcement.note("", Palette.BONE, "alarm", 640.0)
	_caption.visible = false
	_root.add_child(_caption)


## What a boss is saying, under its health bar.
func caption(words: String, seconds: float) -> void:
	var at := _caption.get_index()
	_caption.free()
	_caption = Announcement.note("\"%s\"" % words, Palette.BONE, "alarm", 620.0, 18)
	_caption.get_child(0).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var under := 128.0 + _news_drop()
	if is_instance_valid(_said):
		under = maxf(under, _said.position.y + _said.size.y + 6.0)
	_caption.position = Vector2(roundf((_root.size.x - _caption.size.x) / 2.0), under)
	_root.add_child(_caption)
	_root.move_child(_caption, at)
	_caption.visible = true
	_caption_for = seconds


func _refresh_boss() -> void:
	var boss: Boss = null
	for b: Boss in get_tree().get_nodes_in_group("boss"):
		if b.engaged and b.is_alive():
			boss = b
	_boss_box.visible = boss != null
	if _boss_box.visible:
		_boss_name.text = boss.data.title
		if _boss_face != null:
			var face: String = boss.data.portrait
			_boss_face.texture = load("res://assets/foes/faces/%s.png" % face.trim_prefix("foe_")) if face.begins_with("foe_") else Art.codex("portraits/%s.png" % face)
		_boss_bar.max_value = boss.max_hp
		_boss_bar.value = boss.hp


# --- character screen -----------------------------------------------------------
func toggle_character(tab := 0) -> void:
	if _character.visible:
		_character.visible = false
		AudioManager.play_sfx(&"ui_back")
	else:
		_character.open(tab)
		AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


# --- input ------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if not world.player.is_alive() or SceneManager.is_dark():
		return  # nothing to open until they are back on their feet
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _bag.visible:
			toggle_bag()
		elif _shop.visible:
			close_shop()
		elif _portals.visible:
			close_portal()
		elif _contest.visible:
			close_contest()
		elif _guild.visible:
			close_board()
		elif _character.visible:
			toggle_character()
		elif _journal.visible:
			toggle_journal()
		elif _map.visible:
			toggle_map()
		elif _dialogue.visible:
			close_dialogue()
		elif _menu.visible and _settings_open:
			AudioManager.play_sfx(&"ui_back")
			_show_menu_page()
		elif world.contest != null and not _menu.visible:
			world.contest.stop()
		else:
			toggle_menu()
	elif _dialogue.visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		if _dialogue.finish_words():
			get_viewport().set_input_as_handled()
		elif _dlg_pages.size() > 0:
			get_viewport().set_input_as_handled()
			_next_page()
		elif event.is_action_pressed("interact") and _dlg_buttons.size() == 1:
			get_viewport().set_input_as_handled()  # nothing to choose: the same key does it
			if _dlg_buttons[0].size() < 3:  # but nobody starts a fight by leafing through
				_dlg_buttons[0][1].call()
	elif _menu.visible or _shop.visible or _portals.visible or _contest.visible or _guild.visible or _hiring.visible:
		return
	elif event.is_action_pressed("inventory") and not _dialogue.visible and not _journal.visible and not _map.visible and not _character.visible:
		get_viewport().set_input_as_handled()
		toggle_bag()
	elif _bag.visible:
		return
	elif (event.is_action_pressed("character") or event.is_action_pressed("skills")) and not _dialogue.visible and not _journal.visible and not _map.visible:
		get_viewport().set_input_as_handled()
		toggle_character(1 if event.is_action_pressed("skills") else 0)
	elif _character.visible:
		return
	elif event.is_action_pressed("journal") and not _dialogue.visible and not _map.visible:
		get_viewport().set_input_as_handled()
		toggle_journal()
	elif event.is_action_pressed("walk_to_quest") and not is_modal():
		get_viewport().set_input_as_handled()
		walk_to_quest()
	elif event.is_action_pressed("world_map") and not _dialogue.visible and not _journal.visible:
		get_viewport().set_input_as_handled()
		toggle_map()
