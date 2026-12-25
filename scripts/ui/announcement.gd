class_name Announcement
extends Control
## A banner that tells of a place, a quest, a level, an honour, an achievement or an attack.
## Each land and each kind has its own (tools/make_banners.py). It is as wide as its words
## need: the ends stay as they are and the middle repeats. What follows stands on a plate
## below and is broken into lines that fit.

const END := 88.0  # as in tools/make_banners.py, in screen pixels
const MID := 128.0
const HIGH := 104.0
const TOP := 38.0
const LOW := 80.0
const CLEAR := 68.0  # what decorates each end; words keep out of it
const MOST := 760.0
const SIZE := 20
const SMALLEST := 13  # in extreme cases three less
const ICON := 50.0
const INK := {"quest": Color("3a2412"), "done": Color("3a2412")}  # on parchment
const EDGE := {
	"greenfield": Color("8f6336"), "fields": Color("e2b95a"), "ironridge": Color("93b1cc"), "shadowfen": Color("5f7f33"), "scorchlands": Color("e2560f"), "crownlands": Color("8a6bb0"),
	"valedorn": Color("c08f3c"), "achievement": Color("c08f3c"), "level": Color("c08f3c"), "quest": Color("b99a63"), "done": Color("b99a63"), "alarm": Color("9a2a1e"),
}

var title := ""
var sub := ""
var style := "greenfield"
var icon: Texture2D
var words: Label
var plate: PanelContainer
var wide := 0.0

var _art: Texture2D


static func create(name_shown: String, more: String, which: String, picture: Texture2D, room: float) -> Announcement:
	var a := Announcement.new()
	a.title = name_shown
	a.sub = more
	a.style = which
	a.icon = picture
	a._build(minf(MOST, room))
	return a


func _build(room: float) -> void:
	_art = load("res://assets/ui/banners/%s.png" % style)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = UITheme.FONT_HEADING
	var letters := SIZE
	while letters > SMALLEST - 3 and _long(font, title, letters) > room - CLEAR * 2.0:
		letters -= 1
	wide = clampf(_long(font, title, letters) + CLEAR * 2.0 + 24.0, END * 2.0 + MID * 0.8, room)
	if sub != "":
		_build_plate(room)
	words = _line(title, font, letters)
	words.add_theme_color_override("font_color", INK.get(style, Color("f6e9c8")))
	if not INK.has(style):
		words.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.05, 0.95))
		words.add_theme_constant_override("outline_size", 7)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.position = Vector2(CLEAR, TOP)
	words.size = Vector2(wide - CLEAR * 2.0, LOW - TOP)
	add_child(words)
	custom_minimum_size = Vector2(wide, HIGH if plate == null else maxf(HIGH, plate.position.y + plate.size.y))
	size = custom_minimum_size


func _build_plate(room: float) -> void:
	var font: Font = UITheme.FONT_BODY
	var one_line := _long(font, sub, 14) + 4.0
	wide = maxf(wide, minf(one_line * 0.55 + 150.0, minf(room, 560.0)))  # long words want a longer banner
	var across := minf(one_line, wide - 150.0)
	plate = PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := _dark(style, 16)
	look.border_width_top = 0
	look.corner_radius_top_left = 0
	look.corner_radius_top_right = 0
	look.content_margin_top = 9
	look.content_margin_bottom = 7
	plate.add_theme_stylebox_override("panel", look)
	var l := _line(_broken(sub, font, 14, across), font, 14)
	l.add_theme_color_override("font_color", Palette.BONE)
	plate.add_child(l)
	plate.show_behind_parent = true
	add_child(plate)
	plate.size = plate.get_combined_minimum_size()
	plate.position = Vector2(roundf((wide - plate.size.x) / 2.0), LOW - 4.0)


## The dark plate with an edge in the colour of the land.
static func _dark(of: String, side: int) -> StyleBoxFlat:
	var look := StyleBoxFlat.new()
	look.bg_color = Color(Palette.OBSIDIAN_DEEP, 0.93)
	look.border_color = EDGE[of]
	look.set_border_width_all(1)
	look.set_corner_radius_all(6)
	look.content_margin_left = side
	look.content_margin_right = side
	return look


## A small note on such a plate, for the side of the screen.
static func note(text: String, color: Color, of: String, room: float, letters := 13) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var look := _dark(of, 10)
	look.border_width_left = 3
	look.content_margin_top = 3
	look.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", look)
	var l := _line(_broken(text, UITheme.FONT_BODY, letters, room - 24.0), UITheme.FONT_BODY, letters)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(l)
	p.size = p.get_combined_minimum_size()
	return p


## The text in lines that are no longer than `width`.
static func _broken(text: String, font: Font, letters: int, width: float) -> String:
	var lines := PackedStringArray([""])
	for word in text.split(" "):
		var longer := (lines[-1] + " " + word) if lines[-1] != "" else word
		if lines[-1] != "" and _long(font, longer, letters) > width:
			lines.append(word)
		else:
			lines[-1] = longer
	return "\n".join(lines)


static func _long(font: Font, text: String, letters: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x


static func _line(text: String, font: Font, letters: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", letters)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _draw() -> void:
	var k := _art.get_width() / (END * 2.0 + MID)  # the picture is larger than it is shown
	var between := wide - END * 2.0
	var n := maxi(1, roundi(between / MID))
	for i in n:
		draw_texture_rect_region(_art, Rect2(END + between / n * i, 0, between / n, HIGH), Rect2(END * k, 0, MID * k, HIGH * k))
	draw_texture_rect_region(_art, Rect2(0, 0, END, HIGH), Rect2(0, 0, END * k, HIGH * k))
	draw_texture_rect_region(_art, Rect2(wide - END, 0, END, HIGH), Rect2((END + MID) * k, 0, END * k, HIGH * k))
	if icon != null:
		var s := icon.get_size() * ICON / maxf(icon.get_width(), icon.get_height())
		draw_texture_rect(icon, Rect2(Vector2(wide / 2.0, TOP + 5.0 - ICON / 2.0) - s / 2.0, s), false)
