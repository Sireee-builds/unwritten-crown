extends Control
## The family cottage at dawn: where a new game begins and a loaded game
## returns. A stand-in for the world until Phase 3 brings the real map,
## collision and combat. The player can walk along the path, read the
## opening narration, and save from the pause menu (Esc).

const WALK_SPEED := 150.0
## The walkable strip in front of the cottage (the sprite's feet), in base pixels.
const WALK_AREA := Rect2(40, 640, 1200, 68)
const START_FEET := Vector2(300, 668)
const SPRITE_SCALE := 2

var _player: CharacterView
var _feet := START_FEET
var _walk_time := 0.0
var _hud_hp: Label
var _hud_mp: Label
var _hud_gold: Label
var _clock: Label
var _narration: PanelContainer
var _narration_text: Label
var _lines: Array[String] = []
var _menu: CenterContainer
var _menu_box: VBoxContainer
var _menu_status: Label


func _ready() -> void:
	var backdrop := ParallaxBackdrop.create(ParallaxBackdrop.HOMETOWN)
	backdrop.drift = false
	add_child(backdrop)
	var ch := GameManager.character
	_player = CharacterView.new()
	_player.kind = CharacterView.Kind.SPRITE
	_player.pixel_scale = SPRITE_SCALE
	add_child(_player)
	_player.show_character(ch.get("appearance", GameData.default_appearance()), str(ch.get("class", "")))
	var saved: Array = ch.get("position", [])
	if saved.size() == 2:
		_feet = Vector2(float(saved[0]), float(saved[1]))
	_place_player(0.0)
	_build_hud()
	_build_narration()
	_build_menu()
	if not EventManager.get_flag(&"prologue_intro_seen"):
		_start_intro()
	else:
		_say(["Welcome back, %s." % ch.get("name", "traveller")])


func _process(delta: float) -> void:
	if _menu.visible or _narration.visible:
		_place_player(0.0)
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		var speed := WALK_SPEED * float(GameManager.character.get("move_speed", 1.0))
		_feet += dir * speed * delta
		_feet = _feet.clamp(WALK_AREA.position, WALK_AREA.end)
		if dir.x != 0.0:
			_player.flip = dir.x < 0.0
		_walk_time += delta
	else:
		_walk_time = 0.0
	_place_player(_walk_time)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_toggle_menu()
	elif _narration.visible and not _menu.visible and (event.is_action_pressed("interact")
			or event.is_action_pressed("ui_accept")
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)):
		get_viewport().set_input_as_handled()
		_advance_narration()


func _place_player(walk_time: float) -> void:
	var bob := -absf(sin(walk_time * 10.0)) * 3.0 if walk_time > 0.0 else 0.0
	var size := Vector2(CharacterView.SIZES[CharacterView.Kind.SPRITE] * SPRITE_SCALE)
	# The art has two transparent rows under the boots.
	_player.position = Vector2(roundf(_feet.x - size.x / 2.0), roundf(_feet.y - size.y + 2.0 * SPRITE_SCALE + bob))
	_player.size = size


# --- HUD -----------------------------------------------------------------
func _build_hud() -> void:
	var ch := GameManager.character
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	panel.custom_minimum_size = Vector2(300, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.texture = load("res://assets/ui/icons/class/%s.png" % ch.get("class", "warrior"))
	icon.custom_minimum_size = Vector2(36, 36)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	head.add_child(icon)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", -2)
	names.add_child(UIBuild.label(str(ch.get("name", "")), &"GoldLabel"))
	var cls: String = GameData.get_class_data(str(ch.get("class", ""))).get("name", "")
	names.add_child(UIBuild.label("Level %d %s" % [int(ch.get("level", 1)), cls], &"MutedLabel"))
	head.add_child(names)
	box.add_child(head)
	var attrs: Dictionary = ch.get("attributes", {})
	_hud_hp = _stat_row(box, "HP", float(ch.get("hp", 0)), float(attrs.get("hp", 1)), Palette.EMBER.lightened(0.15))
	_hud_mp = _stat_row(box, "MP", float(ch.get("mp", 0)), float(attrs.get("mp", 1)), Color("4f6fa8"))
	_hud_gold = UIBuild.label("Gold  %d" % InventoryManager.gold, &"MutedLabel")
	box.add_child(_hud_gold)

	var clock_panel := PanelContainer.new()
	clock_panel.anchor_left = 1.0
	clock_panel.anchor_right = 1.0
	clock_panel.offset_left = -300
	clock_panel.offset_right = -20
	clock_panel.offset_top = 18
	add_child(clock_panel)
	var cbox := VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 0)
	clock_panel.add_child(cbox)
	_clock = UIBuild.label("", &"GoldLabel")
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cbox.add_child(_clock)
	var place := UIBuild.label("Home  ·  the family cottage", &"MutedLabel")
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cbox.add_child(place)
	_update_clock()
	TimeManager.time_changed.connect(func(_d, _m): _update_clock())

	var hint := UIBuild.label("WASD  walk     Esc  menu", &"MutedLabel")
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 22
	hint.offset_top = -34
	add_child(hint)


