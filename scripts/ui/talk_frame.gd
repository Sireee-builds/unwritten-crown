class_name TalkFrame
extends StyleBox
## The frame of a conversation: dark stone with gold scrolls, a ruby at each
## corner and a crown on top (assets/ui/kit, see tools/ui_kit.py), stretched to
## its panel without blurring. The inside is one dark plate.

const FRAME := preload("res://assets/ui/kit/talk_frame.png")
const CROWN := preload("res://assets/ui/kit/talk_crown.png")
const FACE := preload("res://assets/ui/kit/face_frame.png")
const CAP := Vector2(95, 45)  # the corners, which are never stretched
const FACE_CAP := Vector2(84, 84)

var top_color := Color(0.095, 0.092, 0.105, 0.98)
var foot_color := Color(0.03, 0.03, 0.04, 0.98)
var portrait := false  # the frame round a face, with nothing inside


static func create(pad_left := 44.0, pad_top := 40.0, pad_right := 44.0, pad_bottom := 36.0) -> TalkFrame:
	var f := TalkFrame.new()
	f.content_margin_left = pad_left
	f.content_margin_top = pad_top
	f.content_margin_right = pad_right
	f.content_margin_bottom = pad_bottom
	return f


static func for_face() -> TalkFrame:
	var f := create()
	f.portrait = true
	return f


func _draw(item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	if portrait:
		_nine(item, r, FACE, FACE_CAP)
		return
	for i in 4:  # a soft shadow all round
		RenderingServer.canvas_item_add_rect(item, r.grow(-4.0 + i * 3.0), Color(0, 0, 0, 0.12))
	var p := r.grow(-25.0)
	RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([p.position, Vector2(p.end.x, p.position.y), p.end, Vector2(p.position.x, p.end.y)]),
		PackedColorArray([top_color, top_color, foot_color, foot_color]))
	_nine(item, r, FRAME, CAP)
	var c := CROWN.get_size()
	RenderingServer.canvas_item_add_texture_rect(item, Rect2(Vector2(roundf(r.get_center().x - c.x / 2.0), r.position.y), c), CROWN.get_rid())


static func _nine(item: RID, r: Rect2, tex: Texture2D, cap: Vector2, tint := Color.WHITE) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, r, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(), cap, cap,
		RenderingServer.NINE_PATCH_TILE_FIT, RenderingServer.NINE_PATCH_TILE_FIT, false, tint)
