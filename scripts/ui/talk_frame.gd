class_name TalkFrame
extends StyleBox
## The big frames (assets/ui/kit, see tools/ui_kit.py), stretched to their
## panel without blurring, with one dark plate inside.
##   slim   a thin strip of oak: conversations and story pages
##   oak    boards held with iron: the menus
##   royal  dark stone, gold scrolls, rubies and a crown: the king's people

const OAK := preload("res://assets/ui/kit/oak_frame.png")
const OAK_CAP := Vector2(60, 52)  # the corners, which are never stretched
const SLIM := preload("res://assets/ui/kit/slim_frame.png")
const SLIM_CAP := Vector2(24, 22)
const ROYAL := preload("res://assets/ui/kit/talk_frame.png")
const ROYAL_CAP := Vector2(95, 45)
const CROWN := preload("res://assets/ui/kit/talk_crown.png")

var top_color := Color(0.095, 0.092, 0.105, 0.98)
var foot_color := Color(0.03, 0.03, 0.04, 0.98)
var royal := false
var slim := false


static func create(pad_left := 44.0, pad_top := 40.0, pad_right := 44.0, pad_bottom := 36.0, kings := false) -> TalkFrame:
	var f := TalkFrame.new()
	f.content_margin_left = pad_left
	f.content_margin_top = pad_top
	f.content_margin_right = pad_right
	f.content_margin_bottom = pad_bottom
	f.royal = kings
	if not kings:
		f.top_color = Color(0.105, 0.088, 0.078, 0.98)
		f.foot_color = Color(0.045, 0.037, 0.034, 0.98)
	return f


static func talk(pad_x := 28.0, pad_y := 24.0) -> TalkFrame:
	var f := create(pad_x, pad_y, pad_x, pad_y)
	f.slim = true
	return f


func _draw(item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	for i in 4:  # a soft shadow all round
		RenderingServer.canvas_item_add_rect(item, r.grow(-4.0 + i * 3.0), Color(0, 0, 0, 0.12))
	var p := r.grow(-4.0 if slim else -25.0)
	RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([p.position, Vector2(p.end.x, p.position.y), p.end, Vector2(p.position.x, p.end.y)]),
		PackedColorArray([top_color, top_color, foot_color, foot_color]))
	if slim:
		_nine(item, r, SLIM, SLIM_CAP)
		return
	if not royal:
		_nine(item, r, OAK, OAK_CAP)
		return
	_nine(item, r, ROYAL, ROYAL_CAP)
	var c := CROWN.get_size()
	RenderingServer.canvas_item_add_texture_rect(item, Rect2(Vector2(roundf(r.get_center().x - c.x / 2.0), r.position.y), c), CROWN.get_rid())


static func _nine(item: RID, r: Rect2, tex: Texture2D, cap: Vector2, tint := Color.WHITE) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, r, Rect2(Vector2.ZERO, tex.get_size()), tex.get_rid(), cap, cap,
		RenderingServer.NINE_PATCH_TILE_FIT, RenderingServer.NINE_PATCH_TILE_FIT, false, tint)
