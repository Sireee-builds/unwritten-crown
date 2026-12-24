class_name LoadingScreen
extends Control
## Shown on the dark screen before the world: waits for the rest of the download,
## then loads what the world needs piece by piece, so that the bar moves and the
## game never seems to hang.

const LIST := "res://data/loading.json"  # tools/loading_lists.py
const SLICE := 50  # milliseconds of work before the picture is drawn again
const TIPS := [
	"A quest with a gold mark can be taken now. Look for it over someone's head.",
	"Dodge as a foe strikes: for a moment nothing can touch you.",
	"Brannock the smith makes better gear from what you gather.",
	"The village gates close in the evening. Be home before dark, or be ready.",
	"At level 10 a mage becomes an Archmage or a Necromancer.",
	"Sleep in your bed at home to let the night go by.",
]

var _tip: Label
var _title: Label
var _words: Label
var _bar: ProgressBar
var _again: Button
var _held := []  # keeps what is loaded until the world has taken it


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
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	middle.add_child(box)
	_title = UIBuild.label("Greenfield", &"HeadingLabel")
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


func run() -> void:
	while GameParts.missing():
		var got := GameParts.progress()
		var lost := GameParts.failed()
		_again.visible = lost
		_say(got.x / maxf(got.y, 1.0), "The connection was lost." if lost else "Downloading the world  ·  %.1f of %.1f MB" % [got.x / 1e6, got.y / 1e6])
		await get_tree().process_frame
	_again.visible = false
	var paths: Array = JSON.parse_string(FileAccess.get_file_as_string(LIST)).world
	var all := float(paths.size() + Ground.LAYERS)
	var done := 0
	var since := Time.get_ticks_msec()
	while done < all:
		if done < paths.size():
			if ResourceLoader.exists(paths[done]):
				_held.append(load(paths[done]))
		else:
			Ground.prepare()
		done += 1
		if Time.get_ticks_msec() - since > SLICE:
			_say(done / all, "Making the world ready  ·  %d%%" % int(100.0 * done / all))
			await get_tree().process_frame
			since = Time.get_ticks_msec()
	_say(1.0, "Opening the gates...")
	await get_tree().process_frame
	await get_tree().process_frame


func _say(part: float, text: String) -> void:
	_bar.value = part
	_words.text = text
