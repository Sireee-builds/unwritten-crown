class_name TalkFrame
extends StyleBox
## The frame of a conversation, drawn to its own size so it is sharp at any
## width: a dark plate that fades towards the foot, a gold edge with stepped
## corners, a fine inner line and a small jewel at each corner.

const CUT := 14.0

var edge := Palette.GOLD
var top_color := Color(0.115, 0.105, 0.125, 0.97)
var foot_color := Color(0.035, 0.035, 0.05, 0.97)
var jewel := Color(0.72, 0.16, 0.16)


static func create(pad_left := 30.0, pad_top := 22.0, pad_right := 30.0, pad_bottom := 20.0) -> TalkFrame:
	var f := TalkFrame.new()
	f.content_margin_left = pad_left
	f.content_margin_top = pad_top
	f.content_margin_right = pad_right
	f.content_margin_bottom = pad_bottom
	return f


func _draw(item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	for i in 5:  # a soft shadow all round
		_fill(item, r.grow(2.0 + i * 3.0), CUT + i, Color(0, 0, 0, 0.13))
	# one plate with lines on it, and no layers under it, so that nothing shows
	# through while the panel fades
	var p := _steps(r, CUT)
	var shades := PackedColorArray()
	for v in p:
		shades.append(top_color.lerp(foot_color, (v.y - r.position.y) / maxf(r.size.y, 1.0)))
	RenderingServer.canvas_item_add_polygon(item, p, shades)
	_ring(item, r.grow(-1.0), CUT, Color(0.02, 0.02, 0.03), 2.0)
	_ring(item, r.grow(-3.0), CUT, edge, 2.0)
	_ring(item, r.grow(-4.8), CUT - 0.5, Color(0.02, 0.02, 0.03), 1.5)
	var line := _steps(r.grow(-11.0), CUT - 4.0)
	line.append(line[0])
	RenderingServer.canvas_item_add_polyline(item, line, PackedColorArray([Color(edge, 0.30)]), 1.0, true)
	for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var at := c + (r.get_center() - c).sign() * (CUT * 0.62)
		_diamond(item, at, 7.5, Color(0.02, 0.02, 0.03))
		_diamond(item, at, 6.0, edge)
		_diamond(item, at, 3.2, jewel)


## A rectangle with a square step taken out of each corner.
static func _steps(r: Rect2, cut: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x - cut, a.y + cut), Vector2(b.x, a.y + cut),
		Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y),
		Vector2(a.x + cut, b.y - cut), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut), Vector2(a.x + cut, a.y + cut)])


static func _fill(item: RID, r: Rect2, cut: float, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, _steps(r, cut), PackedColorArray([color]))


static func _ring(item: RID, r: Rect2, cut: float, color: Color, width: float) -> void:
	var p := _steps(r, cut)
	p.append(p[0])
	p.append(p[1])  # past the start, so the first corner is closed too
	RenderingServer.canvas_item_add_polyline(item, p, PackedColorArray([color]), width)


static func _diamond(item: RID, c: Vector2, s: float, color: Color) -> void:
	RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)]), PackedColorArray([color]))
