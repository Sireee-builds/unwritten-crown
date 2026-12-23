class_name ButtonBox
extends StyleBox
## The frame of a text button, drawn to the button's own size instead of
## stretched from a picture, so it looks the same on a short button and a long
## one: a dark plate with cut corners, a metal edge, a fine inner line and a
## small stud on each side.

const CUT := 8.0

var edge := Color.WHITE
var plate := Color.BLACK
var stud := Color.WHITE
var glow := 0.0


static func create(edge_color: Color, plate_color: Color, stud_color: Color, light := 0.0) -> ButtonBox:
	var b := ButtonBox.new()
	b.edge = edge_color
	b.plate = plate_color
	b.stud = stud_color
	b.glow = light
	b.content_margin_left = 18
	b.content_margin_right = 18
	b.content_margin_top = 7
	b.content_margin_bottom = 7
	return b


func _draw(item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	if glow > 0.0:
		for i in 3:
			_fill(item, r.grow(2.0 + i * 2.0), CUT + 1.0 + i, Color(edge, glow * (0.16 - i * 0.045)))
	_fill(item, Rect2(r.position + Vector2(0, 2), r.size), CUT, Color(0, 0, 0, 0.45))  # a soft drop
	_fill(item, r, CUT, Palette.OBSIDIAN_DEEP.darkened(0.4))
	_fill(item, r.grow(-1.0), CUT - 0.5, edge)
	# the plate, lighter at the top as if lit from above
	var inner := r.grow(-3.0)
	var p := _corners(inner, CUT - 1.5)
	var shades := PackedColorArray()
	for v in p:
		shades.append(plate.lightened(0.10).lerp(plate.darkened(0.25), (v.y - inner.position.y) / maxf(inner.size.y, 1.0)))
	RenderingServer.canvas_item_add_polygon(item, p, shades)
	if r.size.y >= 28.0:
		_line(item, r.grow(-6.0), CUT - 3.0, Color(edge, 0.32))
	for x in [r.position.x + 1.5, r.end.x - 1.5]:
		var c := Vector2(x, r.get_center().y)
		_diamond(item, c, 6.5, Palette.OBSIDIAN_DEEP.darkened(0.4))
		_diamond(item, c, 5.0, edge)
		_diamond(item, c, 2.8, stud)


func _corners(r: Rect2, cut: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut),
		Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])


func _fill(item: RID, r: Rect2, cut: float, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, _corners(r, cut), PackedColorArray([color]))


func _line(item: RID, r: Rect2, cut: float, color: Color) -> void:
	var p := _corners(r, cut)
	p.append(p[0])
	RenderingServer.canvas_item_add_polyline(item, p, PackedColorArray([color]), 1.0, true)


func _diamond(item: RID, c: Vector2, s: float, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), PackedColorArray([color]))
