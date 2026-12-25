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
const WALK_TIME := 0.15
const HERO_WALK_TIME := 0.095  # each of the painted hero's eight steps, at full speed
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
var _painted: Sprite2D  # a villager or the hero drawn whole, instead of in layers
var _folk := []  # somebody of the kingdom: where each picture is on the sheet
## The painted hero (tools/hero_sheet.py): a body, and a weapon on top of it.
var _held: Sprite2D
var _legs: Sprite2D  # a caster's legs, walking under the casting body
var _hero := {}  # {who, kind, weapon, folder, base, held_base, ...} textures
var _swing := -1.0  # seconds into an attack or a skill, below zero when doing neither
var _swing_steps := []  # its frames: [frame, seconds]
var _swing_sheet := "attack"  # or the skill's name
var _swing_busy := 0.0  # until then nothing else can start
var _holds := false  # a spell that goes on, and turns with the hero
var _swing_row := 0
var _swing_flip := false
var _roll := -1.0  # seconds into a dodge roll, below zero when not rolling
var _roll_step := 0.06


## Spells that take a moment to leave: the palm stays open for them.
const OPEN_PALM := {"bone_spear": 0.36, "chain_lightning": 0.5}
const WINDUP := 0.8  # the wind-up is a little faster than the follow-through
## For each hero and weapon, the frame an attack starts on and the one that
## lands the blow or lets the arrow go: down, up, side.
const FIRST_FRAME := {
	"boy_1": {"sword": [1, 1, 1], "bow": [1, 1, 1], "staff": [0, 0, 0], "daggers": [1, 0, 1], "mace": [1, 2, 2]},
	"teen_boy": {"magic": [1, 1, 1]}, "village_boy": {"magic": [1, 1, 1]},
	"teen_girl": {"magic": [1, 1, 1]}, "village_girl": {"magic": [0, 1, 0]},
	"archmage_boy": {"magic": [1, 1, 1]}, "archmage_girl": {"magic": [1, 1, 1]},
	"necromancer_boy": {"magic": [1, 1, 1]}, "necromancer_girl": {"magic": [1, 1, 1]},
	"girl_1": {"sword": [2, 0, 2], "bow": [1, 1, 1], "staff": [0, 0, 0], "daggers": [0, 1, 0], "mace": [0, 1, 1]},
}
const HIT_FRAME := {
	"boy_1": {"sword": [3, 3, 3], "bow": [6, 6, 5], "staff": [2, 2, 2], "daggers": [2, 1, 2], "mace": [3, 4, 5]},
	"teen_boy": {"magic": [3, 3, 3]}, "village_boy": {"magic": [3, 3, 3]},
	"teen_girl": {"magic": [3, 3, 3]}, "village_girl": {"magic": [2, 3, 2]},
	"archmage_boy": {"magic": [3, 3, 3]}, "archmage_girl": {"magic": [3, 3, 3]},
	"necromancer_boy": {"magic": [3, 3, 3]}, "necromancer_girl": {"magic": [3, 3, 3]},
	"girl_1": {"sword": [4, 3, 4], "bow": [6, 5, 5], "staff": [2, 2, 2], "daggers": [1, 2, 1], "mace": [2, 3, 4]},
}
## The skills with an animation of their own, for each kind of weapon.
const SKILLS := {"sword": {"heavy_strike": "heavy", "shield_guard": "guard", "combat_rush": "rush"},
	"magic": {"firebolt": "throw", "chain_lightning": "throw", "arcane_beam": "throw", "bone_spear": "throw",
		"ice_shard": "raise", "meteor": "raise", "raise_skeleton": "raise", "wall_of_fire": "raise", "corpse_explosion": "raise",
		"mana_shield": "channel", "arcane_surge": "channel", "frozen_ring": "channel", "life_drain": "channel", "curse_of_decay": "channel", "wraith_form": "channel",
		"starfall": "ultimate", "army_of_the_dead": "ultimate"}}
