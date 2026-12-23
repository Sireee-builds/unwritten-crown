class_name HdBox
extends StyleBox
## A painted frame made larger than it is drawn, so it stays sharp when the
## window is big. Only the plain middle stretches: the ends keep their shape.

enum Mode { ACROSS, DOWN, WHOLE }  # stretches sideways, stretches down, scales as one picture

var texture: Texture2D
var mode := Mode.ACROSS
var cap := 32.0  # texture pixels kept at each end
var tint := Color.WHITE
## Drawn past the control's edges, as a share of its height: the art has air
## (and hanging ribbons) above and below the frame itself.
var over_top := 0.0
var over_bottom := 0.0


static func create(path: String, how := Mode.ACROSS, cap_px := 32.0, pad := Vector2.ZERO) -> HdBox:
	var box := HdBox.new()
	box.texture = Art.codex("kit/%s.png" % path)
	box.mode = how
	box.cap = cap_px
	box.content_margin_left = pad.x
	box.content_margin_right = pad.x
	box.content_margin_top = pad.y
	box.content_margin_bottom = pad.y
	return box


func _draw(item: RID, rect: Rect2) -> void:
	if texture == null or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	RenderingServer.canvas_item_set_default_texture_filter(item, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS)
	var r := rect.grow_individual(0.0, rect.size.y * over_top, 0.0, rect.size.y * over_bottom)
	var size := texture.get_size()
	if mode == Mode.WHOLE:
		texture.draw_rect(item, r, false, tint)
		return
	var along := 0 if mode == Mode.ACROSS else 1
	var side := 1 - along
	var drawn := minf(cap * r.size[side] / size[side], r.size[along] / 2.0)
	var from := [0.0, cap, size[along] - cap, size[along]]
	var to := [0.0, drawn, r.size[along] - drawn, r.size[along]]
	for i in 3:
		if to[i + 1] - to[i] <= 0.0:
			continue
		var src := Rect2(Vector2.ZERO, size)
		var dst := r
		src.position[along] = from[i]
		src.size[along] = from[i + 1] - from[i]
		dst.position[along] = r.position[along] + to[i]
		dst.size[along] = to[i + 1] - to[i]
		texture.draw_rect_region(item, dst, src, tint)
