class_name Fx
extends RefCounted
## One-shot visual effects in the world: sprite-sheet animations and
## floating combat text. Everything frees itself when done.

const SHEETS := {
	"slash": ["res://assets/fx/slash.png", 4, 72],
	"spark": ["res://assets/fx/spark.png", 4, 24],
	"puff": ["res://assets/fx/puff.png", 5, 16],
	"arcane": ["res://assets/fx/arcane_hit.png", 5, 32],
	"blast": ["res://assets/fx/mage_blast.png", 7, 48],
	"light": ["res://assets/fx/light_hit.png", 5, 32],
	"ice": ["res://assets/fx/ice_burst.png", 4, 56],
	"fire": ["res://assets/fx/firebolt.png", 4, 16],
}


static func anim(parent: Node, kind: String, pos: Vector2, rotation := 0.0, scale := 1.0,
		tint := Color.WHITE, fps := 18.0, flip_v := false) -> Sprite2D:
	var spec: Array = SHEETS[kind]
	var s := Sprite2D.new()
	s.texture = load(spec[0])
	s.hframes = spec[1]
	s.position = pos
	s.rotation = rotation
	Hd.fit(s)
	s.scale *= scale
	s.flip_v = flip_v
	s.modulate = tint
	s.z_index = 5
	if kind == "slash":
		s.offset = Vector2(16, 0) * Hd.PX  # the arc's pivot sits at the wielder
	parent.add_child(s)
	var frames: int = spec[1]
	var tw := s.create_tween()
	tw.tween_property(s, "frame", frames - 1, frames / fps).from(0)
	tw.tween_property(s, "modulate:a", 0.0, 0.08)
	tw.tween_callback(s.queue_free)
	return s


## The strips painted for the kingdom's monsters: how many drawings each has.
const STRIPS := {"arrow": 8, "axe": 9, "bite": 8, "blow": 8, "burst": 7, "claw": 5, "curse": 8, "dark": 8, "dust": 6, "ember": 8, "feather": 9, "fireslash": 8, "greenfire": 8,
	"hands": 9, "heal": 9, "judgment": 9, "knife": 8, "lava": 9, "meteor": 8, "poison": 8, "portal": 9, "quake": 8, "rock": 8, "rush": 5, "seal": 9,
	"shadow": 9, "shadowcut": 8, "shaman": 8, "shock": 9, "slash": 8, "smoke": 8, "spark": 6, "spit": 8, "straw": 7, "sweep": 9, "thrust": 4, "trail": 8, "violetfire": 8,
	"warcry": 7, "wave": 9, "wing": 8, "wraith": 8}


## A drawing of such a strip, `width` game pixels wide.
static func still(kind: String, width: float, tint := Color.WHITE) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/foes/fx/%s.png" % kind)
	s.hframes = STRIPS[kind]
	Hd.fit(s, s.texture.get_width() / float(s.hframes) / width)
	s.modulate = tint
	return s


## A ring of flames that springs up around `at` and runs outwards over the ground. They
## stand in `parent` like people do, so the far ones are behind whoever is in the middle.
static func flames(parent: Node, kind: String, at: Vector2, reach: float, seconds := 0.9) -> void:
	var many := clampi(int(reach / 5.0), 10, 22)
	for i in many:
		var way := Vector2.from_angle(TAU * i / many) * Vector2(1.0, 0.72)
		var wide := reach * 0.62 * randf_range(0.85, 1.15)
		var s := still(kind, wide)
		s.offset.y = -s.texture.get_height() * 0.44  # the foot of the flames is where it stands
		s.flip_h = randf() < 0.5
		s.position = at + way * reach * 0.35
		s.modulate.a = 0.0
		parent.add_child(s)
		var tw := s.create_tween().set_parallel()
		tw.tween_property(s, "position", at + way * reach, seconds * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(s, "modulate:a", 1.0, 0.08)
		tw.tween_method(func(t: float) -> void: s.frame = (int(t * 15.0) + i * 3) % s.hframes, 0.0, seconds, seconds)
		tw.tween_property(s, "modulate:a", 0.0, seconds * 0.35).set_delay(seconds * 0.65)
		tw.chain().tween_callback(s.queue_free)


## Plays a strip once.
static func strip(parent: Node, kind: String, pos: Vector2, width: float, rotation := 0.0, flip := false, tint := Color.WHITE, fps := 16.0) -> Sprite2D:
	var s := still(kind, width, tint)
	s.position = pos
	s.rotation = rotation
	s.flip_h = flip
	s.z_index = 5
	parent.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "frame", s.hframes - 1, s.hframes / fps).from(0)
	tw.tween_property(s, "modulate:a", 0.0, 0.1)
	tw.tween_callback(s.queue_free)
	return s


static func ring(parent: Node, pos: Vector2, gold := true, grow := 2.2, time := 0.5) -> void:
	var s := Sprite2D.new()
	s.texture = load("res://assets/fx/ring_gold.png" if gold else "res://assets/fx/ring_arcane.png")
	s.position = pos
	Hd.fit(s)
	s.scale = Vector2(0.3, 0.15) / Hd.PX
	s.z_index = 4
	parent.add_child(s)
	var tw := s.create_tween().set_parallel()
	tw.tween_property(s, "scale", Vector2(grow, grow * 0.5) / Hd.PX, time).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "modulate:a", 0.0, time)
	tw.chain().tween_callback(s.queue_free)


## Floating numbers and words over a head.
static func text(parent: Node, pos: Vector2, value: String, color: Color, big := false) -> void:
	var l := Label.new()
	l.text = value
	l.z_index = 50
	l.add_theme_font_size_override("font_size", 22 if big else 16)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04))
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(160, 32)
	l.scale = Vector2(0.5, 0.5)  # drawn at twice the size, so it stays crisp under the x2 camera
	l.position = pos - Vector2(40, 8) + Vector2(randf_range(-5, 5), 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 22.0, 0.75).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


static func shadow(size := 1.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/fx/shadow.png")
	s.scale = Vector2(size, size)
	s.position = Vector2(0, -1)
	s.show_behind_parent = true
	return s
