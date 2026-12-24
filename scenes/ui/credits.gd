extends MenuScreen
## Slowly scrolling credits. Scrolling with the mouse wheel takes over.

const CREDITS := [
	["heading", "The Unwritten Crown"],
	["muted", "No bloodline defines you. No throne awaits you. Your legacy is yours to write."],
	["gap", ""],
	["gold", "Game design"],
	["text", "Sireee-builds"],
	["gap", ""],
	["gold", "Programming"],
	["text", "Sireee-builds, with Claude (Anthropic)"],
	["gap", ""],
	["gold", "Pixel art, music and sound"],
	["text", "World, interiors, interface and title art: painted with OpenAI Codex"],
	["text", "Heroes, villagers, enemies, wild places and frames: drawn with PixelLab"],
	["text", "Most sounds: generated in code (tools/)"],
	["gap", ""],
	["gold", "Music, voices, creatures and sword effects"],
	["text", "Powered by VARCO Sound (NC AI)"],
	["gap", ""],
	["gold", "Fonts"],
	["text", "Cinzel by Natanael Gama, SIL Open Font License 1.1"],
	["text", "Inter by Rasmus Andersson, SIL Open Font License 1.1"],
	["gap", ""],
	["gold", "Engine"],
	["text", "Godot Engine, MIT License, godotengine.org"],
	["gap", ""],
	["muted", "Thank you for playing."],
]
const SCROLL_SPEED := 22.0

var _scroll: ScrollContainer
var _auto := true
var _offset := 0.0


func _ready() -> void:
	UIBuild.background(self, 0.6)
	var box := UIBuild.centered_panel(self, Vector2(680, 520))
	box.add_child(UIBuild.label("Credits", &"HeadingLabel"))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UIBuild.expand(_scroll)
	box.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	_scroll.add_child(list)
	var top_gap := Control.new()
	top_gap.custom_minimum_size.y = 180
	list.add_child(top_gap)
	for entry in CREDITS:
		if entry[0] == "gap":
			var line := TextureRect.new()
			line.texture = load("res://assets/codex/menu_ui/menu_divider.png")
			line.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			line.custom_minimum_size = Vector2(0, 40)
			list.add_child(line)
			continue
		var kind: String = entry[0]
		var node: Control
		match kind:
			"heading":
				node = UIBuild.label(entry[1], &"HeadingLabel")
			"gold":
				node = UIBuild.label(entry[1], &"GoldLabel")
			"muted":
				node = UIBuild.label(entry[1], &"MutedLabel", true)
			"gap":
				node = Control.new()
				node.custom_minimum_size.y = 18
			_:
				node = UIBuild.label(entry[1], &"", true)
		if node is Label:
			node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(node)
	var bottom_gap := Control.new()
	bottom_gap.custom_minimum_size.y = 200
	list.add_child(bottom_gap)
	_scroll.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			_auto = false)
	back_button = UIBuild.footer(box)
	super._ready()
	back_button.grab_focus()


func _process(delta: float) -> void:
	if not _auto:
		return
	_offset += SCROLL_SPEED * delta
	_scroll.scroll_vertical = int(_offset)
	var bar := _scroll.get_v_scroll_bar()
	if _offset > bar.max_value - bar.page + 1:
		_offset = 0.0
