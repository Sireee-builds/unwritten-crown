class_name Portal
extends Node2D
## An old travel portal, one in each part of the world (data/portals.json). It
## sleeps, dark and overgrown, until the hero goes there and activates it. From then on it leads
## to every other one that is awake, for gold. Its light is low, and grows only
## while the hero stands before it.

const ART := "res://assets/environments/greenfield/props/travel_portal%s.png"
const GREEN := "res://assets/environments/greenfield/props/%s.png"
const NEAR := 62.0
const IDLE := 0.26  # how much light there is with nobody near

var id := ""
var spec := {}
var world: Node2D
var _light: ShaderMaterial
var _lamp: PointLight2D
var _power := 0.0
var _burst := 0.0


static func places() -> Dictionary:
	var all := GameData.load_json("res://data/portals.json").duplicate()
	all.erase("_comment")
	return all


## Where one steps out of it.
static func front(which: String) -> Vector2:
	var at: Array = places()[which].at
	return Vector2(at[0], at[1] + 26.0)


static func is_awake(which: String) -> bool:
	return bool(EventManager.get_flag(StringName("portal_" + which)))


static func awake() -> Array:
	return places().keys().filter(is_awake)


static func build(w: Node2D) -> void:
	var all := places()
	for key: String in all:
		if all[key].map == w.map_id():
			var p := Portal.new()
			p.id = key
			p.spec = all[key]
			p.world = w
			p.name = "Portal_" + key
			p.position = Vector2(all[key].at[0], all[key].at[1])
			w.entities.add_child(p)


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("portals")
	var tint := Color(spec.stone[0], spec.stone[1], spec.stone[2])
	var shade := Sprite2D.new()  # it stands on the ground
	shade.texture = world.glow_texture()
	shade.modulate = Color(0.02, 0.03, 0.02, 0.62)
	shade.scale = Vector2(0.52, 0.17)
	shade.position = Vector2(2, 6)
	shade.z_index = -7
	add_child(shade)
	var stones := Sprite2D.new()
	stones.texture = load(ART % "")
	stones.offset = Vector2(0, -stones.texture.get_height() / 2.0 + 56.0)  # the pillars stand at this height, the steps come forward
	stones.modulate = tint
	Hd.fit(stones)
	add_child(stones)
	var glow := Sprite2D.new()
	glow.texture = load(ART % "_light")
	glow.offset = stones.offset
	Hd.fit(glow)
	_light = ShaderMaterial.new()
	_light.shader = load("res://scripts/world/portal.gdshader")
	_light.set_shader_parameter("light", Vector3(spec.light[0], spec.light[1], spec.light[2]) / 255.0)
	glow.material = _light
	add_child(glow)
	var high := stones.texture.get_height() / Hd.PX
	set_meta("stays", true)
	world.cover(self, Rect2(position + Vector2(-34, 16 - high), Vector2(68, high - 22)))
	for a: Array in spec.around:
		var s := Sprite2D.new()
		s.texture = load(GREEN % a[0])
		s.offset = Vector2(0, -s.texture.get_height() / 2.0 + 4.0)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.scale = Vector2.ONE * float(a[3]) / s.texture.get_width()
		s.flip_h = int(a[4]) == 1
		s.modulate = tint.lerp(Color.WHITE, 0.45)
		s.position = position + Vector2(a[1], a[2])
		world.entities.add_child.call_deferred(s)
	world._add_rect(Combat.LAYER_WORLD, Rect2(position + Vector2(-42, -16), Vector2(84, 15)))
	_lamp = world._add_lamp(position + Vector2(0, -28), 0.55, 0.0)
	_lamp.color = Color(spec.light[0] / 255.0, spec.light[1] / 255.0, spec.light[2] / 255.0)
	_power = IDLE if is_awake(id) else 0.0
	_shine()


func _process(delta: float) -> void:
	if world.player == null or not world.near(position):
		return
	var close: bool = world.indoors == "" and world.player.position.distance_to(position + Vector2(0, 14)) < NEAR
	_burst = move_toward(_burst, 0.0, delta * 1.3)
	_power = move_toward(_power, (0.9 if close else IDLE) if is_awake(id) else 0.0, delta * 0.8)
	_shine()


func _shine() -> void:
	_light.set_shader_parameter("power", _power + _burst)
	_lamp.set_meta("power", 0.5 * _power + _burst)


func _wake() -> void:
	EventManager.set_flag(StringName("portal_" + id))
	AudioManager.play_sfx(&"portal_wake")
	_burst = 0.9
	var others := awake().size() - 1
	world.hud.show_area("The portal of %s wakes" % str(spec.name).trim_prefix("The "), "Activate another one, and you can step from one to the other." if others == 0 else "It leads to %d other%s." % [others, "" if others == 1 else "s"], world.region())


## Somebody steps in here, or out.
func flash(going_in := false) -> void:
	_burst = 1.0
	if going_in:
		AudioManager.play_portal(id)
	else:
		AudioManager.play_sfx(&"portal")


func interact_position() -> Vector2:
	return global_position + Vector2(0, 14)


func interact_prompt() -> String:
	return "Travel" if is_awake(id) else "Activate"


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	if not is_awake(id):
		_wake()
	elif w.may_step_through():
		w.hud.open_portal(id)
