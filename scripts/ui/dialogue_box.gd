class_name DialogueBox
extends Control
## Conversations and story pages.
##   show_talk   someone speaks: their portrait inside the frame, beside
##               their name and trade, and the choices at the foot
##   show_story  narration: a page in the middle of a darkened screen, with a
##               heading, and the keys drawn as key caps on the last page
## Spoken words appear as they are said, and the first press shows the rest at
## once. Story pages never type: they fade in, fade over and fade out.

signal page_wanted  # Continue was chosen
signal close_wanted

const LETTERS_A_SECOND := 62.0
const FACE := 158.0
const PANEL_FADE := 0.55  # seconds the story panel takes to come and go
const PAGE_OUT := 0.3
const PAGE_IN := 0.45

var _shade: ColorRect
var _talk: PanelContainer
var _face_frame: PanelContainer
var _face: TextureRect
var _figure: CharacterView
var _name: Label
var _trade: Label
var _words: Label
var _card: MarginContainer  # the goals and rewards of a quest, under the words
var _choices: HBoxContainer
var _dots: Dots
var _painting: TextureRect  # behind a story page that has one
var _middle: CenterContainer
var _story: PanelContainer
var _story_kicker: Label
var _story_head: Label
var _story_words: Label
var _story_keys: GridContainer
var _story_choices: HBoxContainer
var _story_dots: Dots
var _close: Button
var _typing: Tween
var _open: Tween
var _page: VBoxContainer  # everything on a story page, inside the panel
var _turning: Tween
var _busy := false  # a page is fading out, or the panel is leaving


## Small marks for the pages of a longer speech.
class Dots:
	extends Control
	var count := 1
	var now := 0

	func set_pages(n: int, i: int) -> void:
		count = n
		now = i
		visible = n > 1
		custom_minimum_size = Vector2(n * 16.0, 14.0)
		queue_redraw()

	func _draw() -> void:
		for i in count:
			var c := Vector2(8.0 + i * 16.0, size.y / 2.0)
			var s := 5.0 if i == now else 3.4
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]),
				Palette.GOLD if i <= now else Color(Palette.ASHEN, 0.9))


## A gold line that fades at its ends, with a diamond on it.
class Rule:
	extends Control
	var from_left := false

	func _init(left := false) -> void:
		from_left = left
		custom_minimum_size = Vector2(0, 11)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var y := size.y / 2.0
		var c := Vector2(5.0 if from_left else size.x / 2.0, y)
		var gold := Color(Palette.GOLD, 0.75)
		var none := Color(Palette.GOLD, 0.0)
		draw_polyline_colors(PackedVector2Array([Vector2(c.x + 9, y), Vector2(size.x, y)]), PackedColorArray([gold, none]), 1.5)
		if not from_left:
			draw_polyline_colors(PackedVector2Array([Vector2(c.x - 9, y), Vector2(0, y)]), PackedColorArray([gold, none]), 1.5)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)]), Palette.GOLD)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	_painting = TextureRect.new()
	_painting.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painting.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_painting.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_painting.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_painting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painting.visible = false
	add_child(_painting)
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_build_talk()
	_build_story()


func _build_talk() -> void:
	_talk = PanelContainer.new()
	_talk.anchor_left = 0.5
	_talk.anchor_right = 0.5
	_talk.anchor_top = 1.0
	_talk.anchor_bottom = 1.0
	_talk.offset_left = -500
	_talk.offset_right = 500
	_talk.offset_top = -256
	_talk.offset_bottom = -20
	_talk.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_talk)
	var across := HBoxContainer.new()
	across.add_theme_constant_override("separation", 26)
	_talk.add_child(across)
	across.add_child(_build_face())
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 5)
	across.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	_name = UIBuild.label("", &"HeadingLabel")
	_name.add_theme_font_size_override("font_size", 25)
	_name.add_theme_color_override("font_color", Palette.GOLD.lightened(0.18))
	head.add_child(_name)
	_trade = UIBuild.label("", &"MutedLabel")
	_trade.size_flags_vertical = Control.SIZE_SHRINK_END
	_trade.add_theme_constant_override("line_spacing", 0)
	head.add_child(_trade)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_close = UIBuild.close_button(func() -> void: close_wanted.emit())
	head.add_child(_close)
	box.add_child(Rule.new(true))
	_words = _text(19)
	_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_words)
	_card = MarginContainer.new()
	_card.add_theme_constant_override("margin_bottom", 6)
	box.add_child(_card)
	var foot := HBoxContainer.new()
	box.add_child(foot)
	_dots = Dots.new()
	_dots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_dots)
	_choices = _choice_row()
	_choices.alignment = BoxContainer.ALIGNMENT_END
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_choices)