## Spells that go on: the movement stays at its height for this long.
const LASTS := {"arcane_beam": 3.0, "life_drain": 2.5}
## Where a caster's hands are while the light gathers: down, up, side (facing right).
const HANDS := {
	"attack": [[Vector2(-10, -39)], [Vector2(-11, -36)], [Vector2(-8, -38)]],
	"throw": [[Vector2(-10, -39)], [Vector2(-11, -36)], [Vector2(-8, -38)]],
	"raise": [[Vector2(-14, -42), Vector2(14, -42)], [Vector2(-13, -43), Vector2(13, -43)], [Vector2(9, -43), Vector2(14, -42)]],
	"channel": [[Vector2(0, -30)], [Vector2(0, -32)], [Vector2(6, -31)]],
	"ultimate": [[Vector2(-2, -24)], [Vector2(0, -24)], [Vector2(8, -22)]],
}
## The texture row that parts a mage's body from the legs (tools/teen_sheet.py): down, up, side.
const HEM := {"village_boy": [78, 78, 78], "village_girl": [76, 78, 77], "teen_boy": [90, 91, 90], "teen_girl": [88, 89, 88],
	"archmage_boy": [102, 101, 101], "archmage_girl": [104, 103, 103], "necromancer_boy": [100, 100, 98], "necromancer_girl": [101, 100, 100]}
const CELL := Vector2(144, 136)
## The grown heroes are drawn in more than twice the detail (tools/grown_sheet.py).
const GROWN_FEET := 244.0  # the row of their cells the feet stand on
const FOLK_DOTS := 3.2  # the same for the people of the kingdom (tools/pack_people.py)
const GROWN_DOTS := 4.16  # their texture pixels for every game pixel
## Where a mage's hands are in every frame of a casting movement, and the frame
## in which the spell leaves them: {who: {move: {"go": [row], "hands": [row][frame]}}}.
static var _places := {}
const HEAVY_HIT := {"boy_1": [2, 3, 3], "girl_1": [2, 2, 3]}  # the frame that lands Heavy Strike


func _init() -> void:
	_material.shader = SHADER


## `gear` maps a slot (weapon, helmet, armor, boots) to the look it shows.
## A `villager` holds the class's weapon but wears plain clothes under the gear.
func build(appearance: Dictionary, class_id: String, gear := {}, villager := false) -> void:
	if not _hero.is_empty():
		_painted.queue_free()
		_held.queue_free()
		_legs.queue_free()
		_legs = null
		_painted = null
		_held = null
		_hero = {}
		_swing = -1.0
		_roll = -1.0
		_frame = 0  # the painted sheets are longer than the ones built here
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


## Shows somebody of the kingdom (tools/pack_people.py): the same rows and columns, but
## every picture cut out by itself: [x, y, width, height, left and up from the feet].
## `who` has clothes of their own colours, if the drawing is not theirs alone.
func paint_folk(look: String, who := "") -> void:
	var book: Dictionary = GameData.load_json("res://data/npcs/kingdom_folk.json")
	_folk = book[look].rows
	_painted = Sprite2D.new()
	_painted.texture = load("res://assets/kingdom_folk/%s.png" % look)
	_painted.centered = false
	_painted.region_enabled = true
	Hd.fit(_painted, FOLK_DOTS)
	if book.dress.has(who):
		var colours := PackedColorArray([Color(0, 0, 0, 0)])
		for c: Array in book.dress[who]:
			colours.append(Color(c[0], c[1], c[2], c[3]))
		colours.resize(6)
		var dyed := ShaderMaterial.new()
		dyed.shader = load("res://scripts/world/folk.gdshader")
		dyed.set_shader_parameter("parts", load("res://assets/kingdom_folk/%s_parts.png" % look))
		dyed.set_shader_parameter("colours", colours)
		_painted.material = dyed
	add_child(_painted)
	_apply()


func _apply_folk(row: int) -> void:
	row = row if row < _folk.size() else 0
	var cell: Variant = _folk[row][_frame]
	if cell == null:  # not painted from this side
		cell = _folk[row][_frame % 8]
	var flip := row > 0 and (_going.x < 0.0 if row > 2 else facing == Facing.LEFT)
	_painted.flip_h = flip
	_painted.region_rect = Rect2(cell[0], cell[1], cell[2], cell[3])
	_painted.offset = Vector2(-cell[4] * FOLK_DOTS - cell[2] if flip else cell[4] * FOLK_DOTS, cell[5] * FOLK_DOTS)


func _attack_sheet(folder: String, kind: String) -> String:
	var own := "%s/attack_%s.png" % [folder, kind]
	return own if ResourceLoader.exists(own) else folder + "/skill_throw.png"  # a grown mage throws every spell alike


