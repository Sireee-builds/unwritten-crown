class_name Npc
extends CharacterBody2D
## A villager. Talk with E; quest givers show a marker over their head:
##   !  a quest to offer     ?  a quest ready to hand in     ...  in progress

const INTERACT_RANGE := 34.0

var npc_id := ""
var def: Dictionary = {}
var home := Vector2.ZERO
var world: Node
var rig: CharacterRig

var _marker: Label
var _name_label: Label
var _target := Vector2.ZERO
var _wait := 2.0
var _rng := RandomNumberGenerator.new()


static func create(id: String, at: Vector2) -> Npc:
	var n := Npc.new()
	n.npc_id = id
	n.def = GameData.npc(id)
	n.home = at
	n.position = at
	return n


func _ready() -> void:
	_rng.seed = hash(npc_id)
	add_to_group("interactable")
	add_to_group("npcs")
	collision_layer = Combat.LAYER_WORLD
	collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER | Combat.LAYER_PLAYER
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 7.0
	shape.shape = c
	shape.position = Vector2(0, -4)
	add_child(shape)
	add_child(Fx.shadow(0.75))
	rig = CharacterRig.new()
	add_child(rig)
	rig.build(rig_appearance(), str(def.get("class", "")))
	_name_label = _label(def.get("name", npc_id), 7, Palette.BONE, -60)
	_name_label.visible = false
	_marker = _label("", 12, Palette.GOLD, -76)
	_target = home


func _label(text: String, size: int, color: Color, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size * 2)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 32)
	l.scale = Vector2(0.5, 0.5)
	l.position = Vector2(-60, y)
	l.z_index = 30
	add_child(l)
	return l


## The NPC's look; the mother shares the player's skin tone and hair colour.
func rig_appearance() -> Dictionary:
	var app: Dictionary = GameData.default_appearance()
	app.merge(def.get("appearance", {}), true)
	for key in def.get("inherit", []):
		app[key] = GameManager.character.get("appearance", {}).get(key, app.get(key))
	return app


func display_name() -> String:
	return str(def.get("name", npc_id))


func quests() -> Array:
	return def.get("quests", [])


## "!" / "?" / "..." / "" for the head marker and the minimap.
func marker() -> String:
	for q in quests():
		if QuestManager.is_ready(StringName(q)):
			return "?"
	for q in quests():
		if QuestManager.is_available(StringName(q)):
			return "!"
	for q in quests():
		if QuestManager.state(StringName(q)) == QuestManager.State.ACTIVE:
			return "..."
	return ""


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return "Talk"


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	if w.player != null:
		rig.face(w.player.global_position - global_position)
		w.player.rig.face(global_position - w.player.global_position)
	w.hud.open_npc(self)


func _physics_process(delta: float) -> void:
	var seen: bool = world == null or world.near(global_position)
	rig.set_process(seen)
	if not seen:
		return
	var m := marker()
	_marker.text = m
	_marker.add_theme_color_override("font_color", Palette.MUTED_TEXT if m == "..." else Palette.GOLD)
	_marker.position.y = -76 + sin(Time.get_ticks_msec() / 250.0) * 1.5
	var p: Node = world.player if world != null else null
	_name_label.visible = p != null and p.global_position.distance_to(global_position) < 90.0
	var wander := float(def.get("wander", 0))
	if wander <= 0.0 or (p != null and p.global_position.distance_to(global_position) < 50.0):
		velocity = Vector2.ZERO
		rig.moving = false
		return
	var to := _target - global_position
	if to.length() < 4.0:
		velocity = Vector2.ZERO
		_wait -= delta
		if _wait <= 0.0:
			_wait = _rng.randf_range(2.0, 5.0)
			_target = home + Vector2(_rng.randf_range(-wander, wander), _rng.randf_range(-wander, wander) * 0.6)
			if world != null and not world.is_walkable(_target):
				_target = home
	else:
		velocity = to.normalized() * 34.0
		rig.face(velocity)
	rig.moving = velocity.length() > 1.0
	move_and_slide()
	if get_slide_collision_count() > 0:
		_target = global_position
