extends Contest
## Eight dark lanterns around the square, and one candle to light them with. Wind makes it
## burn away much faster, unless the hero stands still and shelters it.

const MANY := 8
const GUST := 2.0  # seconds
const WARNING := 0.9
const FASTER := 5.0

var poles: Array[Pole] = []
var wind := 0.0  # seconds it still blows
var _next := 6.5
var _streaks: Streaks
var _flame: Flame


func _prepare() -> void:
	for at in spots():
		var p := Pole.create(self, at)
		world.entities.add_child(p)
		poles.append(p)
	_streaks = Streaks.new()
	var sky := CanvasLayer.new()
	sky.layer = 2
	sky.add_child(_streaks)
	add_child(sky)
	_flame = Flame.new()
	_flame.of = self
	add_child(_flame)


## Around the square, where nobody dances or stands.
func spots() -> Array[Vector2]:
	var f: Festival = world.festival
	var middle := Festival.square_of("kingdom")
	var stand: Array = GameData.load_json(Festival.DATA).stand.kingdom
	var out: Array[Vector2] = []
	for i in MANY:
		var found := false
		for k in 60:
			var turn: float = TAU * (i + 0.5) / MANY + [0.0, 0.09, -0.09, 0.18, -0.18][k % 5]
			var far: float = 1.0 + (k / 5) * 0.07 * (1 if (k / 5) % 2 == 0 else -1)
			var at := (middle + Vector2(cos(turn) * 232.0, sin(turn) * 196.0) * far).round()
			if not found and _is_free(at, f, stand) and out.all(func(o: Vector2) -> bool: return o.distance_to(at) > 70.0):
				out.append(at)
				found = true
	return out


func _is_free(at: Vector2, f: Festival, stand: Array) -> bool:
	return [Vector2.ZERO, Vector2(16, 0), Vector2(-16, 0), Vector2(0, 16), Vector2(0, -14)].all(func(o: Vector2) -> bool: return world.is_walkable(at + o)) \
		and not stand.any(func(s: Array) -> bool: return Vector2(s[0], s[1]).distance_to(at) < 30.0) \
		and (f == null or not f.couples.any(func(c: Couple) -> bool: return c.covers(at)) and not f.spec.pieces.any(func(p: Array) -> bool: return Vector2(p[1], p[2]).distance_to(at) < 44.0))


func lit() -> int:
	return poles.filter(func(p: Pole) -> bool: return p.burns).size()


func is_sheltered() -> bool:
	return world.player.velocity.length() < 6.0


func _play(delta: float) -> void:
	_next -= delta
	if _next <= WARNING and wind <= 0.0 and _next + delta > WARNING:
		_shout("Wind! Stand still", 34)
		AudioManager.play_sfx(&"dodge")
	if _next <= 0.0:
		wind = GUST
		_next = randf_range(7.0, 9.5) + GUST
	wind -= delta
	left -= delta * (FASTER if wind > 0.0 and not is_sheltered() else 1.0)
	_streaks.power = move_toward(_streaks.power, 1.0 if wind > 0.0 else 0.45 if _next < WARNING else 0.0, delta * 4.0)
	if lit() == poles.size():
		finish(poles.size() + int(left >= float(spec.seconds) / 3.0))
	elif left <= 0.0:
		finish(lit())


func _standing() -> Array:
	var words := "Light the lanterns around the square"
	if wind > 0.0:
		words = "You shelter the flame" if is_sheltered() else "The wind takes your candle! Stand still"
	elif is_on() and _next < WARNING:
		words = "Wind is coming. Stand still"
	return ["%d / %d" % [lit(), MANY], words, left / float(spec.seconds)]


func marks() -> Array:
	return poles.filter(func(p: Pole) -> bool: return not p.burns).map(func(p: Pole) -> Array: return [p.position, Contests.picture("star_lantern")])


func _clear() -> void:
	for p in poles:
		if is_instance_valid(p):
			p.go()
	poles.clear()


func _exit_tree() -> void:
	super()
	_clear()


