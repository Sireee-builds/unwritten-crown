class_name Escort
extends Node2D
## Somebody the hero brings safely along a road: a wagon, or a person on foot. They wait
## until the hero sets off with them, stop when the hero stays behind, and stand still
## while anyone attacks. The goal in quests.json:
##   who     "wagon", or somebody of the kingdom, who leaves their own place meanwhile
##   path    the road, corner by corner
##   ambush  [{"at": how far along (0 to 1), "foes": [[monster, level, how many]], "say"}]
##   says    what they say now and then

const PACE := {"wagon": 62.0}
const ON_FOOT := 56.0
const NEAR := 210.0  # they go on while the hero is this near
const FAR := 270.0

var world: Node2D
var goal := {}
var on_the_way := false
var _path: PackedVector2Array
var _next := 1
var _gone := 0.0  # how much of the road lies behind them
var _length := 0.0
var _wagon: Wagon
var _rig: CharacterRig
var _who: Citizen
var _foes: Array[Enemy] = []
var _sprung := 0  # ambushes so far
var _label: Label
var _word_for := 0.0
var _word_in := 9.0
var _said := 0
var _waits := false
var _mark: Sprite2D


static func create(w: Node2D, g: Dictionary) -> Escort:
	var e := Escort.new()
	e.world = w
	e.goal = g
	for p: Array in g.path:
		e._path.append(Vector2(p[0], p[1]))
	for i in range(1, e._path.size()):
		e._length += e._path[i - 1].distance_to(e._path[i])
	e.position = e._path[0]
	return e


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("escorts")
	if goal.who == "wagon":
		_wagon = Wagon.new()
		add_child(_wagon)
		_wagon.face(_path[1].x - _path[0].x)
	else:
		_who = world.citizen(goal.who)
		if _who != null:  # some are only ever met on such a road
			_who.step_aside(true)
		_rig = CharacterRig.new()
		add_child(_rig)
		_rig.paint_folk(GameData.npc(goal.who).look, goal.who)
		var shadow := Fx.shadow(1.0)
		shadow.show_behind_parent = true
		add_child(shadow)
		move_child(shadow, 0)
	_mark = Sprite2D.new()
	_mark.texture = Art.codex("markers/quest_available.png")
	_mark.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_mark.scale = Vector2.ONE * 16.0 / _mark.texture.get_height()
	_mark.z_index = 30
	add_child(_mark)
	_label = UIBuild.label("")
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_outline_color", Palette.OBSIDIAN)
	_label.add_theme_constant_override("outline_size", 5)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.size = Vector2(180, 40)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.position = Vector2(-90, -132 if _wagon != null else -98)
	_label.z_index = 30
	add_child(_label)


func _exit_tree() -> void:
	if _who != null and is_instance_valid(_who):
		_who.step_aside(false)


func interact_position() -> Vector2:
	if _wagon == null:
		return global_position
	var from: Vector2 = world.player.global_position
	return Vector2(clampf(from.x, global_position.x - 70.0, global_position.x + 80.0), global_position.y)


func interact_prompt() -> String:
	return "Set off"


func can_interact() -> bool:
	return not on_the_way


func interact(_w: Node) -> void:
	on_the_way = true
	AudioManager.play_sfx(&"quest_accept")
	say(str(goal.get("start", "Stay close to me.")))


func say(words: String) -> void:
	_label.text = words
	_word_for = 4.5


func fighting() -> bool:
	_foes = _foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive())
	return not _foes.is_empty()


func _physics_process(delta: float) -> void:
	_word_for -= delta
	_label.visible = _word_for > 0.0
	_mark.visible = not on_the_way
	_mark.position.y = (-104.0 if _wagon != null else -66.0) + sin(Time.get_ticks_msec() / 320.0) * 2.0
	if not on_the_way:
		_roll(Vector2.ZERO)
		return
	if not world.player.is_alive():
		_begin_anew()
		return
	var off: float = position.distance_to(world.player.position) if world.indoors == "" else INF
	var waits := fighting() or off > (NEAR if _waits else FAR)
	if waits and not _waits and _foes.is_empty():
		say(str(goal.get("wait", "Wait for me!")))
	_waits = waits
	if waits:
		_roll(Vector2.ZERO)
		return
	var to := _path[_next] - position
	var step: float = PACE.get(goal.who, ON_FOOT) * delta
	_roll(to)
	if to.length() <= step:
		position = _path[_next]
		_next += 1
		if _next >= _path.size():
			_arrive()
			return
	else:
		position += to.limit_length(step)
	_gone += step
	var traps: Array = goal.get("ambush", [])
	if _sprung < traps.size() and _gone / _length >= float(traps[_sprung].at):
		_spring(traps[_sprung])
		_sprung += 1
	_word_in -= delta
	if _word_in <= 0.0 and not goal.get("says", []).is_empty():
		_word_in = 14.0
		say(goal.says[_said % goal.says.size()])
		_said += 1


func _roll(dir: Vector2) -> void:
	if _wagon != null:
		_wagon.rolling = dir != Vector2.ZERO
		if absf(dir.x) > 2.0:
			_wagon.face(dir.x)
		return
	_rig.moving = dir != Vector2.ZERO
	if _rig.moving:
		_rig.face(dir)


## They come from both sides of the road, out of sight.
func _spring(trap: Dictionary) -> void:
	say(str(trap.get("say", "Look out!")))
	AudioManager.play_sfx(&"charge")
	var side := 0
	for f: Array in trap.foes:
		for i in int(f[2]):
			var at := position
			for reach: float in [230.0, 190.0, 260.0, 150.0, 110.0, 80.0]:
				at = position + Vector2(reach, 0).rotated((0.35 + 0.5 * i) * (1.0 if side % 2 == 0 else -1.0) + (PI if side % 4 > 1 else 0.0))
				if world.is_walkable(at) and not world.in_safe_zone(at):
					break
			side += 1
			var e: Enemy = world.spawn_enemy(f[0], int(f[1]), at, Rect2(position - Vector2(300, 220), Vector2(600, 440)))
			e.respawns = false
			e.go_for_the_hero()
			_foes.append(e)


## The hero fell: back to where they started, as if nothing had been.
func _begin_anew() -> void:
	for e: Variant in _foes:
		if is_instance_valid(e) and e.is_alive():
			e.fade()
	_foes.clear()
	on_the_way = false
	position = _path[0]
	_next = 1
	_gone = 0.0
	_sprung = 0
	_waits = false


func _arrive() -> void:
	on_the_way = false
	set_physics_process(false)
	QuestManager.record("escort", str(goal.target))
