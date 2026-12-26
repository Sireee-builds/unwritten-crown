class_name Festival
extends Node2D
## A festival on the square of Ashbrook: what stands there on that day, its lights and
## what is in the air. The list is data/festivals.json. A season lasts seven days, and
## its last day is the festival.

const OPEN := false  # until all four are finished: nothing of them shows in the game, not even their achievements
const DATA := "res://data/festivals.json"
const ART := "res://assets/environments/festivals/%s.png"
const BURSTS := [Color(1.0, 0.45, 0.35), Color(1.0, 0.82, 0.4), Color(0.5, 0.78, 1.0), Color(0.75, 0.55, 1.0), Color(0.6, 1.0, 0.6)]

var world: Node
var spec: Dictionary
var _things: Array[Node] = []
var _next_burst := 0.4
var _sky: CanvasLayer  # the night does not dim the fireworks


static func all() -> Array:
	return GameData.load_json(DATA).festivals


## The festival held on this day, or {}.
static func of_day(day: int) -> Dictionary:
	var week := int(GameData.load_json(DATA).days_in_season)
	return all()[(day / week - 1) % all().size()] if day % week == 0 else {}


static func dress(w: Node, id: String) -> Festival:
	var f := Festival.new()
	f.name = "Festival"
	f.world = w
	f.spec = all().filter(func(s: Dictionary) -> bool: return s.id == id)[0]
	w.add_child(f)
	return f


func _ready() -> void:
	for p: Array in spec.pieces:
		_place(p)
	for r: Array in spec.solid:
		world._add_rect(Combat.LAYER_WORLD, Rect2(r[0], r[1], r[2], r[3]))
	if spec.has("fire"):
		var at := Vector2(spec.fire[0], spec.fire[1])
		var fire := Ambience.loop(world.entities, "beacon_fire", 16, at + Vector2(0, 1), 12.0, 1.9)
		fire.offset = Vector2(0, -26) * Hd.PX
		fire.material = _bright()
		_things.append(fire)
		world._add_lamp(at + Vector2(0, -40), 2.6, 1.3).color = Color(1.0, 0.62, 0.3)
	for d: Array in spec.dancers:
		var ring := Rect2()
		if d.size() > 3:
			ring = Rect2(d[1], d[2], d[3], d[4])
		var dancer := Dancer.invite(world, d[0], Vector2(d[1], d[2]), ring, d[5] if d.size() > 5 else 0.0)
		world.entities.add_child.call_deferred(dancer)
		_things.append(dancer)
	match str(spec.air):
		"petals":
			_litter([Color(0.86, 0.64, 0.72), Color(0.86, 0.82, 0.8)], 3600, 2.3)
			_drift([Color(1.0, 0.78, 0.86), Color(1.0, 0.96, 0.95), Color(1.0, 0.68, 0.78)], 120, Vector2(26, 20), 9.0, Vector2(5, 3))
		"leaves":
			_litter([Color(0.62, 0.3, 0.1), Color(0.5, 0.16, 0.09), Color(0.66, 0.47, 0.14)], 5200, 3.3)
			_drift([Color(0.86, 0.45, 0.14), Color(0.72, 0.22, 0.12), Color(0.9, 0.66, 0.2)], 90, Vector2(30, 24), 9.0, Vector2(7, 4))
		"snow":
			_drift([Color(1, 1, 1), Color(0.88, 0.94, 1.0)], 190, Vector2(8, 34), 9.0, Vector2(3, 3))
			_snow_cover()


func _place(p: Array) -> void:
	var s := Sprite2D.new()
	s.texture = load(ART % p[0])
	Hd.fit(s)
	s.scale *= float(p[3])
	s.flip_h = int(p[4]) == 1
	s.position = Vector2(p[1], p[2])
	s.offset = Vector2(0, -s.texture.get_height() / 2.0 - float(p[5]) * Hd.PX / float(p[3]))
	world.entities.add_child.call_deferred(s)
	_things.append(s)
	var high: float = s.texture.get_height() / Hd.PX * float(p[3])
	if p[0] in ["tree", "straw_king", "stall", "arch"]:
		var wide: float = s.texture.get_width() / Hd.PX * float(p[3])
		world.cover(s, Rect2(s.position + Vector2(-wide * 0.4, 12 - high), Vector2(wide * 0.8, high - 20)))
	if float(p[5]) == 0.0:
		var shade := Sprite2D.new()
		shade.texture = world.glow_texture()
		shade.modulate = Color(0.02, 0.03, 0.02, 0.5)
		shade.scale = Vector2(s.texture.get_width() / Hd.PX * float(p[3]) / 150.0, 0.13)
		shade.position = s.position + Vector2(3, -2)
		shade.z_index = -7
		add_child(shade)
	match str(p[0]):
		"maypole":
			var cloth := Sprite2D.new()
			cloth.texture = load(ART % "maypole_ribbons")
			cloth.offset = s.offset
			cloth.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			cloth.material = ShaderMaterial.new()
			cloth.material.shader = load("res://scripts/world/ribbons.gdshader")
			s.add_child(cloth)
		"lantern":
			world._add_lamp(s.position + Vector2(14 if s.flip_h else -14, -36), 0.95, 0.75 if spec.air == "snow" else 1.0)
		"tree":
			world._add_lamp(s.position + Vector2(0, -60), 1.7, 0.45)
		"stall", "table":
			world._add_lamp(s.position + Vector2(0, -30), 0.8, 0.45 if spec.air == "snow" else 0.8)


