class_name Hd
extends RefCounted
## World art is stored with PX texture pixels for every game pixel and drawn
## scaled down, so it keeps its detail when the window is large.

const PX := 4.0


static func fit(s: CanvasItem, factor := PX) -> void:
	s.set("scale", Vector2.ONE / factor)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
