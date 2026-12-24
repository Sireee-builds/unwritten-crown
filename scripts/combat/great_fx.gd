class_name GreatFx
extends Sprite2D
## The painted effects of the skills from level 10 up (tools/level10_fx.py).
## Each plays its opening once, then loops until its time is over, and leaves by
## fading or by playing the opening backwards. One dot is half a game pixel.

const SHEETS := {  # columns, how many of them are the opening, drawings a second
	"star_circle": [22, 6, 18.0], "soul_circle": [22, 6, 18.0], "meteor": [8, 0, 16.0],
	"meteor_blast": [12, 12, 14.0], "meteor_crater": [1, 0, 1.0], "meteor_fire": [8, 0, 12.0], "grave": [16, 8, 18.0],
}
const DOT := 0.5
const UNDER := -2  # below the fallen, above the ground

const NEEDS := {
	"archmage": ["star_circle", "meteor", "meteor_blast", "meteor_crater", "meteor_fire"],
	"necromancer": ["soul_circle", "grave", "../enemies/skeleton_knight"],
}

static var _warm := {}  # kept, so that the first cast does not wait for its pictures

var _t := 0.0
var _life := 0.0
var _opening := 0
var _rate := 12.0
var _shuts := false  # leaves by playing its opening backwards


## Loads what a path's skills show, before they are needed.
static func warm(path: String) -> void:
	for kind: String in NEEDS.get(path, []):
		if not _warm.has(kind):
			_warm[kind] = load("res://assets/fx/%s.png" % kind if not kind.begins_with("..") else "res://assets/" + kind.trim_prefix("../") + ".png")


## `foot` lifts the picture so that this row of the sheet stands on `at`;
## without it the picture is centred there. `seconds` 0 plays the opening only.
static func put(parent: Node, kind: String, at: Vector2, seconds := 0.0, foot := -1.0) -> GreatFx:
	var s := GreatFx.new()
	var spec: Array = SHEETS[kind]
	s.texture = load("res://assets/fx/%s.png" % kind)
	s.hframes = spec[0]
	s._opening = spec[1]
	s._rate = spec[2]
	s._life = seconds if seconds > 0.0 else spec[1] / float(spec[2])
	s.position = at
	Hd.fit(s, 1.0 / DOT)
	if foot >= 0.0:
		s.offset.y = s.texture.get_height() / 2.0 - foot
	parent.add_child(s)
	return s


func _process(delta: float) -> void:
	_t += delta
	var left := _life - _t
	if left <= 0.0:
		queue_free()
		return
	if _shuts and left < _opening / _rate:
		frame = clampi(int(left * _rate), 0, _opening - 1)
	elif int(_t * _rate) < _opening:
		frame = int(_t * _rate)
	elif hframes > _opening:
		frame = _opening + (int(_t * _rate) - _opening) % (hframes - _opening)
	if not _shuts and hframes > _opening:
		self_modulate.a = clampf(left / 0.3, 0.0, 1.0)


## A flash of coloured light on everything around, which then dies down.
static func glow(world: Node, at: Vector2, color: Color, reach: float, peak: float, rise: float, fall: float) -> void:
	if world == null or world.get("_glow_tex") == null:
		return
	var light := PointLight2D.new()
	light.texture = world._glow_tex
	light.texture_scale = reach
	light.color = color
	light.energy = 0.0
	light.position = at
	world.add_child(light)
	var tw := light.create_tween()
	tw.tween_property(light, "energy", peak, rise)
	tw.tween_property(light, "energy", 0.0, fall)
	tw.tween_callback(light.queue_free)


# --- Meteor --------------------------------------------------------------------------
const FALLS := 0.6  # from the first line of the circle to the blow
const METEOR_REACH := 72.0


## A star circle writes itself on the ground, and the burning star comes down on it.
static func meteor(p: Player, at: Vector2, power: float) -> void:
	var ground := p.get_parent()
	put(ground, "star_circle", at, FALLS + 0.3).z_index = UNDER
	glow(p.world, at, Color(1.0, 0.6, 0.3), 1.6, 0.7, FALLS, 0.1)
	var stone := put(p._fx_parent(), "meteor", at + Vector2(-190, -230), FALLS + 0.02)
	stone.create_tween().tween_property(stone, "position", at + Vector2(-13, -23), FALLS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	AudioManager.play_sfx(&"cast", 0.1)
	SkillMoves.later(p, FALLS, _strikes_down.bind(p, at, power))


static func _strikes_down(p: Player, at: Vector2, power: float) -> void:
	var ground := p.get_parent()
	SkillMoves.hit_around(p, at, METEOR_REACH, 2.4 * power, {"burn": 3, "knockback": 120.0, "stun": 0.35})
	put(ground, "meteor_crater", at, 3.6).z_index = UNDER
	put(p._fx_parent(), "meteor_blast", at + Vector2(0, -15))
	for spot in [Vector2(-26, 4), Vector2(22, 1), Vector2(-2, 17)]:
		var fire := put(ground, "meteor_fire", at + spot, randf_range(3.0, 3.4), 66.0)
		fire._t = randf() * 0.4
	var embers := SkillMoves.area(p, at, 46.0, 3.0, 0.75, Color.WHITE, func(a: SkillArea) -> void:
		for e in a.enemies():
			p.deal(e, 0.15 * power, {"burn": 1, "knockback": 0.0}))
	embers.visible = false
	embers._next = 0.75
	glow(p.world, at, Color(1.0, 0.62, 0.3), 2.4, 1.0, 0.05, 0.7)
	glow(p.world, at, Color(1.0, 0.5, 0.2), 1.3, 0.8, 0.4, 3.0)
	SkillMoves.shake(p, 0.95)
	AudioManager.play_sfx(&"slam")
	AudioManager.play_sfx(&"fire")
