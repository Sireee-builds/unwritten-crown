class_name Contest
extends Node2D
## A festival contest played out in the world: Blossom Hunt, Light the Lanterns and the
## Straw King. It counts down, shows how it stands at the top of the screen and tells the
## HUD the result. Escape, or the X beside it, ends it at any time.

const WAIT := 3.0  # seconds before it begins
const BAR := Color("d9a441")

var id := ""
var spec: Dictionary
var world: Node
var wait := WAIT
var left := 0.0  # seconds
var over := false
var _panel: PanelContainer
var _count: Label
var _words: Label
var _bar: ProgressBar
var _big: Label
var _signs: Control


func _ready() -> void:
	name = "Contest"
	add_to_group("contest")
	left = float(spec.get("seconds", 0))
	_build()
	world.hud.set_playing("fight" if id == "harvest" else "game")
	_prepare()
	_show()


# --- what each of them does -----------------------------------------------------------
func _prepare() -> void:
	pass


func _go() -> void:
	pass


## One step while it runs.
func _play(_delta: float) -> void:
	pass


## How it stands: [what is counted, a few words, how full the bar is].
func _standing() -> Array:
	return ["", "", 0.0]


## Puts everything away again.
func _clear() -> void:
	pass


## What the signs at the edge of the screen point to: [[place, picture], ...]. The hero
## has no map while it runs.
func marks() -> Array:
	return []


## The hero has fallen. True when the contest takes care of it.
func takes_fall() -> bool:
	return false


# --- the same for all -----------------------------------------------------------------
func is_on() -> bool:
	return wait <= 0.0 and not over


func _physics_process(delta: float) -> void:
	if over:
		return
	if wait > 0.0:
		var before := ceili(wait)
		wait -= delta
		if wait <= 0.0:
			AudioManager.play_sfx(&"quest_accept")
			_shout("Go!")
			_go()
		elif ceili(wait) != before:
			_count_down()
	else:
		_play(delta)
	if not over:
		_show()


func _count_down() -> void:
	AudioManager.play_sfx(&"ui_confirm")
	_shout(str(ceili(wait)))


func stop() -> void:
	if over:
		return
	world.hud.toast("%s: ended. Nothing is lost." % spec.name)
	_end()


func finish(result: int) -> void:
	if over:
		return
	_end()
	world.hud.show_contest_result(id, result)


func _end() -> void:
	over = true
	_clear()
	world.contest = null
	world.hud.set_playing("")
	_panel.queue_free()
	_big.queue_free()
	_signs.queue_free()
	queue_free()


func _exit_tree() -> void:
	if world != null and is_instance_valid(world) and world.contest == self:
		world.contest = null
	for c: Variant in [_panel, _big, _signs]:
		if is_instance_valid(c):
			c.queue_free()


func _build() -> void:
	var root: Control = world.hud._root
	_panel = PanelContainer.new()
	UIBuild.window_frame(_panel, 15.0)
	_panel.custom_minimum_size.x = 540
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_panel.add_child(row)
	var slot := TextureRect.new()
	slot.texture = Art.codex("ui/slot.png")
	slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot.custom_minimum_size = Vector2(64, 64)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slot)
	var prize := ContestWindow._picture(spec.prize.id, 0.0)
	prize.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 7)
	slot.add_child(prize)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 5)
	row.add_child(words)
	var top := HBoxContainer.new()
	words.add_child(top)
	var title: Label = world.hud._heading(spec.name, 19, Palette.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_count = world.hud._heading("", 19, Palette.BONE)
	top.add_child(_count)
	_bar = _new_bar(BAR)
	words.add_child(_bar)
	_words = world.hud._small("", Palette.BONE, 14)
	words.add_child(_words)
	_more(words)
	var x := UIBuild.close_button(stop)
	x.name = "EndContest"
	x.tooltip_text = "End the contest"
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(x)
	root.add_child(_panel)
	root.move_child(_panel, world.hud._journal.get_index())
	_panel.resized.connect(_place)
	root.resized.connect(_place)
	_place()
	_signs = Signs.new()
	_signs.of = self
	root.add_child(_signs)
	root.move_child(_signs, _panel.get_index())
	_big = Label.new()
	_big.add_theme_font_override("font", UITheme.FONT_HEADING)
	_big.add_theme_font_size_override("font_size", 64)
	_big.add_theme_color_override("font_color", Palette.GOLD)
	_big.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.04))
	_big.add_theme_constant_override("outline_size", 12)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.offset_bottom = -170
	_big.modulate.a = 0.0
	root.add_child(_big)
	root.move_child(_big, world.hud._journal.get_index())
	_count_down()


## Room for one more line in the panel.
func _more(_words_box: VBoxContainer) -> void:
	pass


func _new_bar(tint: Color) -> ProgressBar:
	var b: ProgressBar = world.hud._bar(tint, 200.0, 15.0)
	b.max_value = 1.0
	b.step = 0.0
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _place() -> void:
	if is_instance_valid(_panel) and _panel.is_inside_tree():
		_panel.position = Vector2(roundf((world.hud._root.size.x - _panel.size.x) / 2.0), 10.0)


func _shout(what: String, size := 64) -> void:
	_big.text = what
	_big.add_theme_font_size_override("font_size", size)
	var tw := _big.create_tween()
	tw.tween_property(_big, "modulate:a", 0.0, 0.85 if size > 50 else 1.6).from(1.0).set_ease(Tween.EASE_IN)


func _show() -> void:
	var s := _standing()
	_count.text = s[0]
	_words.text = s[1]
	_bar.value = clampf(s[2], 0.0, 1.0)


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(ceilf(seconds)) / 60, int(ceilf(seconds)) % 60]


## Around the edge of the screen: what is still to be found, and which way it lies.
class Signs extends Control:
	const EDGE := 58.0
	const TOP := 172.0

	var of: Contest

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(of) or of.over or of.world.hud.is_modal():
			return
		var to_screen: Transform2D = of.world.get_viewport().get_canvas_transform()
		var free := Rect2(EDGE, TOP, size.x - 2.0 * EDGE, size.y - TOP - EDGE)
		var middle := size / 2.0
		var beat := 1.0 + 0.06 * sin(Time.get_ticks_msec() / 200.0)
		for m: Array in of.marks():
			var at: Vector2 = to_screen * (m[0] as Vector2)
			if Rect2(20, 70, size.x - 40, size.y - 90).has_point(at):
				continue
			var way := at - middle
			var k := minf(absf((free.size.x / 2.0) / way.x) if way.x != 0.0 else INF, absf((free.end.y - middle.y if way.y > 0.0 else middle.y - free.position.y) / way.y) if way.y != 0.0 else INF)
			var spot := middle + way * k
			var dir := way.normalized()
			var side := dir.orthogonal()
			var tip := spot + dir * 43.0 * beat
			draw_colored_polygon(PackedVector2Array([tip, spot + dir * 22.0 + side * 13.0, spot + dir * 22.0 - side * 13.0]), Palette.GOLD)
			draw_circle(spot, 26.0, Color(0.03, 0.02, 0.04, 0.9), true, -1.0, true)
			draw_arc(spot, 25.0, 0.0, TAU, 40, Palette.GOLD, 2.5, true)
			draw_texture_rect(m[1], Rect2(spot - Vector2(17, 17), Vector2(34, 34)), false)
