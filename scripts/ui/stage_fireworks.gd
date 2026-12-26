extends ContestStage
## Ten rockets climb over the square. Each has to be set off while it is inside its ring.

const MANY := 10
const RING := 56.0
const GROUND := 508.0
const COLOURS := [Color("ffd670"), Color("ff8a7a"), Color("8fc4ff"), Color("a6f0a0"), Color("e0a6ff")]

var flown := 0  # how many have gone up
var at := Vector2.ZERO
var ring := Vector2.ZERO
var _from := Vector2.ZERO
var _speed := 0.0
var _flying := false
var _rest := 0.4
var _smoke: Array = []  # [place, age]
var _rocket: Texture2D
var _ring: Texture2D
var _crate: Texture2D
var _t := 0.0
var _sky: Control


func _ready() -> void:
	super()
	_rocket = Contests.picture("rocket_fly")
	_ring = Contests.picture("ring")
	_crate = Contests.picture("crate")
	_sky = Control.new()
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sky)


func _launch() -> void:
	flown += 1
	_flying = true
	_from = Vector2(590.0 + randf_range(-150.0, 150.0), GROUND)
	ring = Vector2(randf_range(150.0, 1030.0), randf_range(130.0, 235.0))
	at = _from
	_speed = 310.0 + flown * 28.0
	AudioManager.play_sfx(&"dodge", 0.15)


func _process(delta: float) -> void:
	tick(delta)
	_t += delta
	for s: Array in _smoke:
		s[1] += delta
	_smoke = _smoke.filter(func(s: Array) -> bool: return s[1] < 0.9)
	if running:
		if _flying:
			at += (ring - _from).normalized() * _speed * delta
			_smoke.append([at - (ring - _from).normalized() * 62.0 + Vector2(randf_range(-4, 4), 0), 0.0])
			if at.y < ring.y - RING - 30.0:
				_miss("Too late")
		else:
			_rest -= delta
			if _rest <= 0.0:
				if flown >= MANY:
					finish()
				else:
					_launch()
	queue_redraw()


func press() -> void:
	if not _flying:
		return
	if at.distance_to(ring) <= RING:
		points += 1
		tally.append(1)
		_flying = false
		_rest = 0.75
		_burst(at, at.distance_to(ring) < 20.0)
		AudioManager.play_sfx(&"shockwave", 0.2)
		word(ring + Vector2(0, 96), "Perfect" if at.distance_to(ring) < 20.0 else "Good", Palette.GOLD, 30)
	else:
		_miss("Too early" if at.y > ring.y else "Too late")


func _miss(why: String) -> void:
	tally.append(2)
	show_strip("burst", 7, at, 90.0, Color(0.6, 0.55, 0.55), 16.0)
	_flying = false
	_rest = 0.75
	word(at.clamp(Vector2(60, 60), Vector2(1110, 520)), why, Color("d98a7a"), 26)


## A good one opens once, a perfect one twice, and the square lights up in its colour.
func _burst(where: Vector2, perfect: bool) -> void:
	var c: Color = COLOURS.pick_random()
	show_strip("burst", 7, where, 470.0 if perfect else 330.0, c, 9.0)
	if perfect:
		show_strip("burst", 7, where, 230.0, COLOURS.pick_random(), 7.0, 0.3)
	flash(Color(c, 0.30 if perfect else 0.18))
	for i in 2:
		var b := Festival.Burst.new()
		b.position = where
		b.age = -0.12 * i
		b.colour = Festival.BURSTS.pick_random()
		b.wide = (250.0 if perfect else 180.0) - 70.0 * i
		_sky.add_child(b)


func key(event: InputEvent) -> bool:
	if event.is_echo():
		return false
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and event.keycode == KEY_SPACE):
		if running:
			press()
		return true
	return false


func touched(_at: Vector2) -> void:
	press()


func standing() -> Array:
	return ["%d of %d rockets" % [points, MANY], "Rocket %d" % maxi(flown, 1)]


func _draw() -> void:
	draw_flash()
	var box := _crate.get_size() * 1.7
	for s: Array in _smoke:
		var old: float = s[1] / 0.9
		draw_circle(s[0] + Vector2(0, 18.0 * old), 4.0 + 13.0 * old, Color(1.0, 0.75 - 0.3 * old, 0.45, 0.30 * (1.0 - old)))
	draw_strips()
	if _flying:
		var off := at.distance_to(ring)
		var near := off <= RING
		var color := Color("ffe9a0") if near else Color(1, 1, 1, 0.8)
		draw_circle(ring, RING + 4.0, Color(color, 0.24 if near else 0.07), true, -1.0, true)
		# a second ring closes in on the first: when they meet, it is time
		var far := RING + 6.0 + maxf(0.0, off - 8.0) * 0.42
		draw_arc(ring, far, 0.0, TAU, 72, Color(color, clampf(1.25 - far / 220.0, 0.0, 0.85)), 4.0, true)
		var side := (RING + 20.0) * 2.0 * (1.06 if near else 1.0)
		draw_set_transform(ring, _t * 0.35)
		draw_texture_rect(_ring, Rect2(-Vector2.ONE * side / 2.0, Vector2.ONE * side), false, Color(1.25, 1.2, 1.0) if near else Color(0.86, 0.84, 0.82))
		draw_set_transform(at, (ring - _from).angle() + PI / 2.0)
		draw_frame(_rocket, 8, int(_t * 16.0) % 8, Rect2(-46, -62, 96, 192))  # its paper tube lies on the spot
		draw_set_transform(Vector2.ZERO)
	draw_set_transform(Vector2(590, GROUND + 66), 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, box.x * 0.54, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(_crate, Rect2(Vector2(590 - box.x / 2.0, GROUND + 70 - box.y), box), false)
	draw_tally(_rocket, MANY, 34.0, Rect2(30, 2, 34, 118))
