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
