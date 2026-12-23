class_name GameHud
extends CanvasLayer
## The gameplay HUD (GDD section 48) and the in-game windows:
##   always    status (HP, MP, EXP, level, gold), minimap with time and area,
##             quest tracker, skill bar, interaction prompt, toasts
##   windows   dialogue (with portraits), quest journal (J), world map (M),
##             pause menu (Esc) with saving, rest, defeat
## Windows pause the world while they are open.

const MINIMAP := "res://assets/environments/greenfield/minimap.png"
const MINI_SCALE := 8.0  # world px per minimap px
const MINI_ZOOM := 2.0   # minimap px drawn per screen px in the corner
const MINI_SIZE := Vector2(232, 164)
const HP_COLOR := Color("b5534a")
const MP_COLOR := Color("4f6fa8")
const EXP_COLOR := Color("c5a36a")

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
var _mini_tex: Texture2D
var _tracker: VBoxContainer
var _character: CharacterPanel
var _bag: BagWindow
var _boss_box: VBoxContainer
var _boss_bar: ProgressBar
var _shop: ShopWindow
var _advanced_slot: Control
var _level_hint: Label
var _slots: Array = []  # [panel, icon, shade, key label, ability index or -1/-2/-3]
var _prompt: Label
var _toasts: VBoxContainer
var _banner: Label
var _banner_sub: Label
var _dialogue: PanelContainer
var _dlg_portrait: CharacterView
var _dlg_name: Label
var _dlg_title: Label
var _dlg_text: Label
var _dlg_buttons: HBoxContainer
var _dlg_pages: Array = []
var _dlg_final: Callable
var _journal: CenterContainer
var _journal_box: VBoxContainer
var _map: CenterContainer
var _map_view: Control
var _menu: CenterContainer
var _menu_box: VBoxContainer
var _death: ColorRect
var _death_text: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mini_tex = load(MINIMAP)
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
	_build_journal()
	_build_map()
	_build_menu()
	_character = CharacterPanel.new()
	_character.world = world
	_character.visible = false
	_character.changed.connect(_refresh_status)
	_root.add_child(_character)
	_bag = BagWindow.new()
	_shop = ShopWindow.new()
	for w in [_bag, _shop]:
		w.world = world
		w.visible = false
		w.changed.connect(_refresh_status)
		_root.add_child(w)
	_build_boss_bar()
	_build_death()
	InventoryManager.item_changed.connect(func(_i, _n): _refresh_tracker())
	var p: Player = world.player
	p.hp_changed.connect(func(_a, _b): _refresh_status())
	p.mp_changed.connect(func(_a, _b): _refresh_status())
	GameManager.exp_gained.connect(func(_a): _refresh_status())
	GameManager.leveled_up.connect(_on_level_up)
	InventoryManager.gold_changed.connect(func(_g): _refresh_status())
	QuestManager.quest_progressed.connect(_on_quest_progressed)
	QuestManager.quest_started.connect(func(_q): _refresh_tracker())
	QuestManager.quest_completed.connect(func(_q): _refresh_tracker())
	TimeManager.time_changed.connect(func(_d, _m): _refresh_clock())
	_refresh_status()
	_refresh_tracker()
	_refresh_clock()


func is_modal() -> bool:
	return _dialogue.visible or _journal.visible or _map.visible or _menu.visible or _character.visible or _bag.visible or _shop.visible


func _set_paused() -> void:
	get_tree().paused = is_modal()


