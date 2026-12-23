class_name CharacterRig
extends Node2D
## The in-world character: the same layers as CharacterView, from the
## directional walk sheets (rows down, up, side; columns idle 0-1, walk 2-5),
## drawn as Sprite2Ds so the world can Y-sort them. The origin is the feet.

enum Facing { DOWN, UP, LEFT, RIGHT }

const SHADER := preload("res://shaders/palette_swap.gdshader")
const ROOT := "res://assets/characters/walk/"
const FRAME := Vector2i(32, 48)
const IDLE_TIME := 0.6
const WALK_TIME := 0.13
## The art has two clear rows under the boots.
const FEET_Y := 46

var facing := Facing.DOWN
var moving := false
var walk_speed_scale := 1.0

var _material := ShaderMaterial.new()
var _sprites: Array[Sprite2D] = []
var _kinds: Array[String] = []  # which layer each sprite is, for re-ordering
var _time := 0.0
var _frame := 0
var _flash := 0.0
var _last_row := -1
var _going := Vector2.DOWN
var _slant := false  # walking at an angle, between the side and the front or back
var _habit := -1.0  # seconds into the habit, below zero when not doing it
var _painted: Sprite2D  # a villager drawn whole, instead of in layers


func _init() -> void:
	_material.shader = SHADER


## `gear` maps a slot (weapon, helmet, armor, boots) to the look it shows.
## A `villager` holds the class's weapon but wears plain clothes under the gear.
func build(appearance: Dictionary, class_id: String, gear := {}, villager := false) -> void:
	var dressed := class_id != "" and not villager
	_material.set_shader_parameter("skin_ramp", GameData.ramp("skin_tone", appearance.get("skin_tone", "")))
	_material.set_shader_parameter("hair_ramp", GameData.ramp("hair_color", appearance.get("hair_color", "")))
	for s in _sprites:
		s.queue_free()
	_sprites.clear()
	_kinds.clear()
	var pres := str(appearance.get("presentation", "neutral"))
	var hair := str(appearance.get("hairstyle", "short"))
	var layers := [
		["class_back", "class/%s_%s_back.png" % [class_id, pres]],
		["hair_back", "hair/%s_%s_back.png" % [hair, pres]],
		["body", "body/%s.png" % pres],
		["main", "class/%s_%s.png" % [class_id, pres] if dressed else "outfit/%s_%s.png" % [str(appearance.get("outfit", "patched_tunic")), pres]],
		["face", "face/%s.png" % str(appearance.get("face", "bright"))],
		["class_over", "class/%s_%s_over.png" % [class_id, pres]],
		["hair_front", "hair/%s_%s_front.png" % [hair, pres]],
		["weapon", "weapon/%s_%s.png" % [class_id, pres]],
	]
	# worn equipment goes over the clothes; a helmet covers the top of the hair
	var worn := []
	for slot in ["boots", "armor"]:
		if gear.get(slot, "") != "":
			worn.append([slot, "gear/%s_%s_%s.png" % [slot, gear[slot], pres]])
	for i in worn.size():
		layers.insert(4 + i, worn[i])
	if gear.get("helmet", "") != "":
		for entry in layers:
			if entry[0] == "hair_front":
				entry[0] = "helmet"
				entry[1] = "gear/helmet_%s_%s.png" % [gear.helmet, pres]
	if gear.get("weapon", "") != "":
		layers[layers.size() - 1][1] = "gear/weapon_%s_%s_%s.png" % [class_id, gear.weapon, pres]
	for entry in layers:
		if (not dressed and entry[0] in ["class_back", "class_over"]) or (class_id == "" and entry[0] == "weapon"):
			continue
		var tex := load(ROOT + entry[1]) as Texture2D
		if tex == null:
			continue
		var s := Sprite2D.new()
		s.texture = tex
		s.hframes = 6
		s.vframes = 3
		s.centered = false
		s.offset = Vector2(-FRAME.x / 2.0, -FEET_Y)
		s.material = _material
		add_child(s)
		_sprites.append(s)
		_kinds.append(entry[0])
	_last_row = -1
	_apply()


## Shows a villager's own sheet (tools/villager_sheet.py): rows down, up, side,
## and the two slanting walks (down-side, up-side); columns idle 0-7, walk 8-15, their own habit 16-27; two texture pixels for every game pixel.
func paint(sheet: Texture2D) -> void:
	_painted = Sprite2D.new()
	_painted.texture = sheet
	_painted.hframes = 28
	_painted.vframes = 5
	_painted.centered = false
	_painted.offset = Vector2(-72, -112)
	Hd.fit(_painted, 2.0)
	add_child(_painted)
	_apply()


## Plays the villager's own habit once: wiping hands, checking a bow, and so on.
func do_habit() -> void:
	if _painted != null and not moving and _habit < 0.0:
		_habit = 0.0


func face(dir: Vector2) -> void:
	if dir.length_squared() < 0.0001:
		return
	_going = dir
	var lean := absf(dir.x) / maxf(absf(dir.y), 0.001)
	_slant = lean > 0.41 and lean < 2.41  # within 22 degrees of a true diagonal
	if absf(dir.x) > absf(dir.y) * 0.9:
		facing = Facing.RIGHT if dir.x > 0 else Facing.LEFT
	else:
		facing = Facing.DOWN if dir.y > 0 else Facing.UP


func flash(seconds := 0.12) -> void:
	_flash = seconds


func _process(delta: float) -> void:
	_time += delta * (walk_speed_scale if moving else 1.0)
	if _painted != null:
		if moving:
			_habit = -1.0
			_frame = 8 + int(_time / 0.11) % 8
		elif _habit >= 0.0:
			_habit += delta
			_frame = 16 + int(_habit / 0.13)
			if _frame > 27:
				_habit = -1.0
				_frame = 0
				_time = 0.0
		else:
			_frame = int(_time / 0.22) % 8
	elif moving:
		_frame = 2 + int(_time / WALK_TIME) % 4
	else:
		_frame = int(_time / IDLE_TIME) % 2
	if _flash > 0.0:
		_flash -= delta
	_apply()


func _apply() -> void:
	var row := 0 if facing == Facing.DOWN else 1 if facing == Facing.UP else 2
	if _painted != null:
		if moving and _slant:
			row = 4 if facing == Facing.UP or (_going.y < 0.0) else 3
		_painted.frame = row * 28 + _frame
		_painted.flip_h = _going.x < 0.0 if row > 2 else facing == Facing.LEFT
		return
	# Seen from behind, the weapon is in front of nothing and the cape covers the back.
	for i in _sprites.size():
		var s := _sprites[i]
		s.frame = row * 6 + _frame
		s.flip_h = facing == Facing.LEFT
		var order := i
		if row == 1:
			match _kinds[i]:
				"weapon": order = -1
				"hair_back": order = 20
				"class_back": order = 21
		s.set_meta("order", order)
		s.modulate = Color(3, 3, 3) if _flash > 0.0 else Color.WHITE
	_sort_children(row)
	# a one-pixel bob on the passing frames of the walk
	for s in _sprites:
		s.position.y = -1.0 if moving and (_frame == 3 or _frame == 5) else 0.0


func _sort_children(row: int) -> void:
	if row == _last_row:
		return
	_last_row = row
	var sorted := _sprites.duplicate()
	sorted.sort_custom(func(a, b): return int(a.get_meta("order")) < int(b.get_meta("order")))
	for i in sorted.size():
		move_child(sorted[i], i)