static func _bright() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


## Small things sailing down across the screen.
func _drift(colours: Array, many: int, speed: Vector2, life: float, size: Vector2) -> void:
	for c: Color in colours:
		var p := CPUParticles2D.new()
		var im := Image.create(int(size.x) * 2, int(size.y) * 2, false, Image.FORMAT_RGBA8)
		for x in im.get_width():
			for y in im.get_height():
				var d := Vector2((x + 0.5) / im.get_width() - 0.5, (y + 0.5) / im.get_height() - 0.5).length()
				if d < 0.5:
					im.set_pixel(x, y, Color.WHITE if d < 0.34 else Color(0.8, 0.76, 0.78))
		p.texture = ImageTexture.create_from_image(im)
		p.amount = many / colours.size()
		p.lifetime = life
		p.preprocess = life
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(380, 260)
		p.position = Vector2(-60, -90)
		p.direction = speed.normalized()
		p.spread = 16.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = speed.length() * 0.7
		p.initial_velocity_max = speed.length() * 1.3
		p.angle_max = 360.0
		p.angular_velocity_min = -90.0
		p.angular_velocity_max = 90.0
		p.scale_amount_min = 0.35
		p.scale_amount_max = 0.7
		p.color = c
		p.z_index = 25
		p.local_coords = false
		world.camera.add_child(p)
		_things.append(p)


## Petals and leaves that have come down already.
func _litter(colours: Array, many: int, size: float) -> void:
	var floor_ := Node2D.new()
	floor_.z_index = -8
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var area: Rect2 = world.village.grow(-24)
	var lie: Array = []
	for i in many:
		lie.append([area.position + Vector2(dice.randf(), dice.randf()) * area.size, dice.randf() * TAU, colours[dice.randi() % colours.size()], dice.randf_range(0.7, 1.2)])
	floor_.draw.connect(func() -> void:
		for l: Array in lie:
			floor_.draw_set_transform(l[0], l[1], Vector2(1.0, 0.62) * l[3])
			floor_.draw_rect(Rect2(-size / 2, -size / 2, size, size), l[2].darkened(0.35))
			floor_.draw_rect(Rect2(-size / 2, -size / 2, size * 0.8, size * 0.7), l[2]))
	add_child(floor_)


## Snow lies on the square and the grass around it, thinner where people walk.
func _snow_cover() -> void:
	var r := ColorRect.new()
	var area: Rect2 = world.village
	r.position = area.position
	r.size = area.size
	r.z_index = -9
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/world/snow_cover.gdshader")
	m.set_shader_parameter("size", area.size)
	r.material = m
	add_child(r)


func _process(delta: float) -> void:
	if spec.air != "fireworks" or world._dark < 0.35 or world.indoors != "":
		return
	_next_burst -= delta
	if _next_burst <= 0.0:
		_next_burst = randf_range(0.5, 1.4)
		var screen := get_viewport_rect().size
		_burst(Vector2(randf_range(0.12, 0.88) * screen.x, randf_range(0.10, 0.34) * screen.y))


func _burst(at: Vector2, age := 0.0) -> void:
	if _sky == null:
		_sky = CanvasLayer.new()
		_sky.layer = 1
		add_child(_sky)
	var b := Burst.new()
	b.position = at
	b.age = age
	b.colour = BURSTS.pick_random()
	b.wide = randf_range(95.0, 150.0)
	_sky.add_child(b)


func _exit_tree() -> void:
	for t in _things:
		if is_instance_valid(t):
			t.queue_free()


## One rocket that has burst: sparks fly out, slow down, sink and go out.
class Burst extends Node2D:
	const LASTS := 2.1

	var colour: Color
	var wide := 120.0
	var age := 0.0
	var _sparks: Array = []  # [direction, how far, how long, colour]

	func _ready() -> void:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add
		var other := colour.lerp(Color(1.0, 0.9, 0.6), 0.75)
		for i in 64:
			var inner := i % 3 == 0
			_sparks.append([Vector2.from_angle(i * TAU / 64.0 + randf_range(-0.06, 0.06)), (0.5 if inner else 1.0) * randf_range(0.86, 1.04), randf_range(0.75, 1.0), other if inner else colour])

	func _process(delta: float) -> void:
		age += delta
		if age > LASTS:
			queue_free()
		queue_redraw()

	func _at(spark: Array, t: float) -> Vector2:
		return spark[0] * wide * float(spark[1]) * (1.0 - exp(-3.4 * t)) + Vector2(0, 26.0 * t * t)

	func _draw() -> void:
		if age < 0.0:
			return
		if age < 0.2:
			draw_circle(Vector2.ZERO, 26.0 * (1.0 - age / 0.2), Color(1, 0.95, 0.85, 0.8))
		for spark: Array in _sparks:
			var left: float = 1.0 - age / (LASTS * float(spark[2]))
			if left <= 0.0:
				continue
			var head := _at(spark, age)
			var tail := _at(spark, maxf(0.0, age - 0.22))
			var c: Color = spark[3]
			draw_line(tail, tail.lerp(head, 0.6), Color(c, 0.30 * left), 2.0)
			draw_line(tail.lerp(head, 0.5), head, Color(c, 0.75 * left), 3.0)
			draw_rect(Rect2((head - Vector2(2, 2)).floor(), Vector2(4, 4)), Color(c.lerp(Color.WHITE, 0.6), minf(1.0, left * 1.6)))