## Shows the painted hero from `folder` with a weapon of this kind in hand
## (sword, bow, staff, daggers or mace). An empty weapon leaves the hands empty.
## A `still` figure stands in a window, and needs no more than its first sheet.
func paint_hero(folder: String, kind: String, weapon: String, still := false) -> void:
	build({}, "")
	for s in _sprites:
		s.queue_free()
	_sprites.clear()
	_kinds.clear()
	_hero = {"who": folder.get_file(), "kind": kind, "base": load(folder + ("/base_sword.png" if kind == "sword" else "/base.png")), "attack": null if still else load(_attack_sheet(folder, kind)),
		"dodge": null if still else load(folder + "/dodge.png"), "held_base": null, "held_attack": null}
	if weapon != "":
		_hero.held_base = load("%s/%s_base.png" % [folder, weapon])
		_hero.held_attack = load("%s/%s_attack.png" % [folder, weapon])
	for move: String in [] if still else SKILLS.get(kind, {}).values():
		if move == "ultimate" and not ResourceLoader.exists(folder + "/skill_ultimate.png"):
			continue  # only the clothes of the two paths have it
		_hero[move] = load("%s/skill_%s.png" % [folder, move])
		_hero["held_" + move] = load("%s/%s_%s.png" % [folder, weapon, move]) if weapon != "" else null
	if kind == "magic":
		_hero.legs = null if still else load(folder + "/legs.png")
		if _places.is_empty():
			_places = JSON.parse_string(FileAccess.get_file_as_string("res://data/casting_hands.json"))
	_painted = Sprite2D.new()
	_held = Sprite2D.new()
	_legs = Sprite2D.new()
	for s: Sprite2D in [_legs, _painted, _held]:
		s.centered = false
		s.offset = Vector2(-72, -112)
		Hd.fit(s, 2.0)
		add_child(s)
	if is_grown():
		for s: Sprite2D in [_legs, _painted]:
			Hd.fit(s, GROWN_DOTS)
	_apply()


## Drawn as an adult, in fine detail.
func is_grown() -> bool:
	return not _hero.is_empty() and _hero.base.get_width() > 2400


func is_hero() -> bool:
	return not _hero.is_empty()


## Plays the weapon's attack over `seconds`. Returns how long until the blow
## lands (0 for figures without an attack of their own). `quick` skips the wind-up.
func attack(seconds: float, quick := false) -> float:
	if _hero.is_empty():
		return 0.0
	var row := _row()
	var hit: int = HIT_FRAME[_hero.who][_hero.kind][row] if HIT_FRAME.has(_hero.who) else _goes("throw", row)
	var from: int = maxi(0, hit - 1) if quick else FIRST_FRAME[_hero.who][_hero.kind][row] if FIRST_FRAME.has(_hero.who) else mini(1, hit - 1)
	var step := seconds / (8 - from)
	var steps := []
	for i in range(from, 8):
		steps.append([i, step * (WINDUP if i < hit else 1.0)])
	_play("attack", steps)
	return (hit - from) * step * WINDUP


func has_skill(id: String) -> bool:
	return not _hero.is_empty() and SKILLS.get(_hero.kind, {}).has(id)


## Plays a skill's own animation. Returns how long until its blow lands.
func skill(id: String) -> float:
	var move: String = SKILLS[_hero.kind][id]
	if not _hero.has(move):
		move = "raise"
	match move:
		"heavy":  # a slow raise, a hard blow, and a moment low behind the sword
			var hit: int = HEAVY_HIT[_hero.who][_row()]
			var steps := []
			for i in 8:
				steps.append([i, 0.34 / hit if i < hit else 0.12 if i == hit else 0.36 / (7 - hit)])
			_play(move, steps)
			_swing_busy = 0.34 + 0.2
			return 0.34
		"guard":  # the shield comes up, and stays up until they move
			_play(move, [[0, 0.05], [1, 0.07], [2, 0.3], [3, 0.3], [4, 0.3], [5, 0.3], [6, 0.3], [5, 0.3], [4, 0.3], [3, 0.3], [2, 0.3], [7, 0.12]])
			_swing_busy = 0.2
		"throw":  # back beside the shoulder, then the open palm forward
			_play(move, _timed(move, 0.23, OPEN_PALM.get(id, 0.13)))
			_swing_busy = 0.36
			return 0.23
		"raise":  # both hands low, then high above the head
			_play(move, _timed(move, 0.26, 0.2))
			_swing_busy = 0.4
			return 0.26
		"channel":  # the hands together, then out to both sides
			_play(move, _timed(move, 0.23, 0.2))
			_swing_busy = 0.35
			return 0.23
		"ultimate":
			if "necromancer" in _hero.who or "sovereign" in _hero.who:  # a hand on the ground, then the dead are called up
				_play(move, [[0, 0.2], [1, 0.16], [2, 0.16], [3, 0.16], [4, 0.14], [5, 0.14], [6, 0.35], [7, 0.45]])
			else:  # gathers, then throws both arms up to the sky
				_play(move, [[0, 0.18], [1, 0.16], [2, 0.2], [3, 0.18], [4, 0.16], [3, 0.18], [2, 0.18], [3, 0.18], [5, 0.12], [6, 0.12], [7, 0.1]])
			_swing_busy = 1.35
			return 0.34
		"rush":  # the charge itself, then a few steps to stop
			_play(move, [[0, 0.04], [1, 0.07], [2, 0.07], [3, 0.07], [4, 0.09], [5, 0.09], [6, 0.07]])
	return 0.0