## A compact framed panel for the always-on HUD.
func _panel(min_size := Vector2.ZERO, alpha := 0.82, pad := Vector2(12, 8)) -> PanelContainer:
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
	p.add_theme_stylebox_override("panel", box)
	return p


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
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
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
	var panel := _panel(Vector2(318, 0))
	panel.position = Vector2(16, 14)
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/icons/class/%s.png" % ch.get("class", "warrior"))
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
		var name := _small(r[0], Palette.MUTED_TEXT, 12)
		name.custom_minimum_size.x = 30
		row.add_child(name)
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
	_gold_text = _small("", Palette.GOLD, 13)
	box.add_child(_gold_text)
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
	_gold_text.text = "Gold  %d" % InventoryManager.gold
	var waiting: bool = Progression.attribute_points() > 0 or Progression.skill_points() > 0 or Progression.can_specialize()
	_level_hint.text = "Points to spend  ·  press C" if waiting else ""


# --- minimap ------------------------------------------------------------------
func _build_minimap() -> void:
	var panel := _panel()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -MINI_SIZE.x - 40
	panel.offset_right = -16
	panel.offset_top = 14
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	_area_label = UIBuild.label("", &"GoldLabel")
	_area_label.add_theme_font_size_override("font_size", 16)
	_area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_area_label)
	_minimap = Control.new()
	_minimap.custom_minimum_size = MINI_SIZE
	_minimap.clip_contents = true
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.draw.connect(_draw_minimap.bind(_minimap, true))
	box.add_child(_minimap)
	_clock = _small("", Palette.BONE, 13)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_clock)


func _refresh_clock() -> void:
	_clock.text = "Day %d  ·  %s  ·  %s" % [TimeManager.day, TimeManager.time_string(), TimeManager.period_name()]


## Draws the map around the player (corner) or the whole map (M).
func _draw_minimap(c: Control, local: bool) -> void:
	var p: Vector2 = world.player.position
	var scale := MINI_ZOOM if local else minf(c.size.x / _mini_tex.get_width(), c.size.y / _mini_tex.get_height())
	var origin := Vector2.ZERO
	if local:
		origin = c.size / 2.0 - p / MINI_SCALE * scale
	else:
		origin = (c.size - Vector2(_mini_tex.get_size()) * scale) / 2.0
	var to_screen := func(world_pos: Vector2) -> Vector2: return origin + world_pos / MINI_SCALE * scale
	c.draw_texture_rect(_mini_tex, Rect2(origin, Vector2(_mini_tex.get_size()) * scale), false)
	var font := ThemeDB.fallback_font
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and (not local or e.position.distance_to(p) < 700):
			c.draw_rect(Rect2(to_screen.call(e.position) - Vector2(1.5, 1.5), Vector2(3, 3)), Color("d0584a"))
	for n in get_tree().get_nodes_in_group("npcs"):
		var m: String = n.marker()
		var at: Vector2 = to_screen.call(n.position)
		c.draw_circle(at, 2.5, Palette.BONE if m == "" else Palette.GOLD)
		if m == "!" or m == "?":
			c.draw_string_outline(font, at + Vector2(-3, -4), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 3, Palette.OBSIDIAN)
			c.draw_string(font, at + Vector2(-3, -4), m, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.GOLD)
	if not local:
		for a in world.map.areas:
			if a.name == "Greenfield Forest":
				continue
			var r := Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3])
			var at: Vector2 = to_screen.call(r.get_center())
			c.draw_string_outline(font, at - Vector2(100, 0), a.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 4, Palette.OBSIDIAN)
			c.draw_string(font, at - Vector2(100, 0), a.name, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Palette.BONE)
	var pp: Vector2 = to_screen.call(p)
	var dir: Vector2 = world.player.aim if world.player.velocity.length() < 5 else world.player.velocity.normalized()
	var tri := PackedVector2Array([pp + dir * 6, pp + dir.orthogonal() * 4 - dir * 3, pp - dir.orthogonal() * 4 - dir * 3])
	c.draw_colored_polygon(tri, Palette.BONE)
	c.draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Palette.OBSIDIAN, 1.0)