## One lantern on its pole.
class Pole extends Node2D:
	var of: Node
	var burns := false
	var _picture: Sprite2D
	var _light: PointLight2D

	static func create(contest: Node, at: Vector2) -> Pole:
		var p := Pole.new()
		p.of = contest
		p.position = at
		return p

	func _ready() -> void:
		add_to_group("interactable")
		_picture = Sprite2D.new()
		_picture.texture = load(Festival.ART % "lantern_dark")
		Hd.fit(_picture)
		_picture.offset.y = -_picture.texture.get_height() / 2.0
		_picture.flip_h = position.x < Festival.square_of("kingdom").x
		add_child(_picture)
		var shade := Fx.shadow(0.8)
		shade.show_behind_parent = true
		add_child(shade)

	func interact_position() -> Vector2:
		return global_position

	func interact_prompt() -> String:
		return "Light it"

	func can_interact() -> bool:
		return not burns and is_instance_valid(of) and of.is_on()

	func interact(w: Node) -> void:
		burns = true
		_picture.texture = load(Festival.ART % "lantern")
		_light = w._add_lamp(position + Vector2(14 if _picture.flip_h else -14, -36), 0.55, 1.0)
		AudioManager.play_sfx(&"fire")
		Fx.text(w.fx_layer, position + Vector2(0, -74), "%d of 8" % of.lit(), Palette.GOLD, true)

	## The lit ones shine on for a moment.
	func go() -> void:
		var tw := create_tween()
		tw.tween_interval(6.0 if burns else 0.1)
		tw.tween_property(self, "modulate:a", 0.0, 0.8)
		tw.tween_callback(queue_free)

	func _exit_tree() -> void:
		if _light != null and is_instance_valid(_light) and not of_world_gone():
			(_light.get_parent() as Node)._lights.erase(_light)
			_light.queue_free()

	func of_world_gone() -> bool:
		return _light.get_parent() == null or _light.get_parent().is_queued_for_deletion() or not _light.is_inside_tree()


## The candle in the hero's hand: a flame that shrinks, and lies down in the wind.
class Flame extends Node2D:
	var of: Node
	var _drawn: Texture2D = Contests.picture("candle")

	func _ready() -> void:
		z_index = 6
		material = Festival._bright()
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _process(_delta: float) -> void:
		visible = is_instance_valid(of) and not of.over
		if visible:
			position = of.world.player.position + Vector2(9, -25)
			queue_redraw()

	## The candle grows shorter; its flame lies down in the wind.
	func _draw() -> void:
		var part: float = clampf(of.left / float(of.spec.seconds), 0.0, 1.0)
		var i := int(Time.get_ticks_msec() / 90.0) % 8
		var k := 0.30
		var base := Vector2(0, 9)
		draw_circle(Vector2(0, -12), 17.0, Color(1.0, 0.7, 0.3, 0.13))
		# holder and wax: rows 62 to 92 of the drawing; the wax above it: rows 32 to 62
		var wax := 30.0 * (0.25 + 0.75 * part)
		draw_texture_rect_region(_drawn, Rect2(base + Vector2(-32, -30) * k, Vector2(64, 30) * k), Rect2(0, 62, 64, 30))
		draw_texture_rect_region(_drawn, Rect2(base + Vector2(-32, -30 - wax) * k, Vector2(64, wax) * k), Rect2(0, 32, 64, wax))
		var lean: float = 0.0 if of.wind <= 0.0 else 0.25 if of.is_sheltered() else 0.85
		draw_set_transform(base + Vector2(0, -30 - wax) * k, lean, Vector2.ONE * (k if lean < 0.5 else k * 0.75))
		draw_texture_rect_region(_drawn, Rect2(-32, -32, 64, 34), Rect2(i * 64, 0, 64, 34))
		draw_set_transform(Vector2.ZERO)


## Wind across the screen.
class Streaks extends Control:
	var power := 0.0
	var _lines: Array = []

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in 46:
			_lines.append([randf(), randf(), randf_range(0.7, 1.4), randf_range(60.0, 190.0)])

	func _process(delta: float) -> void:
		for l: Array in _lines:
			l[0] = fposmod(l[0] + delta * l[2] * 1.15, 1.25)
		queue_redraw()

	func _draw() -> void:
		if power <= 0.01:
			return
		for l: Array in _lines:
			var at := Vector2((l[0] - 0.15) * size.x, l[1] * size.y + 9.0 * sin(l[0] * 9.0))
			draw_line(at, at + Vector2(l[3], 3), Color(0.9, 0.95, 1.0, 0.36 * power), 2.0)
