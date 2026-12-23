class_name CharacterView
extends Control
## Draws the player character from its layers, recoloured for the chosen
## skin tone and hair colour by the palette-swap shader.
##   SPRITE    the 32x48 in-game sprite, with its two-frame idle
##   PORTRAIT  the detailed 96x144 illustration
## Call show_character() whenever the appearance or class changes.

enum Kind { SPRITE, PORTRAIT }

const SHADER := preload("res://shaders/palette_swap.gdshader")
const ROOTS := {
	Kind.SPRITE: "res://assets/characters/player/",
	Kind.PORTRAIT: "res://assets/characters/portrait/",
}
const SIZES := {Kind.SPRITE: Vector2i(32, 48), Kind.PORTRAIT: Vector2i(96, 144)}
const IDLE_FRAME_TIME := 0.6

@export var kind := Kind.PORTRAIT
@export var pixel_scale := 3:
	set(value):
		pixel_scale = maxi(1, value)
		custom_minimum_size = Vector2(SIZES[kind] * pixel_scale)
@export var animate := true
## Faces left when true (the art faces the viewer, so this mirrors it).
@export var flip := false:
	set(value):
		flip = value
		for r in _layers:
			r.flip_h = value

var appearance: Dictionary = {}
var class_id := ""

var _material := ShaderMaterial.new()
var _layers: Array[TextureRect] = []
var _frame := 0
var _frame_time := 0.0


func _init() -> void:
	_material.shader = SHADER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	pixel_scale = pixel_scale
	if appearance.is_empty():
		show_character(GameData.default_appearance(), class_id)


func _process(delta: float) -> void:
	if kind != Kind.SPRITE or not animate:
		return
	_frame_time += delta
	if _frame_time >= IDLE_FRAME_TIME:
		_frame_time -= IDLE_FRAME_TIME
		set_frame(1 - _frame)


## Rebuilds the layers for an appearance and class ("" shows the outfit).
## A `villager` holds the class's weapon but still wears their own clothes.
func show_character(new_appearance: Dictionary, new_class_id := "", villager := false) -> void:
	appearance = new_appearance.duplicate()
	class_id = new_class_id
	_material.set_shader_parameter("skin_ramp", GameData.ramp("skin_tone", appearance.get("skin_tone", "")))
	_material.set_shader_parameter("hair_ramp", GameData.ramp("hair_color", appearance.get("hair_color", "")))
	for r in _layers:
		remove_child(r)
		r.queue_free()
	_layers.clear()
	for path in layer_paths(kind, appearance, class_id, villager):
		var tex := load(path) as Texture2D
		if tex == null:
			continue
		var rect := TextureRect.new()
		rect.texture = _framed(tex) if kind == Kind.SPRITE else tex
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.material = _material
		rect.flip_h = flip
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(rect)
		_layers.append(rect)
	set_frame(_frame)


func set_frame(frame: int) -> void:
	_frame = frame
	if kind != Kind.SPRITE:
		return
	var w := SIZES[Kind.SPRITE].x
	for r in _layers:
		(r.texture as AtlasTexture).region = Rect2(frame * w, 0, w, SIZES[Kind.SPRITE].y)


## The layer files, back to front:
## class back, hair back, body, outfit or class, face, class over, hair front, weapon.
static func layer_paths(view_kind: Kind, app: Dictionary, cls: String, villager := false) -> PackedStringArray:
	var root: String = ROOTS[view_kind]
	var pres := str(app.get("presentation", "neutral"))
	var hair := str(app.get("hairstyle", "short"))
	var paths := PackedStringArray()
	var dressed := cls != "" and not villager
	if dressed:
		paths.append(root + "class/%s_%s_back.png" % [cls, pres])
	paths.append(root + "hair/%s_%s_back.png" % [hair, pres])
	paths.append(root + "body/%s.png" % pres)
	if dressed:
		paths.append(root + "class/%s_%s.png" % [cls, pres])
	else:
		paths.append(root + "outfit/%s_%s.png" % [str(app.get("outfit", "patched_tunic")), pres])
	paths.append(root + "face/%s.png" % str(app.get("face", "bright")))
	if dressed:
		paths.append(root + "class/%s_%s_over.png" % [cls, pres])
	paths.append(root + "hair/%s_%s_front.png" % [hair, pres])
	if cls != "":
		paths.append(root + "weapon/%s_%s.png" % [cls, pres])
	return paths


func _framed(tex: Texture2D) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	atlas.region = Rect2(0, 0, SIZES[Kind.SPRITE].x, SIZES[Kind.SPRITE].y)
	return atlas