## The picture of whoever speaks, with a thin edge, inside the frame.
func _build_face() -> PanelContainer:
	_face_frame = PanelContainer.new()
	_face_frame.custom_minimum_size = Vector2(FACE, FACE)
	_face_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_face_frame.clip_contents = true
	_face_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edge := StyleBoxFlat.new()
	edge.bg_color = Color(0.03, 0.03, 0.04)
	edge.border_color = Palette.GOLD.darkened(0.35)
	edge.set_border_width_all(2)
	edge.set_content_margin_all(2)
	_face_frame.add_theme_stylebox_override("panel", edge)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_frame.add_child(_face)
	_figure = CharacterView.new()
	_figure.kind = CharacterView.Kind.PORTRAIT
	_figure.pixel_scale = 1
	_figure.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_figure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_face_frame.add_child(_figure)
	return _face_frame


func _build_story() -> void:
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_middle = middle
	_story = PanelContainer.new()
	_story.custom_minimum_size = Vector2(800, 440)  # tall enough for every page, so it never jumps
	_story.add_theme_stylebox_override("panel", TalkFrame.talk(64, 40))
	_story.theme = UITheme.talk()
	middle.add_child(_story)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_story.add_child(box)
	_page = box
	_story_kicker = UIBuild.label("", &"MutedLabel")
	_story_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_story_kicker)
	_story_head = UIBuild.label("", &"HeadingLabel")
	_story_head.add_theme_color_override("font_color", Palette.GOLD.lightened(0.18))
	_story_head.add_theme_font_size_override("font_size", 34)
	_story_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_story_head)
	box.add_child(Rule.new())
	_story_words = _text(20)
	_story_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_story_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_story_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_story_words)
	_story_keys = GridContainer.new()
	_story_keys.columns = 2
	_story_keys.add_theme_constant_override("h_separation", 44)
	_story_keys.add_theme_constant_override("v_separation", 11)
	_story_keys.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_story_keys.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
	box.add_child(_story_keys)
	_story_dots = Dots.new()
	_story_dots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_story_dots)
	_story_choices = _choice_row()
	_story_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_story_choices)


func _text(font_size: int) -> Label:
	var l := UIBuild.label("", &"", true)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_constant_override("line_spacing", 6)
	return l


func _choice_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	return row


## One page of someone speaking. `choices` holds [label, callable] pairs, or
## nothing when there is another page. `card` goes under the words. `portrait` is {} , or what CharacterView
## and the painted portraits need.
func show_talk(who: String, trade: String, words: String, page: int, pages: int, choices: Array, portrait: Dictionary, card: Control = null) -> void:
	var fresh := not visible or not _talk.visible
	if _turning != null:
		_turning.kill()
	_busy = false
	_story.visible = false
	_painting.visible = false
	_talk.visible = true
	_shade.color = Color(0, 0, 0, 0.28)
	_name.text = who
	_trade.text = trade
	var painted: Texture2D = Art.codex("portraits/%s.png" % portrait.id) if portrait.get("id", "") != "" else null
	if painted == null and portrait.has("face"):
		painted = load(portrait.face)
	_face.texture = painted
	_face.visible = painted != null
	_figure.visible = painted == null and not portrait.is_empty()
	if _figure.visible:
		_figure.show_character(portrait.appearance, portrait.get("class", ""))
	_face_frame.visible = not portrait.is_empty()
	var kings: bool = portrait.get("royal", false)
	_talk.theme = null if kings else UITheme.talk()
	_talk.add_theme_stylebox_override("panel", TalkFrame.create(48, 40, 52, 40, true) if kings else TalkFrame.talk())
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()
	_card.visible = card != null
	if card != null:
		_card.add_child(card)
	_talk.offset_top = -256.0 if kings else -246.0
	_dots.set_pages(pages, page)
	_fill_choices(_choices, choices)
	_begin(_words, words)
	if fresh:
		_rise(0.16)


## One page of narration. `keys` lists [[key caps], what they do] for the last page.
func show_story(kicker: String, heading: String, words: String, page: int, pages: int, choices: Array, keys := [], painting := "") -> void:
	var fill := _fill_story.bind(kicker, heading, words, page, pages, choices, keys)
	_paint(Art.codex(painting + ".png") if painting != "" else null)
	if _turning != null:
		_turning.kill()
	_busy = false
	if visible and _story.visible and _fades():  # the next page: over from the last one
		_busy = true
		_turning = create_tween()
		_turning.tween_property(_page, "modulate:a", 0.0, PAGE_OUT).set_trans(Tween.TRANS_SINE)
		_turning.tween_callback(fill)
		_turning.tween_callback(func() -> void: _busy = false)
		_turning.tween_property(_page, "modulate:a", 1.0, PAGE_IN).set_trans(Tween.TRANS_SINE)
		return
	_talk.visible = false
	_story.visible = true
	_shade.color = Color(0.01, 0.01, 0.025, 0.0 if _painting.visible else 0.66)
	_page.modulate.a = 1.0
	fill.call()
	_rise(PANEL_FADE)


## A painting fills the screen, and the page lies low, in the dark at its foot.
func _paint(tex: Texture2D) -> void:
	_painting.texture = tex
	_painting.visible = tex != null
	_story.custom_minimum_size = Vector2(800, 440) if tex == null else Vector2(960, 236)
	_story.add_theme_stylebox_override("panel", TalkFrame.talk(64, 40) if tex == null else TalkFrame.talk(48, 20))
	_story_head.add_theme_font_size_override("font_size", 34 if tex == null else 28)
	_story_words.add_theme_font_size_override("font_size", 20 if tex == null else 18)
	_story_words.custom_minimum_size.x = 0 if tex == null else 840
	_story.reset_size()
	_middle.anchor_top = 0.0 if tex == null else 0.62


