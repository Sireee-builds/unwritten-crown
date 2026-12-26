class_name FlameRow
extends Node2D
## Many small moving pictures drawn by one node: candles, torches, the stew in a pot.
## It rests while nobody can see it.

var strip: Texture2D
var frames := 8
var fps := 9.0
var foot := 1.0  # which part of the picture stands on the spot, from its top
var spots: Array = []  # [x, y, size]
var _shown := -1
static var _bright: CanvasItemMaterial


static func create(fx: String, count: int, speed: float, at: Array, stands := 1.0) -> FlameRow:
	var r := FlameRow.new()
	r.strip = load(("res://assets/%s.png" if "/" in fx else "res://assets/fx/%s.png") % fx)
	r.frames = count
	r.fps = speed
	r.spots = at
	r.foot = stands
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return r


## Seen as well by night as by day.
func lit() -> FlameRow:
	material = bright()
	return self


static func bright() -> CanvasItemMaterial:
	if _bright == null:
		_bright = CanvasItemMaterial.new()
		_bright.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _bright


func _process(_delta: float) -> void:
	var now := int(Time.get_ticks_msec() / 1000.0 * fps)
	if now != _shown and is_visible_in_tree():
		_shown = now
		queue_redraw()


func _draw() -> void:
	var cell := Vector2(strip.get_width() / float(frames), strip.get_height())
	for i in spots.size():
		var size := cell * float(spots[i][2])
		var n := (maxi(_shown, 0) + i * 3 + int(global_position.x)) % frames
		draw_texture_rect_region(strip, Rect2(Vector2(spots[i][0] - size.x / 2.0, spots[i][1] - size.y * foot), size), Rect2(Vector2(cell.x * n, 0), cell))