# --- quest tracker --------------------------------------------------------------
func _build_tracker() -> void:
	_tracker = VBoxContainer.new()
	_tracker.anchor_left = 1.0
	_tracker.anchor_right = 1.0
	_tracker.offset_left = -MINI_SIZE.x - 40
	_tracker.offset_right = -16
	_tracker.offset_top = 262
	_tracker.add_theme_constant_override("separation", 2)
	_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_tracker)


func _refresh_tracker() -> void:
	for c in _tracker.get_children():
		c.queue_free()
	var ids := QuestManager.tracked()
	if ids.is_empty():
		return
	var head := _small("QUESTS  ·  J", Palette.MUTED_TEXT, 11)
	_tracker.add_child(head)
	for id in ids:
		var def := QuestManager.definition(id)
		var title := _small(str(def.get("name", id)), Palette.GOLD, 15)
		title.add_theme_color_override("font_outline_color", Palette.OBSIDIAN)
		title.add_theme_constant_override("outline_size", 4)
		_tracker.add_child(title)
		if QuestManager.is_ready(id):
			var giver: String = GameData.npc(def.get("giver", "")).get("name", "")
			_tracker.add_child(_outlined("  Return to %s" % giver, Palette.BONE))
			continue
		var counts := QuestManager.progress(id)
		var objs: Array = def.get("objectives", [])
		for i in objs.size():
			var done: bool = i < counts.size() and counts[i] >= int(objs[i].count)
			var n: int = counts[i] if i < counts.size() else 0
			var text: String = "  %s  %d/%d" % [objs[i].label, n, int(objs[i].count)] if int(objs[i].count) > 1 else "  " + objs[i].label
			_tracker.add_child(_outlined(text + ("  (done)" if done else ""), Palette.MUTED_TEXT if done else Palette.BONE))


func _outlined(text: String, color: Color) -> Label:
	var l := _small(text, color, 13)
	l.add_theme_color_override("font_outline_color", Palette.OBSIDIAN)
	l.add_theme_constant_override("outline_size", 4)
	return l


func _on_quest_progressed(id: StringName) -> void:
	_refresh_tracker()
	if QuestManager.is_ready(id):
		var def := QuestManager.definition(id)
		var giver: String = GameData.npc(def.get("giver", "")).get("name", "")
		toast("%s: ready to hand in to %s" % [def.name, giver], Palette.GOLD)
		AudioManager.play_sfx(&"pickup")


# --- skill bar -------------------------------------------------------------------
func _build_skillbar() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -220
	bar.offset_right = 220
	bar.offset_top = -74
	bar.offset_bottom = -14
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 6)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bar)
	var p: Player = world.player
	var cls := p.class_id()
	_add_slot(bar, load("res://assets/ui/icons/class/%s.png" % cls), "LMB", -1)
	for i in 3:
		var a := p.ability(i)
		var tex: Texture2D = load("res://assets/ui/icons/ability/%s.png" % a.get("id", "")) if not a.is_empty() else null
		_add_slot(bar, tex, ["Q", "R", "F"][i], i)
	_advanced_slot = _add_slot(bar, load("res://assets/ui/icons/ability/%s.png" % Progression.advanced_ability().get("id", "whirlwind")), "V", 3)
	_add_slot(bar, load("res://assets/ui/icons/trait/agile.png"), "Space", -2)
	_add_slot(bar, load("res://assets/ui/icons/item/potion.png"), "1", -3)


func _add_slot(bar: HBoxContainer, tex: Texture2D, key: String, index: int) -> Control:
	var panel := _panel(Vector2(52, 52), 0.9, Vector2(6, 6))
	bar.add_child(panel)
	var stack := Control.new()
	stack.custom_minimum_size = Vector2(40, 40)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(stack)
	var icon := TextureRect.new()
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(icon)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.03, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(shade)
	var k := _outlined(key, Palette.BONE)
	k.add_theme_font_size_override("font_size", 11)
	k.position = Vector2(-3, -6)
	stack.add_child(k)
	var extra := _outlined("", Palette.SILVER)
	extra.add_theme_font_size_override("font_size", 11)
	extra.position = Vector2(26, 24)
	stack.add_child(extra)
	_slots.append([panel, icon, shade, extra, index])
	return panel


