extends MenuScreen
## Everybody and everything the game was made with, on one page: nothing to scroll.

const CREDITS := [
	["Game design", ["Sireee-builds"]],
	["Programming", ["Sireee-builds", "with Claude, by Anthropic"]],
	["World, interface and portraits", ["Painted with OpenAI Codex"]],
	["Heroes, people, monsters and buttons", ["Drawn and animated with PixelLab"]],
	["Music and voices", ["Powered by VARCO Sound, NC AI"]],
	["Sound effects", ["VARCO Sound,", "and code written for this game"]],
	["Engine", ["Godot Engine 4, MIT License", "godotengine.org"]],
	["Lettering", ["Cinzel by Natanael Gama", "Inter by Rasmus Andersson", "SIL Open Font License 1.1"]],
	["Development guides", ["awesome-gamedev-agent-skills (Apache 2.0)", "godot-claude-skills by alexmeckes", "and by Randroids-Dojo"]],
]


func _ready() -> void:
	UIBuild.background(self, 0.74)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var page := VBoxContainer.new()
	page.theme = UITheme.oak()
	page.add_theme_constant_override("separation", 14)
	middle.add_child(page)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/codex/logo/wordmark_line.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.custom_minimum_size = Vector2(0, 64)
	page.add_child(logo)
	page.add_child(_line("No bloodline defines you. No throne awaits you. Your legacy is yours to write.", &"MutedLabel", 15))
	page.add_child(DialogueBox.Rule.new())
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 24)
	page.add_child(grid)
	for entry: Array in CREDITS:
		var part := VBoxContainer.new()
		part.custom_minimum_size = Vector2(344, 96)
		part.add_theme_constant_override("separation", 3)
		part.add_child(_line(entry[0], &"GoldLabel", 18))
		for words: String in entry[1]:
			part.add_child(_line(words, &"", 16))
		grid.add_child(part)
	page.add_child(DialogueBox.Rule.new())
	page.add_child(_line("Thank you for playing.", &"HeadingLabel", 22))
	back_button = UIBuild.button("Back", 190)
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(back_button)
	UIBuild.fit_screen(page)
	super._ready()
	back_button.grab_focus()


func _line(words: String, look: StringName, size: int) -> Label:
	var l := UIBuild.label(words, look)
	l.add_theme_font_size_override("font_size", size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