func _fill_story(kicker: String, heading: String, words: String, page: int, pages: int, choices: Array, keys: Array) -> void:
	_story_kicker.text = kicker
	_story_kicker.visible = not (_painting.visible and kicker == heading)
	_story_head.text = heading
	_story_words.text = words
	_story_words.visible = keys.is_empty()
	_story_keys.visible = not keys.is_empty()
	for c in _story_keys.get_children():
		_story_keys.remove_child(c)
		c.queue_free()
	for k in keys:
		_story_keys.add_child(_key_row(k[0], k[1]))
	_story_dots.set_pages(pages, page)
	_fill_choices(_story_choices, choices)


## Fades the story panel away, then calls `done`. Returns false when there is
## no story to fade; true too while it is already on its way out.
func fade_away(done: Callable) -> bool:
	if not visible or not _story.visible or not _fades():
		return false
	if _busy and _open != null and _open.is_running():
		return true
	if _turning != null:
		_turning.kill()
	_busy = true
	if _open != null:
		_open.kill()
	_open = create_tween()
	_open.tween_property(self, "modulate:a", 0.0, PANEL_FADE).set_trans(Tween.TRANS_SINE)
	_open.tween_callback(done)
	return true


func _fades() -> bool:
	return DisplayServer.get_name() != "headless"


func _key_row(caps: Array, does: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	row.custom_minimum_size.x = 270
	var group := HBoxContainer.new()
	group.custom_minimum_size.x = 142
	group.alignment = BoxContainer.ALIGNMENT_END
	group.add_theme_constant_override("separation", 4)
	row.add_child(group)
	for cap: String in caps:
		group.add_child(key_cap(cap))
	var gap := Control.new()
	gap.custom_minimum_size.x = 6
	row.add_child(gap)
	var what := UIBuild.label(does)
	what.add_theme_font_size_override("font_size", 17)
	row.add_child(what)
	return row


## A key as it looks on a keyboard.
static func key_cap(cap: String) -> PanelContainer:
	var plate := PanelContainer.new()
	var face := StyleBoxFlat.new()
	face.bg_color = Color(0.17, 0.165, 0.185)
	face.border_color = Palette.SILVER.darkened(0.25)
	face.set_border_width_all(1)
	face.border_width_bottom = 4
	face.set_corner_radius_all(5)
	face.content_margin_left = 9
	face.content_margin_right = 9
	face.content_margin_top = 3
	face.content_margin_bottom = 5
	plate.add_theme_stylebox_override("panel", face)
	plate.custom_minimum_size = Vector2(32, 32)
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := UIBuild.label(cap)
	l.add_theme_font_override("font", UITheme.FONT_BODY_BOLD)
	l.add_theme_font_size_override("font_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(l)
	return plate


func _fill_choices(row: HBoxContainer, choices: Array) -> void:
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()
	var list := choices if not choices.is_empty() else [["Continue", _go_on]]
	var first: Button = null
	for c in list:
		var b := UIBuild.button(c[0], 160, first == null and not c[0] in ["Farewell", "Not now"])
		b.custom_minimum_size.y = 48
		if c.size() > 2:  # a plate of its own ("PayButton", "FightButton")
			b.theme_type_variation = c[2]
		AudioManager.wire_button(b)
		b.pressed.connect(c[1])
		row.add_child(b)
		if first == null:
			first = b
	first.grab_focus()


## Continue: the rest of the words first, then the next page.
func _go_on() -> void:
	if not finish_words():
		page_wanted.emit()


func _begin(l: Label, words: String) -> void:
	if _typing != null:
		_typing.kill()
	l.text = words
	l.visible_ratio = 1.0
	if words == "" or not l.visible or SettingsManager.calm() or DisplayServer.get_name() == "headless":
		return
	l.visible_ratio = 0.0
	_typing = create_tween()
	_typing.tween_property(l, "visible_ratio", 1.0, words.length() / LETTERS_A_SECOND)


## Shows all the words. Returns false if they already were.
func finish_words() -> bool:
	if _busy:
		return true  # a page is turning: the press is taken, nothing more
	if _typing == null or not _typing.is_running():
		return false
	_typing.kill()
	_words.visible_ratio = 1.0
	return true


func _rise(seconds: float) -> void:
	visible = true
	if _open != null:
		_open.kill()
	modulate.a = 0.0
	_open = create_tween()
	_open.tween_property(self, "modulate:a", 1.0, seconds).set_trans(Tween.TRANS_SINE)


## A click on the words themselves also shows the rest.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed and finish_words():
		get_viewport().set_input_as_handled()


func close() -> void:
	visible = false
	_busy = false
	for t: Tween in [_open, _turning]:
		if t != null:
			t.kill()
	if _typing != null:
		_typing.kill()