## Keeps the movement at its height while a spell goes on.
func hold(id: String) -> void:
	var lasts := float(LASTS[id])
	var go := _goes(_swing_sheet, _swing_row)
	var steps := _timed(_swing_sheet, 0.23, 0.0).slice(0, go)
	for i in int(ceil(lasts / 0.32)):
		steps.append_array([[go, 0.16], [mini(go + 1, 7), 0.16]])
	_swing_steps = steps + [[5, 0.09], [6, 0.08], [7, 0.07]]
	_swing_busy = 0.23 + lasts
	_holds = true


## The spell is over, or broken off.
func let_go() -> void:
	if _holds and _swing >= 0.0:
		_holds = false
		_swing_steps = [[5, 0.09], [6, 0.08], [7, 0.07]]
		_swing = 0.0
		_swing_busy = 0.0


func _play(sheet: String, steps: Array) -> void:
	_swing_sheet = sheet
	_swing_steps = steps
	_holds = false
	_swing_busy = 0.0
	_swing_row = _row()
	_swing_flip = facing == Facing.LEFT
	_swing = 0.0
	_apply()


## Where the sword is held high in Heavy Strike.
func raised_sword() -> Vector2:
	return [Vector2(-12, -52), Vector2(12, -52), Vector2(-14 if facing == Facing.RIGHT else 14, -48)][_row()]


## A mage who casts with bare hands.
func is_caster() -> bool:
	return not _hero.is_empty() and _hero.kind == "magic"


## The caster's hands as they are now, in the movement being shown.
func casting_hands() -> Array:
	var move := "throw" if _swing_sheet == "attack" else _swing_sheet
	var known: Dictionary = _places.get(_hero.get("who", ""), {}).get(move, {})
	var at: Array = HANDS.get(_swing_sheet, HANDS.throw)[_swing_row]
	if not known.is_empty():
		at = known.hands[_swing_row][mini(7, _swing_frame())]
	return at.map(func(a: Variant) -> Vector2: return Vector2(-a[0] if _swing_flip else a[0], a[1]))


## Where a spell leaves the caster: the open palm, or between both hands.
func casting_point() -> Vector2:
	var sum := Vector2.ZERO
	var all := casting_hands()
	for at: Vector2 in all:
		sum += at / all.size()
	return sum


## The frame in which the spell leaves the hands.
func _goes(move: String, row: int) -> int:
	return int(_places.get(_hero.who, {}).get(move, {}).get("go", [3, 3, 3])[row])


## A casting movement whose spell leaves the hands after exactly `wait` seconds:
## the frames before share that time, and the open hands stay for `stays`.
func _timed(move: String, wait: float, stays: float) -> Array:
	var go := _goes(move, _row())
	var steps := []
	for i in go:
		steps.append([i, wait / go])
	steps.append([go, stays])
	for i in range(go + 1, 8):
		steps.append([i, 0.36 / (7 - go)])
	return steps


func seen_from_behind() -> bool:
	return facing == Facing.UP


## In the part of a skill that nothing should cut short but a dodge.
func is_busy() -> bool:
	return _swing >= 0.0 and _swing < _swing_busy


## The skill being shown: heavy, guard or rush, or nothing.
func skill_shown() -> String:
	return _swing_sheet if _swing >= 0.0 and _swing_sheet != "attack" else ""


## A still copy of the painted hero as they look right now.
func ghost() -> Node2D:
	if _hero.is_empty():
		return null
	var copy := Node2D.new()
	for s: Sprite2D in [_legs, _painted, _held]:
		if s.visible:
			copy.add_child(s.duplicate(0))
	return copy


func is_attacking() -> bool:
	return _swing >= 0.0


## Rolls out of the way over `seconds`. Figures without a roll just slide.
func dodge(seconds: float) -> void:
	if _hero.is_empty():
		return
	_swing = -1.0
	_swing_row = _row()
	_swing_flip = facing == Facing.LEFT
	_roll = 0.0
	_roll_step = seconds / 8.0
	_apply()


