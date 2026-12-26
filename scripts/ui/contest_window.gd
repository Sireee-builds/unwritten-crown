class_name ContestWindow
extends Control
## The window of the festival contests: the rules, the three that are played inside it
## (dance, fireworks, apples), and how it went.

signal closed

const WIDE := 700.0
const TINTS := [Color("c98352"), Color("c3ccd6"), Color("e8b94c")]  # bronze, silver, gold

var world: Node
var id := ""
var stage: ContestStage
var _panel: PanelContainer
var _head: HBoxContainer  # only while one is played
var _title: Label
var _count: Label
var _body: VBoxContainer
var _wait := 0.0
var _number: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)
	_panel = PanelContainer.new()
	UIBuild.window_frame(_panel, 22.0)
	middle.add_child(_panel)
	UIBuild.fit_screen(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_panel.add_child(box)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 14)
	box.add_child(_head)
	_title = UIBuild.label("", &"HeadingLabel")
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_head.add_child(_title)
	_count = UIBuild.label("", &"HeadingLabel")
	_head.add_child(_count)
	var x := UIBuild.close_button(func() -> void: closed.emit())
	_head.add_child(x)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	box.add_child(_body)


# --- the three pages ------------------------------------------------------------------
func open(which: String) -> void:
	id = which
	var s := Contests.spec(id)
	_clean(s.name)
	_head.visible = false
	var why := Contests.closed(world, id)
	_body.add_child(_painting(s.name, 128.0))
	_body.add_child(_text(s.rules if why == "" else why, 16, Palette.BONE, WIDE - 70.0))
	_body.add_child(_medals(int(Contests.book(id).get("best", 0))))
	_body.add_child(_prize())
	var row := _buttons()
	if why == "":
		_button(row, "Begin", true, begin)
	_button(row, "Not now" if why == "" else "Farewell", false, func() -> void: closed.emit())
	visible = true


func begin() -> void:
	if Contests.closed(world, id) != "" or Contests.run_by(world, Contests.spec(id).host) != id:
		closed.emit()
		return
	if Contests.spec(id).where == "world":
		closed.emit()
		Contests.begin(world, id)
		return
	_clean(Contests.spec(id).name)
	var frame := PanelContainer.new()
	var line := StyleBoxFlat.new()
	line.bg_color = Color.BLACK
	line.border_color = Color(Palette.GOLD, 0.7)
	line.set_border_width_all(2)
	line.set_content_margin_all(2)
	frame.add_theme_stylebox_override("panel", line)
	_body.add_child(frame)
	var back := TextureRect.new()
	back.texture = load("res://assets/codex/festivals/%s.png" % id)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(back)
	stage = ContestStage.create(id)
	frame.add_child(stage)
	stage.done.connect(func(result: int) -> void: show_result(id, result))
	_number = Label.new()
	_number.add_theme_font_override("font", UITheme.FONT_HEADING)
	_number.add_theme_font_size_override("font_size", 120)
	_number.add_theme_color_override("font_color", Palette.GOLD)
	_number.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.04))
	_number.add_theme_constant_override("outline_size", 14)
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_number)
	world.hud.set_playing("game")
	_wait = 3.0
	_number.text = "3"
	AudioManager.play_sfx(&"ui_confirm")


func show_result(which: String, result: int) -> void:
	id = which
	var s := Contests.spec(id)
	var got := Contests.settle(id, result)
	world.hud.set_playing("")
	_clean(s.name)
	_head.visible = false
	var metal: int = got.medal
	_body.add_child(_painting(s.name, 96.0))
	_body.add_child(_trophy(metal))
	# what was done, and what it brings, side by side under the ribbon
	var facts := HBoxContainer.new()
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_theme_constant_override("separation", 14)
	facts.add_child(_fact("Your result", _said(s, mini(result, int(s.of)))))
	if metal > 0:
		facts.add_child(_fact("Reward", "%d gold" % got.gold if got.gold > 0 else "Paid already today", got.gold > 0))
	if metal < 3:
		facts.add_child(_fact("For %s" % Contests.METALS[metal + 1].to_lower(), _wanted(s, metal)))
	_body.add_child(facts)
	if got.prize:
		_body.add_child(_prize(true))
	elif metal > 0 and got.gold == 0:
		_body.add_child(_text("The gold for this medal is paid once a day. A better medal pays the difference.", 14, Palette.MUTED_TEXT, WIDE - 70.0))
	elif metal == 0:
		_body.add_child(_text("You may try again as often as you like.", 14, Palette.MUTED_TEXT, WIDE - 70.0))
	var row := _buttons()
	if Contests.closed(world, id) == "" and world.festival != null and world.festival.is_dancing():
		_button(row, "Once more", metal < 3, begin)
	_button(row, "Done", metal == 3, func() -> void: closed.emit())
	AudioManager.play_sfx(&"quest_complete" if metal > 0 else &"ui_back")
	visible = true


