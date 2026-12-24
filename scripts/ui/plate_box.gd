class_name PlateBox
extends StyleBox
## The plate of a text button (assets/ui/kit/button_*.png): pointed metal ends
## that keep their shape, and a middle as long as the words need. A button too
## small for the drawn plate gets the plain one of ButtonBox.

const KINDS := {
	"gold": preload("res://assets/ui/kit/button_gold.png"),
	"steel": preload("res://assets/ui/kit/button_steel.png"),
	"pay": preload("res://assets/ui/kit/button_pay.png"),
	"fight": preload("res://assets/ui/kit/button_fight.png"),
}
const END := Vector2(46, 14)

var picture: Texture2D
var tint := Color.WHITE
var glow := 0.0
var plain: ButtonBox


static func create(kind: String, small: ButtonBox, shade := Color.WHITE, light := 0.0) -> PlateBox:
	var b := PlateBox.new()
	b.picture = KINDS[kind]
	b.plain = small
	b.tint = shade
	b.glow = light
	var side := 48.0 if kind in ["pay", "fight"] else 26.0
	b.content_margin_left = side
	b.content_margin_right = side
	b.content_margin_top = 7
	b.content_margin_bottom = 7
	return b


func _draw(item: RID, rect: Rect2) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	if r.size.x < END.x * 2.0 + 8.0 or r.size.y < 38.0:
		plain._draw(item, rect)
		return
	for i in (3 if glow > 0.0 else 0):
		var g := r.grow_individual(-14.0 + i * 3.0, i * 2.0, -14.0 + i * 3.0, i * 2.0)
		RenderingServer.canvas_item_add_rect(item, g, Color(Palette.GOLD, glow * (0.15 - i * 0.04)))
	RenderingServer.canvas_item_add_nine_patch(item, r, Rect2(Vector2.ZERO, picture.get_size()), picture.get_rid(), END, END,
		RenderingServer.NINE_PATCH_TILE_FIT, RenderingServer.NINE_PATCH_STRETCH, true, tint)
