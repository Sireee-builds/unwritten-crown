class_name LookAura
extends Node2D
## What surrounds a hero in the clothes of level 50: slow stars for the
## Celestial King or Queen, ghost fire for the Soul Emperor or Empress. Drawn by code, half
## of it behind the hero and half in front.

const KINDS := {"sage50": [Color(0.55, 0.85, 1.0), Color(1.0, 0.85, 0.5)], "sovereign50": [Color(0.35, 1.0, 0.45), Color(0.65, 0.4, 1.0)]}
const STARS := 9
const WISPS := 12

var front := false
var _look := ""
var _t := 0.0
static var _dot: GradientTexture2D  # a soft round light


static func _light() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.offsets = [0.0, 0.35, 1.0]
		g.colors = [Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)]
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.width = 64
		_dot.height = 64
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
	return _dot


static func surround(hero: Node2D) -> Array[LookAura]:
	var both: Array[LookAura] = []
	for f in [false, true]:
		var a := LookAura.new()
		a.front = f
		a.show_behind_parent = not f
		hero.add_child(a)
		both.append(a)
	return both


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false


## Shown with the clothes it belongs to and no others.
func wear(look: String) -> void:
	_look = look if KINDS.has(look) else ""
	visible = _look != ""


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	modulate.a = get_parent().rig.modulate.a
	queue_redraw()


func _put(at: Vector2, size: Vector2, tint: Color) -> void:
	draw_texture_rect(_light(), Rect2(at - size / 2.0, size), false, tint)


func _draw() -> void:
	if _look == "":
		return
	var tints: Array = KINDS[_look]
	if not front:  # light on the ground around the feet
		var glow := 0.2 + 0.04 * sin(_t * 1.7)
		_put(Vector2(0, -1), Vector2(66, 30), Color(tints[0], glow))
	if _look == "sage50":
		_stars(tints)
	else:
		_fire(tints)


## Stars on a slow slanted path around the hero.
func _stars(tints: Array) -> void:
	for i in STARS:
		var a := _t * 0.7 + TAU * i / STARS
		if (sin(a) > 0.0) != front:
			continue
		var at := Vector2(cos(a) * (19.0 + 3.0 * sin(i * 2.4)), -22.0 + sin(a) * 7.0 + 9.0 * sin(i * 1.7 + _t * 0.5))
		var shine := 0.55 + 0.45 * sin(_t * 3.0 + i * 2.1)
		var tint: Color = tints[1 if i % 3 == 0 else 0]
		_put(at, Vector2.ONE * 7.0, Color(tint, 0.35 * shine))
		var ray := 5.0 + 5.0 * shine
		_put(at, Vector2(ray, 1.3), Color(tint, 0.5 + 0.5 * shine))
		_put(at, Vector2(1.3, ray), Color(tint, 0.5 + 0.5 * shine))
		_put(at, Vector2.ONE * 2.2, Color(1, 1, 1, shine))


## Small ghost flames rise from the ground and fade.
func _fire(tints: Array) -> void:
	for i in WISPS:
		if (i % 2 == 0) != front:
			continue
		var life := fposmod(_t * (0.42 + 0.05 * (i % 4)) + i * 0.37, 1.0)
		var round_n := floorf(_t * (0.42 + 0.05 * (i % 4)) + i * 0.37)
		var a := fposmod(i * 2.4 + round_n * 1.9, PI) + (0.0 if front else PI)
		var at := Vector2(cos(a) * 20.0 + 2.0 * sin(_t * 3.0 + i), sin(a) * 6.0 - 2.0 - life * 34.0)
		var strength := sin(life * PI)
		var tint: Color = tints[1 if i % 4 == 0 else 0]
		_put(at, Vector2(6.0, 10.0) * (1.0 - 0.5 * life), Color(tint, 0.45 * strength))
		_put(at + Vector2(0, 1), Vector2(2.4, 4.0) * (1.0 - 0.4 * life), Color(tint.lightened(0.5), 0.9 * strength))