func _refresh_skillbar() -> void:
	var p: Player = world.player
	for s in _slots:
		var index: int = s[4]
		var left := 0.0
		var total := 1.0
		var label := ""
		var usable := true
		match index:
			-1:
				left = p.cooldown_left("basic")
				total = float(Player.BASIC.get(p.class_id(), Player.BASIC.warrior).cooldown)
			-2:
				left = p.cooldown_left("dodge")
				total = Player.DODGE_COOLDOWN
			-3:
				var n := InventoryManager.count(&"minor_health_potion") + InventoryManager.count(&"health_potion") + InventoryManager.count(&"bread")
				label = str(n)
				usable = n > 0
			_:
				var a := p.ability(index)
				if a.is_empty():
					# the advanced skill, not yet learned
					s[1].modulate = Color(0.25, 0.25, 0.3)
					s[3].text = "Lv%d" % int(Progression.skills().advanced_level)
					continue
				left = p.cooldown_left(a.id)
				total = float(a.cooldown)
				label = str(int(a.cost))
				usable = p.mp() >= int(a.cost)
		var shade: ColorRect = s[2]
		var frac := clampf(left / maxf(0.01, total), 0.0, 1.0)
		shade.position = Vector2(0, 40.0 * (1.0 - frac))
		shade.size = Vector2(40, 40.0 * frac)
		s[1].modulate = Color.WHITE if usable else Color(0.45, 0.45, 0.6)
		s[3].text = label


# --- prompt, toasts, banners ------------------------------------------------------
func _build_feedback() -> void:
	_prompt = _outlined("", Palette.BONE)
	_prompt.add_theme_font_size_override("font_size", 15)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(260, 24)
	_root.add_child(_prompt)
	_toasts = VBoxContainer.new()
	_toasts.anchor_top = 1.0
	_toasts.anchor_bottom = 1.0
	_toasts.offset_left = 18
	_toasts.offset_top = -200
	_toasts.offset_right = 520
	_toasts.offset_bottom = -20
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toasts)
	var hint := _outlined("WASD move · LMB attack · Q R F V skills · Space dodge · E interact · 1 potion · I bag · C character · J journal · M map · Esc menu", Palette.MUTED_TEXT)
	hint.add_theme_font_size_override("font_size", 11)
	hint.anchor_left = 1.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -840
	hint.offset_right = -16
	hint.offset_top = -22
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(hint)
	_banner = UIBuild.label("", &"HeadingLabel")
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.anchor_left = 0.5
	_banner.anchor_right = 0.5
	_banner.offset_left = -400
	_banner.offset_right = 400
	_banner.offset_top = 120
	_banner.add_theme_color_override("font_outline_color", Palette.OBSIDIAN)
	_banner.add_theme_constant_override("outline_size", 8)
	_banner.modulate.a = 0.0
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_banner)
	_banner_sub = _outlined("", Palette.GOLD)
	_banner_sub.add_theme_font_size_override("font_size", 15)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub.anchor_left = 0.5
	_banner_sub.anchor_right = 0.5
	_banner_sub.offset_left = -400
	_banner_sub.offset_right = 400
	_banner_sub.offset_top = 164
	_banner_sub.modulate.a = 0.0
	_root.add_child(_banner_sub)


func toast(text: String, color := Palette.BONE) -> void:
	var l := _outlined(text, color)
	l.add_theme_font_size_override("font_size", 14)
	_toasts.add_child(l)
	while _toasts.get_child_count() > 6:
		var old := _toasts.get_child(0)
		_toasts.remove_child(old)
		old.queue_free()
	var tw := l.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)


