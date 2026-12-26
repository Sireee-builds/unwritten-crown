class_name BookPage
extends HBoxContainer
## A page of the character window with groups on the left and what belongs to the chosen
## one on the right: the achievements and the collection.

const TALL := 500.0
static var _chosen := {}  # page -> group; stays while the game runs

var group := ""
var _side: VBoxContainer  # the right half
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _tabs := {}


## Which group shows first when the page is opened next.
static func turn_to(page: String, to: String) -> void:
	_chosen[page] = to


# --- what each of them says about itself

func title() -> String:
	return ""


func groups() -> Array:
	return []


## How many of a group one has, and how many there are; of all with "".
func count(_group := "") -> Vector2i:
	return Vector2i.ZERO


func fill(_group: String) -> void:
	pass


# --- the same for both

func _ready() -> void:
	add_theme_constant_override("separation", 16)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 236
	left.add_theme_constant_override("separation", 6)
	add_child(left)
	left.add_child(_total())
	for g: Dictionary in groups():
		var b := _group_button(g)
		_tabs[g.id] = b
		left.add_child(b)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 8)
	add_child(_side)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(700, TALL)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 6)
	_scroll.add_child(_rows)
	_more()
	show_group(_chosen.get(title(), groups()[0].id))


func _more() -> void:
	pass


## "item:wood", "kingdom/crest_fields" or a painted picture.
static func picture(icon: String) -> Texture2D:
	if icon.begins_with("item:"):
		return Art.item_icon(icon.trim_prefix("item:"))
	if icon.begins_with("collection/"):
		return load("res://assets/%s.png" % icon) as Texture2D
	if icon.begins_with("kingdom/"):
		return load("res://assets/ui/%s.png" % icon) as Texture2D
	return Art.codex(icon + ".png")


static func _icon(icon: String, side: float) -> TextureRect:
	var r := TextureRect.new()
	r.texture = picture(icon)
	r.texture_filter = Art.filter_for(r.texture)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(side, side)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func _text(words: String, size: int, color: Color) -> Label:
	var l := UIBuild.label(words)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func _bar(value: float, most: float, tall := 6.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = tall
	bar.max_value = maxf(1.0, most)
	bar.value = value
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [["background", Color(Palette.OBSIDIAN_DEEP, 0.9)], ["fill", Palette.GOLD]]:
		var look := StyleBoxFlat.new()
		look.bg_color = part[1]
		look.set_corner_radius_all(3)
		bar.add_theme_stylebox_override(part[0], look)
	return bar


## A picture beside the title, or "".
func emblem() -> String:
	return ""


func _total() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var all := count()
	var line := HBoxContainer.new()
	if emblem() != "":
		line.add_child(_icon(emblem(), 40.0))
	var words := UIBuild.label(title(), &"GoldLabel")
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	line.add_child(_text("%d of %d" % [all.x, all.y], 15, Palette.BONE))
	box.add_child(line)
	box.add_child(_bar(all.x, all.y, 8.0))
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	box.add_child(gap)
	return box


func _group_button(g: Dictionary) -> Button:
	var b := Button.new()
	b.custom_minimum_size.y = 46
	b.set_meta("key", "group_" + str(g.id))
	AudioManager.wire_button(b)
	b.pressed.connect(show_group.bind(str(g.id)))
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 10
	line.offset_right = -12
	line.add_theme_constant_override("separation", 10)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(_icon(g.icon, 26))
	var name_shown := _text(g.name, 15, Palette.BONE)
	name_shown.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_shown)
	var has := count(g.id)
	line.add_child(_text("%d / %d" % [has.x, has.y], 13, Palette.MUTED_TEXT))
	b.add_child(line)
	return b


static func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func show_group(which: String) -> void:
	group = which
	_chosen[title()] = which
	for id: String in _tabs:
		for state in ["normal", "hover", "pressed", "focus"]:
			var here := id == which
			var style := _box(Color(Palette.GOLD, 0.12) if here else Color(0, 0, 0, 0.3), Palette.GOLD if here else Color(Palette.SILVER, 0.55) if state in ["hover", "focus"] else Color(Palette.ASHEN, 0.7))
			style.draw_center = state != "focus"
			_tabs[id].add_theme_stylebox_override(state, style)
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	fill(which)
	_scroll.scroll_vertical = 0


func focus() -> void:
	_tabs[group].grab_focus()


static func _number(n: int) -> String:
	var s := str(n)
	return s if n < 1000 else s.left(-3) + "," + s.right(3)
