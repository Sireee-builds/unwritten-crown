class_name PlateBox
extends StyleBox
## The plate of a text button (assets/ui/kit/button_*.png): ends that keep
## their shape, and a middle as long as the words need. Its light, when it is
## chosen, is a picture in the plate's own shape laid behind it (glow_*.png).
## A button too small for the drawn plate gets the plain one of ButtonBox.

const KINDS := {  # plate, its light, the end that is never stretched
	"gold": [preload("res://assets/ui/kit/button_gold.png"), preload("res://assets/ui/kit/glow_gold.png"), Vector2(46, 14)],
	"steel": [preload("res://assets/ui/kit/button_steel.png"), preload("res://assets/ui/kit/glow_steel.png"), Vector2(46, 14)],
	"pay": [preload("res://assets/ui/kit/button_pay.png"), preload("res://assets/ui/kit/glow_pay.png"), Vector2(46, 14)],
	"fight": [preload("res://assets/ui/kit/button_fight.png"), preload("res://assets/ui/kit/glow_fight.png"), Vector2(46, 14)],
	"oak": [preload("res://assets/ui/kit/button_oak.png"), preload("res://assets/ui/kit/glow_oak.png"), Vector2(30, 16)],
	"iron": [preload("res://assets/ui/kit/button_iron.png"), preload("res://assets/ui/kit/glow_iron.png"), Vector2(30, 16)],
	"tree": [preload("res://assets/ui/kit/button_tree.png"), preload("res://assets/ui/kit/glow_tree.png"), Vector2(33, 22)],
	"tree_main": [preload("res://assets/ui/kit/button_tree_main.png"), preload("res://assets/ui/kit/glow_tree.png"), Vector2(33, 22)],
}
const HALO := 14.0  # how far the light picture reaches past the plate

var kind := "gold"
var tint := Color.WHITE
var glow := 0.0
var plain: ButtonBox
var gap := 0.0  # air left at each side, for plates in a row


static func create(which: String, small: ButtonBox, shade := Color.WHITE, light := 0.0) -> PlateBox:
	var b := PlateBox.new()
	b.kind = which
	b.plain = small
	b.tint = shade
	b.glow = light
	var side := 48.0 if which in ["pay", "fight"] else (34.0 if which in ["oak", "iron", "tree", "tree_main"] else 28.0)
	b.content_margin_left = side
	b.content_margin_right = side
	b.content_margin_top = 7
	b.content_margin_bottom = 7
	return b


func _draw(item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position.round(), rect.size.round()).grow_individual(-gap, 0.0, -gap, 0.0)
	if kind.begins_with("tree"):
		_tree(item, r)
		return
	var end: Vector2 = KINDS[kind][2]
	if r.size.x < end.x * 2.0 + 8.0 or r.size.y < 36.0:
		plain._draw(item, rect)
		return
	if glow > 0.0:
		_patch(item, r.grow(HALO), KINDS[kind][1], end + Vector2(HALO, HALO), RenderingServer.NINE_PATCH_STRETCH, Color(1, 1, 1, glow))
	_patch(item, r, KINDS[kind][0], end, RenderingServer.NINE_PATCH_TILE_FIT, tint)


## The plate with the kingdom's tree at both ends: it grows as a whole, so the trees
## keep their shape, and only the bar between them gets longer.
func _tree(item: RID, r: Rect2) -> void:
	var k := r.size.y / 44.0
	if glow > 0.0:
		_three(item, r.grow(HALO * k), KINDS[kind][1], (33.0 + HALO) * k, 33.0 + HALO, Color(1, 1, 1, glow))
	_three(item, r, KINDS[kind][0], 33.0 * k, 99.0, tint)


## Left end, middle and right end; `cut` is how wide an end is in the picture.
func _three(item: RID, r: Rect2, picture: Texture2D, end: float, cut: float, shade: Color) -> void:
	end = minf(end, r.size.x / 2.0)
	var s := picture.get_size()
	var at := r.position
	for part: Array in [[Rect2(at, Vector2(end, r.size.y)), Rect2(0, 0, cut, s.y)],
			[Rect2(at + Vector2(end, 0), Vector2(r.size.x - end * 2.0, r.size.y)), Rect2(cut, 0, s.x - cut * 2.0, s.y)],
			[Rect2(at + Vector2(r.size.x - end, 0), Vector2(end, r.size.y)), Rect2(s.x - cut, 0, cut, s.y)]]:
		RenderingServer.canvas_item_add_texture_rect_region(item, part[0], picture.get_rid(), part[1], shade)


func _patch(item: RID, r: Rect2, picture: Texture2D, end: Vector2, along: RenderingServer.NinePatchAxisMode, shade: Color) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, r, Rect2(Vector2.ZERO, picture.get_size()), picture.get_rid(), end, end,
		along, RenderingServer.NINE_PATCH_STRETCH, true, shade)