func show_area(name: String, sub := "") -> void:
	_banner.text = name
	_banner_sub.text = sub
	for n in [_banner, _banner_sub]:
		var tw: Tween = n.create_tween()
		tw.tween_property(n, "modulate:a", 1.0, 0.4)
		tw.tween_interval(1.8)
		tw.tween_property(n, "modulate:a", 0.0, 0.8)


func _on_level_up(level: int) -> void:
	var news := "You grow stronger. HP and MP restored.  C: spend your points"
	if level == int(Progression.skills().advanced_level):
		news = "New skill: %s. Press V." % Progression.advanced_ability().name
	elif level == int(Progression.skills().specialization_level):
		news = "You may now choose a specialisation. Press C."
	show_area("Level %d" % level, news)
	world.player.say("level_up", "level_up")
	AudioManager.play_sfx(&"level_up")
	Fx.ring(world.fx_layer, world.player.position, true, 3.0, 0.9)
	_refresh_status()


func _process(_delta: float) -> void:
	_area_label.text = world.current_area
	_minimap.queue_redraw()
	if _map.visible:
		_map_view.queue_redraw()
	_refresh_skillbar()
	_refresh_boss()
	var it: Node = world.current_interactable
	if it != null and not is_modal():
		var screen: Vector2 = world.get_viewport().get_canvas_transform() * (it.interact_position() + Vector2(0, 20))
		_prompt.text = "E   %s" % it.interact_prompt()
		_prompt.position = screen - Vector2(130, 12)
		_prompt.visible = true
	else:
		_prompt.visible = false


# --- dialogue -----------------------------------------------------------------
func _build_dialogue() -> void:
	_dialogue = PanelContainer.new()
	_dialogue.anchor_left = 0.5
	_dialogue.anchor_right = 0.5
	_dialogue.anchor_top = 1.0
	_dialogue.anchor_bottom = 1.0
	_dialogue.offset_left = -430
	_dialogue.offset_right = 430
	_dialogue.offset_top = -250
	_dialogue.offset_bottom = -90
	_dialogue.visible = false
	_root.add_child(_dialogue)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_dialogue.add_child(row)
	_dlg_portrait = CharacterView.new()
	_dlg_portrait.kind = CharacterView.Kind.PORTRAIT
	_dlg_portrait.pixel_scale = 1
	_dlg_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_dlg_portrait)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	row.add_child(box)
	var names := HBoxContainer.new()
	names.add_theme_constant_override("separation", 12)
	_dlg_name = UIBuild.label("", &"GoldLabel")
	names.add_child(_dlg_name)
	_dlg_title = UIBuild.label("", &"MutedLabel")
	names.add_child(_dlg_title)
	box.add_child(names)
	_dlg_text = UIBuild.label("", &"", true)
	_dlg_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_dlg_text)
	_dlg_buttons = HBoxContainer.new()
	_dlg_buttons.alignment = BoxContainer.ALIGNMENT_END
	_dlg_buttons.add_theme_constant_override("separation", 10)
	box.add_child(_dlg_buttons)


## Shows pages of text; the last page gets `buttons` ([label, callable] pairs).
func _show_dialogue(speaker: String, title: String, pages: Array, buttons: Array, portrait := {}) -> void:
	_dlg_name.text = speaker
	_dlg_title.text = title
	_dlg_portrait.visible = not portrait.is_empty()
	if not portrait.is_empty():
		_dlg_portrait.show_character(portrait.appearance, portrait.get("class", ""))
	_dlg_pages = pages.duplicate()
	_dlg_final = func() -> void: _set_buttons(buttons)
	_dialogue.visible = true
	_set_paused()
	_next_page()


func _next_page() -> void:
	if _dlg_pages.is_empty():
		close_dialogue()
		return
	_dlg_text.text = _dlg_pages.pop_front()
	if _dlg_pages.is_empty():
		_dlg_final.call()
	else:
		_set_buttons([["Continue", _next_page]])