func _stat_row(box: Container, label: String, value: float, maximum: float, color: Color) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name := UIBuild.label(label, &"MutedLabel")
	name.custom_minimum_size.x = 30
	row.add_child(name)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = maximum
	bar.value = value
	bar.custom_minimum_size = Vector2(150, 12)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Palette.OBSIDIAN_DEEP
	bg.border_color = Palette.ASHEN
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	var text := UIBuild.label("%d / %d" % [value, maximum], &"MutedLabel")
	row.add_child(text)
	box.add_child(row)
	return text


func _update_clock() -> void:
	_clock.text = "Day %d  ·  %s  ·  %s" % [TimeManager.day, TimeManager.time_string(), TimeManager.period_name()]


# --- narration -------------------------------------------------------------
func _build_narration() -> void:
	_narration = PanelContainer.new()
	# Top centre, between the two HUD panels, so it never hides the player.
	_narration.anchor_left = 0.5
	_narration.anchor_right = 0.5
	_narration.offset_left = -310
	_narration.offset_right = 310
	_narration.offset_top = 18
	_narration.offset_bottom = 150
	_narration.visible = false
	add_child(_narration)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_narration.add_child(box)
	_narration_text = UIBuild.label("", &"", true)
	_narration_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_narration_text)
	var more := UIBuild.label("E, Enter or click to continue", &"MutedLabel")
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(more)


func _start_intro() -> void:
	var ch := GameManager.character
	var cls: String = GameData.get_class_data(str(ch.get("class", ""))).get("name", "")
	_say([
		"Dawn. Smoke curls from the chimney of the small cottage your family calls home.",
		"Beyond the hills, the towers of the royal castle catch the first light, as far away as they have always been.",
		"Your family has little: a garden, a few coins and each other. You have a %s's training, and the will to change that." % cls.to_lower(),
		"%s, your story is unwritten.\nThe road beyond the village opens in the next update. For now, walk the path and press Esc to save." % ch.get("name", ""),
	])
	EventManager.set_flag(&"prologue_intro_seen")


func _say(lines: Array) -> void:
	_lines.assign(lines)
	_advance_narration()


func _advance_narration() -> void:
	if _lines.is_empty():
		_narration.visible = false
		return
	_narration_text.text = _lines.pop_front()
	_narration.visible = true


# --- pause menu ------------------------------------------------------------
func _build_menu() -> void:
	_menu = CenterContainer.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	add_child(_menu)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = 660
	_menu.add_child(panel)
	_menu_box = VBoxContainer.new()
	_menu_box.add_theme_constant_override("separation", 10)
	panel.add_child(_menu_box)


func _toggle_menu() -> void:
	if _menu.visible:
		_menu.visible = false
		AudioManager.play_sfx(&"ui_back")
	else:
		_show_main_menu_page()
		_menu.visible = true
		AudioManager.play_sfx(&"ui_confirm")


func _clear_menu() -> void:
	for child in _menu_box.get_children():
		child.queue_free()


func _show_main_menu_page(status := "") -> void:
	_clear_menu()
	_menu_box.add_child(UIBuild.label("Paused", &"HeadingLabel"))
	var buttons: Array[Button] = []
	for entry in [["Resume", _toggle_menu], ["Save Game", _show_save_page], ["Main Menu", _to_main_menu], ["Quit Game", GameManager.quit_game]]:
		var b := UIBuild.button(entry[0], 600)
		AudioManager.wire_button(b, &"ui_back" if entry[0] == "Resume" else &"ui_confirm")
		b.pressed.connect(entry[1])
		_menu_box.add_child(b)
		buttons.append(b)
	_menu_status = UIBuild.label(status, &"MutedLabel", true)
	_menu_box.add_child(_menu_status)
	buttons[0].grab_focus()


func _show_save_page() -> void:
	_clear_menu()
	_menu_box.add_child(UIBuild.label("Save Game", &"HeadingLabel"))
	_menu_box.add_child(UIBuild.label("Choose a slot. Saving over a slot replaces what was there.", &"MutedLabel", true))
	var first: Button = null
	for entry in SaveManager.list_slots():
		var b := UIBuild.button(UIBuild.save_slot_text(entry), 600)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		AudioManager.wire_button(b)
		b.pressed.connect(_save_to.bind(entry.slot))
		_menu_box.add_child(b)
		if first == null:
			first = b
	var back := UIBuild.button("Back", 600)
	AudioManager.wire_button(back, &"ui_back")
	back.pressed.connect(_show_main_menu_page)
	_menu_box.add_child(back)
	first.grab_focus()


func _save_to(slot: int) -> void:
	GameManager.character["position"] = [_feet.x, _feet.y]
	var ok := GameManager.save_to_slot(slot)
	_show_main_menu_page("Saved to slot %d." % slot if ok else "Could not save to slot %d." % slot)


func _to_main_menu() -> void:
	SceneManager.change_scene(SceneManager.MAIN_MENU)