func is_rolling() -> bool:
	return _roll >= 0.0


## Plays the villager's own habit once: wiping hands, checking a bow, and so on.
func do_habit() -> void:
	if _painted != null and not moving and _habit < 0.0:
		if not _folk.is_empty() and (_row() >= _folk.size() or _folk[_row()][16] == null):
			if _folk[0][16] == null:
				return
			facing = Facing.DOWN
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
	if _swing >= 0.0:
		_swing += delta
		if _holds:
			_swing_row = _row()
			_swing_flip = facing == Facing.LEFT
		if _swing_frame() > 7 or (_swing_sheet in ["guard", "ultimate"] and moving and not is_busy()):
			_swing = -1.0
	if _roll >= 0.0:
		_roll += delta
		if _roll >= _roll_step * 8.0:
			_roll = -1.0
	if _painted != null:
		if moving:
			_habit = -1.0
			_frame = 8 + int(_time / (0.11 if _hero.is_empty() else HERO_WALK_TIME)) % 8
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


func _row() -> int:
	return 0 if facing == Facing.DOWN else 1 if facing == Facing.UP else 2


## The frame to show now, or 8 once it is over.
func _swing_frame() -> int:
	var left := _swing
	for step: Array in _swing_steps:
		left -= float(step[1])
		if left < 0.0:
			return step[0]
	return 8


## Shows one frame of a sheet. The grown heroes' cells differ in width.
func _show(s: Sprite2D, sheet: Texture2D, columns: int, rows: int, at: int) -> void:
	s.texture = sheet
	s.frame = 0
	s.hframes = columns
	s.vframes = rows
	s.frame = at
	if is_grown():
		s.offset = Vector2(-sheet.get_width() / columns / 2.0, -GROWN_FEET)


func _apply_hero(row: int) -> void:
	_held.visible = _roll < 0.0  # tucked away while he tumbles
	_legs.visible = false
	_painted.region_enabled = false
	if _roll >= 0.0:
		_show(_painted, _hero.dodge, 8, 3, _swing_row * 8 + mini(7, int(_roll / _roll_step)))
		_painted.flip_h = _swing_flip
		_painted.modulate = Color(3, 3, 3) if _flash > 0.0 else Color.WHITE
		return
	var swinging := _swing >= 0.0
	for s: Sprite2D in [_painted, _held]:
		var sheet: Texture2D = _hero[("held_" if s == _held else "") + (_swing_sheet if swinging else "base")]
		if sheet == null:
			s.texture = null
			continue
		if swinging:
			_show(s, sheet, 8, 3, _swing_row * 8 + mini(7, _swing_frame()))
		else:
			_show(s, sheet, 16, 5, row * 16 + _frame)
		s.flip_h = _swing_flip if swinging else _going.x < 0.0 if row > 2 else facing == Facing.LEFT
		s.modulate = Color(3, 3, 3) if _flash > 0.0 else Color.WHITE
	if swinging and moving and is_caster() and _swing_sheet != "ultimate":
		_walk_under(mini(7, _swing_frame()))


## Casting on the move: the body casts, and the legs go on walking.
func _walk_under(cast: int) -> void:
	var hem: float = _places[_hero.who].hem[_swing_row] if is_grown() else float(HEM[_hero.who][_swing_row])
	var ahead: Vector2 = [Vector2.DOWN, Vector2.UP, Vector2.LEFT if _swing_flip else Vector2.RIGHT][_swing_row]
	var step := _frame - 8 if _going.dot(ahead) > -0.1 else 15 - _frame  # stepping back while facing the enemy
	_legs.visible = true
	_show(_legs, _hero.legs, 8, 3, _swing_row * 8 + clampi(step, 0, 7))
	_legs.flip_h = _swing_flip
	_legs.modulate = _painted.modulate
	_painted.frame = 0
	_painted.hframes = 1
	_painted.vframes = 1
	_painted.region_enabled = true
	var cell := _painted.texture.get_size() / Vector2(8, 3)
	_painted.region_rect = Rect2(Vector2(cast, _swing_row) * cell, Vector2(cell.x, hem))


func _apply() -> void:
	var row := _row()
	if _painted != null:
		if moving and _slant:
			row = 4 if facing == Facing.UP or (_going.y < 0.0) else 3
		if not _folk.is_empty():
			_apply_folk(row)
			return
		if not _hero.is_empty():
			_apply_hero(row)
			return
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