func _set_buttons(buttons: Array) -> void:
	for c in _dlg_buttons.get_children():
		_dlg_buttons.remove_child(c)
		c.queue_free()
	var first: Button = null
	for b in buttons:
		var btn := UIBuild.button(b[0], 140)
		AudioManager.wire_button(btn)
		btn.pressed.connect(b[1])
		_dlg_buttons.add_child(btn)
		if first == null:
			first = btn
	if first != null:
		first.grab_focus()


func close_dialogue() -> void:
	_dialogue.visible = false
	_set_paused()


func narrate(lines: Array) -> void:
	_show_dialogue("", "", lines, [["Begin", close_dialogue]])


func open_npc(npc: Npc) -> void:
	var portrait := {"appearance": npc.rig_appearance(), "class": str(npc.def.get("class", ""))}
	var title := str(npc.def.get("title", ""))
	for q in npc.quests():
		var id := StringName(q)
		var def := QuestManager.definition(id)
		if QuestManager.is_ready(id):
			_show_dialogue(npc.display_name(), title, def.get("complete", ["Thank you."]),
				[["Hand in quest", _turn_in.bind(id, npc)]] + _service(npc), portrait)
			return
		if QuestManager.is_available(id):
			_show_dialogue(npc.display_name(), title, def.get("offer", []),
				[["Accept", _accept.bind(id)]] + _service(npc) + [["Not now", close_dialogue]], portrait)
			return
		if QuestManager.state(id) == QuestManager.State.ACTIVE:
			_show_dialogue(npc.display_name(), title, [str(def.get("progress", ""))], _service(npc) + [["Farewell", close_dialogue]], portrait)
			return
	var lines: Array = npc.def.get("lines", ["..."])
	_show_dialogue(npc.display_name(), title, [lines[randi() % lines.size()]], _service(npc) + [["Farewell", close_dialogue]], portrait)


## The "trade" button of a shopkeeper or smith.
func _service(npc: Npc) -> Array:
	var kind := str(npc.def.get("service", ""))
	if kind == "":
		return []
	return [["Trade" if kind == "shop" else "Open the forge", open_shop.bind(kind, npc.display_name())]]


func open_shop(kind: String, keeper: String) -> void:
	close_dialogue()
	_shop.open(kind, keeper)
	AudioManager.play_sfx(&"shop_bell" if kind == "shop" else &"anvil")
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


func _accept(id: StringName) -> void:
	QuestManager.start(id)
	AudioManager.play_sfx(&"quest_accept")
	close_dialogue()
	show_area(str(QuestManager.definition(id).name), "New quest  ·  press J for details")


func _turn_in(id: StringName, npc: Npc) -> void:
	var r := QuestManager.turn_in(id)
	if r.is_empty():
		close_dialogue()
		return
	AudioManager.play_sfx(&"quest_complete")
	var parts := ["+%d EXP" % r.exp, "+%d gold" % r.gold]
	for item_id in r.get("items", {}):
		parts.append("%s x%d" % [GameData.item_name(item_id), int(r.items[item_id])])
	var def := QuestManager.definition(id)
	_show_dialogue(npc.display_name(), str(npc.def.get("title", "")),
		["Quest complete: %s\n%s" % [def.name, "   ".join(parts)]], [["Farewell", close_dialogue]],
		{"appearance": npc.rig_appearance(), "class": str(npc.def.get("class", ""))})
	_refresh_status()
	_refresh_tracker()


func open_rest() -> void:
	_show_dialogue("Home", "", ["The cottage is warm and smells of bread. Rest until morning? You will wake fully healed."],
		[["Rest", _rest], ["Not now", close_dialogue]])


func _rest() -> void:
	close_dialogue()
	await SceneManager.fade_out(0.4)
	world.rest()
	await SceneManager.fade_in(0.6)
	toast("You wake at dawn, rested. Day %d." % TimeManager.day, Palette.GOLD)


