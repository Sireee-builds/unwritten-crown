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
	"plank": [preload("res://assets/ui/kit/button_plank.png"), preload("res://assets/ui/kit/glow_plank.png"), Vector2(20, 18)],
	"walnut": [preload("res://assets/ui/kit/button_walnut.png"), preload("res://assets/ui/kit/glow_plank.png"), Vector2(20, 18)],
	"slot": [preload("res://assets/ui/kit/oak_slot.png"), preload("res://assets/ui/kit/glow_slot.png"), Vector2(24, 22)],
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
	var side := 48.0 if which in ["pay", "fight"] else (34.0 if which in ["oak", "iron"] else 28.0)
	b.content_margin_left = side
	b.content_margin_right = side
	b.content_margin_top = 7
	b.content_margin_bottom = 7
	return b


func _draw(item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position.round(), rect.size.round()).grow_individual(-gap, 0.0, -gap, 0.0)
	var end: Vector2 = KINDS[kind][2]
	if r.size.x < end.x * 2.0 + 8.0 or r.size.y < 36.0:
		plain._draw(item, rect)
		return
	if glow > 0.0:
		_patch(item, r.grow(HALO), KINDS[kind][1], end + Vector2(HALO, HALO), RenderingServer.NINE_PATCH_STRETCH, Color(1, 1, 1, glow))
	_patch(item, r, KINDS[kind][0], end, RenderingServer.NINE_PATCH_TILE_FIT, tint)


func _patch(item: RID, r: Rect2, picture: Texture2D, end: Vector2, along: RenderingServer.NinePatchAxisMode, shade: Color) -> void:
	RenderingServer.canvas_item_add_nine_patch(item, r, Rect2(Vector2.ZERO, picture.get_size()), picture.get_rid(), end, end,
		along, RenderingServer.NINE_PATCH_STRETCH, true, shade)
