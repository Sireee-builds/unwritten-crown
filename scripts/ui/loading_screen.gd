class_name LoadingScreen
extends Control
## Shown on the dark screen before the world: waits for the rest of the download,
## then loads what the world still needs (WorldLoader) piece by piece, so that the
## bar moves and the game never seems to hang.

const SLICE := 50  # milliseconds of work before the picture is drawn again
const TIPS := [
	"A quest with a gold mark can be taken now. Look for it over someone's head.",
	"Dodge as a foe strikes: for a moment nothing can touch you.",
	"Brannock the smith makes better gear from what you gather.",
	"The village gates close in the evening. Be home before dark, or be ready.",
	"At level 10 a mage becomes an Archmage or a Necromancer.",
	"Sleep in your bed at home to let the night go by.",
]

const PAINTED := "res://assets/codex/backgrounds/loading_valedorn.png"  # comes with the world

var _tip: Label
var _picture: TextureRect
var _middle: CenterContainer
var _title: Label
var _words: Label
var _bar: ProgressBar
var _again: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = get_tree().root.theme
	var dark := ColorRect.new()
	dark.color = Palette.OBSIDIAN
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var picture := TextureRect.new()
	picture.texture = Art.codex("backgrounds/creation.png")
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.modulate = Color(0.42, 0.42, 0.46)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(picture)
	_picture = picture
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	_middle = middle
	if not GameParts.missing():
		_paint()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	middle.add_child(box)
	_title = UIBuild.label("Valedorn" if GameManager.character.get("map", "") == "kingdom" else "Greenfield", &"HeadingLabel")
	_title.add_theme_font_size_override("font_size", 40)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(460, 14)
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	for part in [["background", Color(0.12, 0.12, 0.15)], ["fill", Palette.GOLD]]:
		var look := StyleBoxFlat.new()
		look.bg_color = part[1]
		look.set_corner_radius_all(7)
		_bar.add_theme_stylebox_override(part[0], look)
	box.add_child(_bar)
	_words = UIBuild.label("")
	_words.add_theme_font_size_override("font_size", 19)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_words)
	_tip = UIBuild.label(TIPS.pick_random(), &"MutedLabel")
	_tip.add_theme_font_size_override("font_size", 17)
	_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_tip)
	var turn := Timer.new()
	turn.wait_time = 6.0
	turn.autostart = true
	turn.timeout.connect(func() -> void: _tip.text = TIPS[(TIPS.find(_tip.text) + 1) % TIPS.size()])
	add_child(turn)
	_again = UIBuild.button("Try Again", 220)
	_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_again.visible = false
	_again.pressed.connect(GameParts.try_again)
	box.add_child(_again)


## The painting of Valedorn, for whoever goes there: as soon as it has been downloaded.
## The words stand in the dark at its foot.
func _paint() -> void:
	if GameManager.character.get("map", "") != "kingdom" or _middle.anchor_top > 0.0:
		return
	_picture.texture = load(PAINTED)
	_picture.modulate = Color(0.86, 0.86, 0.9)
	_middle.anchor_top = 0.62
	var shade := TextureRect.new()
	var fall := GradientTexture2D.new()
	fall.gradient = Gradient.new()
	fall.gradient.set_color(0, Color(0.02, 0.02, 0.04, 0.0))
	fall.gradient.set_color(1, Color(0.02, 0.02, 0.04, 0.94))
	fall.gradient.set_offset(1, 0.45)
	fall.fill_to = Vector2(0, 1)
	shade.texture = fall
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.anchor_top = 0.5
	_picture.add_child(shade)


func run() -> void:
	while GameParts.missing():
		var got := GameParts.progress()
		var lost := GameParts.failed()
		_again.visible = lost
		_again.text = "Load the Update" if lost and GameParts.outdated() else "Try Again"
		_say(got.x / maxf(got.y, 1.0), ("The game has been updated. Your heroes are safe." if GameParts.outdated() else "The connection was lost.") if lost else _what() + "  ·  %.1f of %.1f MB" % [got.x / 1e6, got.y / 1e6])
		await get_tree().process_frame
	_again.visible = false
	_paint()
	var since := Time.get_ticks_msec()
	while not WorldLoader.step():
		if Time.get_ticks_msec() - since > SLICE:
			_say(WorldLoader.portion(), "Making the world ready  ·  %d%%" % int(100.0 * WorldLoader.portion()))
			await get_tree().process_frame
			since = Time.get_ticks_msec()
	_say(1.0, "Opening the gates...")
	await get_tree().process_frame
	await get_tree().process_frame


## The page before the title counts the first download (web/shell.html); this is the second.
func _what() -> String:
	return "Download 2 of 2, the world" if GameManager.character.get("map", "") != "kingdom" else "Downloading the world and Valedorn"


func _say(part: float, text: String) -> void:
	_bar.value = part
	_words.text = text