# --- journal ------------------------------------------------------------------
func _build_journal() -> void:
	_journal = CenterContainer.new()
	_journal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_journal.visible = false
	_root.add_child(_journal)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 520)
	_journal.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(740, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_journal_box = VBoxContainer.new()
	_journal_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journal_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_journal_box)


func toggle_journal() -> void:
	if _journal.visible:
		_journal.visible = false
		_set_paused()
		return
	for c in _journal_box.get_children():
		c.queue_free()
	_journal_box.add_child(UIBuild.label("Quest Journal", &"HeadingLabel"))
	var active := QuestManager.ids_in_state(QuestManager.State.ACTIVE)
	_journal_box.add_child(UIBuild.label("Active", &"GoldLabel"))
	if active.is_empty():
		_journal_box.add_child(UIBuild.label("No active quests. Look for a gold ! over someone's head.", &"MutedLabel", true))
	for id in active:
		var def := QuestManager.definition(id)
		var giver: String = GameData.npc(def.get("giver", "")).get("name", "")
		_journal_box.add_child(UIBuild.label("%s   ·   %s, from %s" % [def.name, def.get("category", ""), giver], &""))
		_journal_box.add_child(UIBuild.label(str(def.get("summary", "")), &"MutedLabel", true))
		var counts := QuestManager.progress(id)
		var objs: Array = def.get("objectives", [])
		for i in objs.size():
			var n: int = counts[i] if i < counts.size() else 0
			var done: bool = n >= int(objs[i].count)
			_journal_box.add_child(UIBuild.label("    %s %s  %d / %d" % ["[done]" if done else "-", objs[i].label, n, int(objs[i].count)], &"MutedLabel" if done else &""))
		var r: Dictionary = def.get("rewards", {})
		var rew := ["%d EXP" % int(r.get("exp", 0)), "%d gold" % int(r.get("gold", 0))]
		for item_id in r.get("items", {}):
			rew.append(GameData.item_name(item_id))
		_journal_box.add_child(UIBuild.label("    Rewards: " + ", ".join(rew), &"MutedLabel"))
		if QuestManager.is_ready(id):
			_journal_box.add_child(UIBuild.label("    Ready to hand in to %s." % giver, &"GoldLabel"))
	var done := QuestManager.ids_in_state(QuestManager.State.COMPLETED)
	_journal_box.add_child(UIBuild.label("Completed", &"GoldLabel"))
	if done.is_empty():
		_journal_box.add_child(UIBuild.label("None yet.", &"MutedLabel"))
	for id in done:
		_journal_box.add_child(UIBuild.label(str(QuestManager.definition(id).name), &"MutedLabel"))
	_journal_box.add_child(UIBuild.label("J or Esc to close", &"MutedLabel"))
	_journal.visible = true
	_set_paused()


# --- world map ------------------------------------------------------------------
func _build_map() -> void:
	_map = CenterContainer.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.visible = false
	_root.add_child(_map)
	var panel := PanelContainer.new()
	_map.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	box.add_child(UIBuild.label("Greenfield", &"HeadingLabel"))
	_map_view = Control.new()
	_map_view.custom_minimum_size = Vector2(896, 540)
	_map_view.draw.connect(_draw_minimap.bind(_map_view, false))
	box.add_child(_map_view)
	box.add_child(UIBuild.label("Gold marks: people with work for you.  Red: beasts.  M or Esc to close", &"MutedLabel"))


func toggle_map() -> void:
	_map.visible = not _map.visible
	_set_paused()


# --- pause menu -----------------------------------------------------------------
func _build_menu() -> void:
	_menu = CenterContainer.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	_root.add_child(_menu)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 660
	_menu.add_child(panel)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 10)
	panel.add_child(_menu_box)


func toggle_menu() -> void:
	if _menu.visible:
		_menu.visible = false
		AudioManager.play_sfx(&"ui_back")
	else:
		_show_menu_page()
		_menu.visible = true
		AudioManager.play_sfx(&"ui_confirm")
	_set_paused()