func shut() -> void:
	visible = false
	_clean("")


func is_playing() -> bool:
	return stage != null


# --- what they are made of ------------------------------------------------------------
func _clean(title: String) -> void:
	stage = null
	_number = null
	_wait = 0.0
	_count.text = ""
	_title.text = title
	_head.visible = true
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_panel.reset_size.call_deferred()


static func _picture(name: String, side: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Contests.picture(name)
	t.custom_minimum_size = Vector2(side, side)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## What a medal takes, in words.
static func _wanted(s: Dictionary, i: int) -> String:
	return _said(s, int(s.marks[i]))


static func _said(s: Dictionary, result: int) -> String:
	if s.name == "Light the Lanterns":
		return "8 of 8, a third left" if result > 8 else "%d of 8 lanterns" % result
	return s.counts % result


## The festival's painting across the top, with the name of the contest on the banner of
## the quest tab hanging from its lower edge, and the X in its corner.
func _painting(title: String, tall: float) -> Control:
	var all := Control.new()
	all.custom_minimum_size = Vector2(WIDE, tall + 22.0)
	var pic := TextureRect.new()
	var cut := AtlasTexture.new()
	cut.atlas = load("res://assets/codex/festivals/%s.png" % id)
	var k := cut.atlas.get_width() / WIDE
	cut.region = Rect2(0, 76, cut.atlas.get_width(), tall * k)
	pic.texture = cut
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_SCALE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.size = Vector2(WIDE, tall)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(pic)
	var edge := Panel.new()
	var line := StyleBoxFlat.new()
	line.draw_center = false
	line.border_color = Color(Palette.GOLD, 0.65)
	line.set_border_width_all(2)
	edge.add_theme_stylebox_override("panel", line)
	edge.size = pic.size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(edge)
	var banner := TextureRect.new()
	banner.texture = Art.codex("ui/banner.png")
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_SCALE
	banner.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	banner.size = Vector2(388, 56)
	banner.position = Vector2((WIDE - banner.size.x) / 2.0, tall - 34.0)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	all.add_child(banner)
	var words := _words(title, 24, Color("f3e3bd"))
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_bottom = -4
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_child(words)
	var x := UIBuild.close_button(func() -> void: closed.emit())
	x.name = "Close"
	all.add_child(x)
	x.position = Vector2(WIDE - x.get_combined_minimum_size().x - 8.0, 8.0)
	return all


static func _words(text: String, big: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UITheme.FONT_HEADING)
	l.add_theme_font_size_override("font_size", big)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _text(text: String, big: int, color: Color, wide := 0.0) -> Label:
	var l := UIBuild.label(text, &"", wide > 0.0)
	l.custom_minimum_size.x = wide
	l.add_theme_font_size_override("font_size", big)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _card(edge: Color, thick := 1, pad := 10.0) -> PanelContainer:
	var card := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("16131a").lerp(edge, 0.05)
	box.border_color = edge
	box.set_border_width_all(thick)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(pad)
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 4
	card.add_theme_stylebox_override("panel", box)
	return card


## A number of gold with its coins, in the middle.
static func _gold(text: String, big := 17) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.add_child(UIBuild.icon("icons/gold", big + 6.0))
	row.add_child(_words(text, big, Palette.GOLD))
	return row


func _medals(best: int) -> Control:
	var s := Contests.spec(id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	for i in 3:
		var tint: Color = TINTS[i]
		var card := _card(tint if best > i else Color(tint, 0.55), 2 if best > i else 1)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.x = (WIDE - 28.0) / 3.0
		row.add_child(card)
		var inner := VBoxContainer.new()
		inner.add_theme_constant_override("separation", 5)
		card.add_child(inner)
		inner.add_child(_words(Contests.METALS[i + 1], 18, tint))
		inner.add_child(_picture("medal_%d" % (i + 1), 74.0))
		var goal := _text(_wanted(s, i), 15, Palette.BONE, (WIDE - 28.0) / 3.0 - 24.0)
		goal.size_flags_vertical = Control.SIZE_EXPAND_FILL
		goal.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		inner.add_child(goal)
		var rule := ColorRect.new()
		rule.color = Color(tint, 0.35)
		rule.custom_minimum_size.y = 1
		inner.add_child(rule)
		inner.add_child(_gold("%d gold" % Contests.pay(i + 1)))
		if best > i:
			inner.add_child(_text("Won", 13, Color("9fd08a")))
	return row


## The medal in front of slow rays of light, over a ribbon that says which it is.
func _trophy(metal: int) -> Control:
	var all := Control.new()
	all.custom_minimum_size = Vector2(WIDE, 214.0 if metal > 0 else 176.0)
	var middle := WIDE / 2.0
	var side := 132.0 if metal > 0 else 96.0
	if metal > 0:
		var rays := Rays.new()
		rays.tint = TINTS[metal - 1]
		rays.position = Vector2(middle, 72.0)
		all.add_child(rays)
	var pic := _picture("medal_%d" % maxi(metal, 1), side)
	pic.size = Vector2(side, side)
	pic.position = Vector2(middle - side / 2.0, 6.0)
	if metal == 0:
		pic.modulate = Color(0.32, 0.32, 0.36, 0.9)
	all.add_child(pic)
	var ribbon := TextureRect.new()
	ribbon.texture = Art.codex("kit/ui/level_up_banner.png")
	ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ribbon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ribbon.size = Vector2(360, 96)
	ribbon.position = Vector2(middle - 180.0, all.custom_minimum_size.y - 98.0)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.visible = metal > 0
	all.add_child(ribbon)
	var words := _words("%s medal" % Contests.METALS[metal] if metal > 0 else "No medal this time", 26 if metal > 0 else 28, Color("fff0c8") if metal > 0 else Palette.BONE)
	words.size = Vector2(WIDE, 40)
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.position = Vector2(0, ribbon.position.y + 28.0) if metal > 0 else Vector2(0, 118)
	all.add_child(words)
	if metal > 0:
		pic.pivot_offset = pic.size / 2.0
		pic.scale = Vector2.ONE * 1.35
		pic.create_tween().tween_property(pic, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return all


func _fact(head: String, text: String, gold := false) -> Control:
	var card := _card(Color(Palette.GOLD, 0.45), 1, 9.0)
	card.custom_minimum_size.x = 210.0
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(inner)
	inner.add_child(_text(head, 13, Palette.MUTED_TEXT))
	inner.add_child(_gold(text) if gold else _text(text, 17, Palette.BONE))
	return card


func _prize(won := false) -> Control:
	var p: Dictionary = Contests.spec(id).prize
	var mine := Contests.has_prize(id)
	var card := _card(Color(Palette.GOLD, 0.9 if won or mine else 0.5), 2 if won else 1, 10.0)
	card.custom_minimum_size.x = WIDE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var slot := TextureRect.new()
	slot.texture = Art.codex("ui/slot.png")
	slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	slot.custom_minimum_size = Vector2(78, 78)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(slot)
	var pic := _picture(p.id, 0.0)
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	slot.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 3)
	row.add_child(words)
	var above := "New in your collection book" if won else "Yours for good" if mine else "Prize for your first gold medal"
	for line: Array in [[above, 13, Color("9fd08a") if won or mine else Palette.MUTED_TEXT, false], [p.name, 21, Palette.GOLD, true], [p.text if won else "%s, for good" % p.words, 14 if won else 15, Palette.BONE, false]]:
		var l := _words(line[0], line[1], line[2]) if line[3] else _text(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(l)
	if won:
		var plus := _card(Color("9fd08a", 0.7), 1, 10.0)
		plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus.add_child(_text(p.words, 16, Color("b9e3a4")))
		row.add_child(plus)
	return card


func _buttons() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	_body.add_child(row)
	return row


func _button(row: Control, text: String, main: bool, does: Callable) -> void:
	var b := UIBuild.button(text, 220.0, main)
	b.name = text.replace(" ", "")
	b.pressed.connect(does)
	row.add_child(b)


## Light behind a medal, turning slowly.
class Rays extends Control:
	var tint := Color.WHITE
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for i in 7:
			draw_circle(Vector2.ZERO, 26.0 + 9.0 * i, Color(tint, 0.045), true, -1.0, true)
		for i in 14:
			var a := _t * 0.18 + TAU * i / 14.0
			var far := 116.0 if i % 2 == 0 else 88.0
			var here := Color(tint, 0.20)
			var gone := Color(tint, 0.0)
			draw_polygon(PackedVector2Array([Vector2.from_angle(a - 0.02) * 20.0, Vector2.from_angle(a - 0.085) * far, Vector2.from_angle(a + 0.085) * far, Vector2.from_angle(a + 0.02) * 20.0]), PackedColorArray([here, gone, gone, here]))


# --- while one is played --------------------------------------------------------------
func _process(delta: float) -> void:
	if not visible or stage == null:
		return
	if _wait > 0.0:
		var before := ceili(_wait)
		_wait -= delta
		if _wait <= 0.0:
			_number.text = ""
			AudioManager.play_sfx(&"quest_accept")
			stage.go()
		elif ceili(_wait) != before:
			AudioManager.play_sfx(&"ui_confirm")
			_number.text = str(ceili(_wait))
	var s := stage.standing()
	_count.text = s[0] + ("" if s[1] == "" else "     " + s[1])


## Before everything else on the screen, so that arrows do not walk through buttons.
func _input(event: InputEvent) -> void:
	if visible and stage != null and stage.key(event):
		get_viewport().set_input_as_handled()
