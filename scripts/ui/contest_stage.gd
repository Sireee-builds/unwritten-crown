class_name ContestStage
extends Control
## The place inside the contest window where the dance, the fireworks and the apple bobbing
## are played. The window counts down, then the stage runs by itself until it says "done".

signal done(result: int)

const WIDE := Vector2(1180, 586)

var spec: Dictionary
var running := false
var points := 0
var tally: Array = []  # how each went so far, shown as a row of pictures: 1 won, 2 lost
var _flash := Color(0, 0, 0, 0)
var _shows: Array = []  # strips that are playing: [texture, frames, middle, size, colour, age, per second, turn]


static func create(id: String) -> ContestStage:
	var s: ContestStage = load({"ball": "res://scripts/ui/stage_dance.gd", "crown": "res://scripts/ui/stage_fireworks.gd", "apple": "res://scripts/ui/stage_apples.gd"}[id]).new()
	s.spec = Contests.spec(id)
	return s


func _ready() -> void:
	custom_minimum_size = WIDE
	size = WIDE
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Shown and still while the window counts down.
func go() -> void:
	running = true


## Plays a strip once, for example a burst or a splash.
func show_strip(name: String, frames: int, middle: Vector2, wide: float, color := Color.WHITE, fast := 14.0, turn := 0.0) -> void:
	_shows.append([Contests.picture(name), frames, middle, wide, color, 0.0, fast, turn])


## The whole picture lights up for a moment.
func flash(color: Color) -> void:
	_flash = color


## Moves on what the base looks after. Each stage calls it once a frame.
func tick(delta: float) -> void:
	_flash.a = maxf(0.0, _flash.a - delta * 1.6)
	for s: Array in _shows:
		s[5] += delta * s[6]
	_shows = _shows.filter(func(s: Array) -> bool: return s[5] < s[1])


func draw_strips() -> void:
	for s: Array in _shows:
		var tex: Texture2D = s[0]
		var cell := Vector2(tex.get_width() / float(s[1]), tex.get_height())
		var side: Vector2 = cell * s[3] / cell.x
		draw_set_transform(s[2], s[7])
		draw_texture_rect_region(tex, Rect2(-side / 2.0, side), Rect2(int(s[5]) * cell.x, 0, cell.x, cell.y), s[4])
	draw_set_transform(Vector2.ZERO)


## One frame of a strip.
func draw_frame(tex: Texture2D, frames: int, i: int, box: Rect2, color := Color.WHITE) -> void:
	var w := tex.get_width() / float(frames)
	draw_texture_rect_region(tex, box, Rect2(i * w, 0, w, tex.get_height()), color)


func draw_flash() -> void:
	if _flash.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), _flash)


## A dark plate along the top with one small picture for each try.
func draw_tally(tex: Texture2D, total: int, side := 30.0, part := Rect2()) -> void:
	var step := side + 9.0
	var wide := step * total + 26.0
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.05, 0.04, 0.07, 0.78)
	plate.border_color = Color(Palette.GOLD, 0.6)
	plate.set_border_width_all(2)
	plate.border_width_top = 0
	plate.corner_radius_bottom_left = 12
	plate.corner_radius_bottom_right = 12
	draw_style_box(plate, Rect2((size.x - wide) / 2.0, -2, wide, side + 20.0))
	if part.size == Vector2.ZERO:
		part = Rect2(Vector2.ZERO, tex.get_size())
	var shown := part.size * side / maxf(part.size.x, part.size.y)
	for i in total:
		var how: int = tally[i] if i < tally.size() else 0
		var at := Vector2((size.x - wide) / 2.0 + 13.0 + step * (i + 0.5), 8.0 + side / 2.0)
		draw_texture_rect_region(tex, Rect2(at - shown / 2.0, shown), part, Color.WHITE if how == 1 else Color(0.5, 0.46, 0.54, 0.75) if how == 0 else Color(0.55, 0.16, 0.14, 0.8))
		if how == 2:
			for w in [Vector2(1, 1), Vector2(1, -1)]:
				draw_line(at - w * side * 0.32, at + w * side * 0.32, Color("e0604a"), 3.0, true)


## A key. True when the stage has a use for it.
func key(_event: InputEvent) -> bool:
	return false


## A finger or the mouse, in the stage's own measure.
func touched(_at: Vector2) -> void:
	pass


## At the top of the window: [what is counted, seconds left or ""].
func standing() -> Array:
	return ["", ""]


func finish() -> void:
	if running:
		running = false
		done.emit(points)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:  # a finger comes as one, too
		accept_event()
		if running:
			touched(event.position)


func word(at: Vector2, text: String, color: Color, big := 26) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UITheme.FONT_HEADING)
	l.add_theme_font_size_override("font_size", big)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.04))
	l.add_theme_constant_override("outline_size", 7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(260, 40)
	l.position = at - Vector2(130, 20)
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 34.0, 0.7).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)