func _clear_menu() -> void:
	for c in _menu_box.get_children():
		_menu_box.remove_child(c)
		c.queue_free()


func _show_menu_page(status := "") -> void:
	_clear_menu()
	_menu_box.add_child(UIBuild.label("Paused", &"HeadingLabel"))
	var first: Button = null
	for entry in [["Resume", toggle_menu], ["Save Game", _show_save_page], ["Main Menu", _to_main_menu], ["Quit Game", GameManager.quit_game]]:
		var b := UIBuild.button(entry[0], 600)
		AudioManager.wire_button(b, &"ui_back" if entry[0] == "Resume" else &"ui_confirm")
		b.pressed.connect(entry[1])
		_menu_box.add_child(b)
		if first == null:
			first = b
	_menu_box.add_child(UIBuild.label(status, &"MutedLabel", true))
	first.grab_focus()


func _show_save_page() -> void:
	_clear_menu()
	_menu_box.add_child(UIBuild.label("Save Game", &"HeadingLabel"))
	_menu_box.add_child(UIBuild.label("Choose a slot. Saving over a slot replaces what was there.", &"MutedLabel", true))
	var first: Button = null
	for entry in SaveManager.list_slots():
		var b := UIBuild.button(UIBuild.save_slot_text(entry), 600)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		AudioManager.wire_button(b)
		b.pressed.connect(save_to.bind(entry.slot))
		_menu_box.add_child(b)
		if first == null:
			first = b
	var back := UIBuild.button("Back", 600)
	AudioManager.wire_button(back, &"ui_back")
	back.pressed.connect(_show_menu_page)
	_menu_box.add_child(back)
	first.grab_focus()


func save_to(slot: int) -> void:
	var ok: bool = world.save_to(slot)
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
	_death_text.offset_top = -40
	_death.add_child(_death_text)


func show_death() -> void:
	_death.visible = true
	_death.color.a = 0.0
	create_tween().tween_property(_death, "color:a", 0.7, 1.2)


func hide_death(gold_lost: int) -> void:
	create_tween().tween_property(_death, "color:a", 0.0, 0.8).finished.connect(func() -> void: _death.visible = false)
	toast("You wake at home, bruised. %s" % ("You lost %d gold." % gold_lost if gold_lost > 0 else ""), Palette.SILVER)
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
	var name := _outlined("Ancient Forest Beast", Palette.GOLD)
	name.add_theme_font_size_override("font_size", 18)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(name)
	_boss_bar = _bar(Color("a8433c"), 400, 14)
	_boss_box.add_child(_boss_bar)
	var painted := Art.codex("portraits/ancient_forest_beast.png")
	if painted != null:
		var face := TextureRect.new()
		face.texture = painted
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.position = Vector2(-72, 0)
		face.size = Vector2(62, 62)
		_boss_bar.add_child(face)
	_root.add_child(_boss_box)


func _refresh_boss() -> void:
	var boss: Node = get_tree().get_first_node_in_group("boss")
	_boss_box.visible = boss != null and boss.engaged and boss.is_alive()
	if _boss_box.visible:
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
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if _bag.visible:
			toggle_bag()
		elif _shop.visible:
			close_shop()
		elif _character.visible:
			toggle_character()
		elif _journal.visible:
			toggle_journal()
		elif _map.visible:
			toggle_map()
		elif _dialogue.visible:
			close_dialogue()
		else:
			toggle_menu()
	elif _dialogue.visible and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		if _dlg_pages.size() > 0:
			get_viewport().set_input_as_handled()
			_next_page()
	elif _menu.visible or _shop.visible:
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
	elif event.is_action_pressed("world_map") and not _dialogue.visible and not _journal.visible:
		get_viewport().set_input_as_handled()
		toggle_map()
