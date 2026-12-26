extends ContestStage
## Apples bob up in the tub for a moment: red ones are wanted, green ones cost time.

const PLACES := [Vector2(296, 318), Vector2(440, 376), Vector2(590, 310), Vector2(740, 376), Vector2(884, 318)]
const SIDE := 122.0
const SOUR := 3.0  # seconds
const TUB := Vector2(97, 118)

var left := 0.0
var up: Array = [{}, {}, {}, {}, {}]  # {red, age, stays, taken}
var _next := 0.2
var _t := 0.0
var _tub: Texture2D
var _apples := {}


func _ready() -> void:
	super()
	left = float(spec.seconds)
	_tub = Contests.picture("tub")
	_apples = {true: Contests.picture("apple_red"), false: Contests.picture("apple_green")}


func _process(delta: float) -> void:
	_t += delta
	tick(delta)
	if running:
		left -= delta
		for i in up.size():
			if not up[i].is_empty():
				up[i].age += delta
				if up[i].age > up[i].stays:
					up[i] = {}
		_next -= delta
		if _next <= 0.0:
			_rise()
		if left <= 0.0 or points >= int(spec.of):
			finish()
	queue_redraw()


## They come faster and stay shorter as time goes by.
func _rise() -> void:
	var late := 1.0 - left / float(spec.seconds)
	_next = randf_range(0.55, 0.95) * (1.0 - 0.35 * late)
	var free := range(up.size()).filter(func(i: int) -> bool: return up[i].is_empty())
	if free.is_empty():
		return
	var i: int = free.pick_random()
	up[i] = {"red": randf() < 0.5, "age": 0.0, "stays": lerpf(1.6, 0.95, late), "taken": false}
	show_strip("splash", 7, PLACES[i] + Vector2(0, -8), 120.0, Color(1, 1, 1, 0.75), 16.0)


func grab(i: int) -> void:
	if i < 0 or i >= up.size() or up[i].is_empty() or up[i].taken:
		return
	show_strip("splash", 7, PLACES[i] + Vector2(0, -22), 230.0, Color.WHITE, 13.0)
	if up[i].red:
		points += 1
		tally.append(1)
		AudioManager.play_sfx(&"pickup")
		word(PLACES[i] - Vector2(0, 104), "%d" % points, Palette.GOLD, 42)
	else:
		left -= SOUR
		flash(Color(0.55, 0.85, 0.2, 0.28))
		AudioManager.play_sfx(&"ui_back")
		word(PLACES[i] - Vector2(0, 104), "Sour! -%d s" % int(SOUR), Color("b9ea74"), 30)
	up[i].taken = true
	up[i].stays = up[i].age + 0.16


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		for code: int in [event.keycode, event.physical_keycode]:
			for base: int in [KEY_1, KEY_KP_1]:
				if code >= base and code < base + PLACES.size():
					if running:
						grab(code - base)
					return true
	return false


func touched(at: Vector2) -> void:
	var best := -1
	for i in PLACES.size():
		if at.distance_to(PLACES[i] - Vector2(0, 20)) < 82.0 and (best < 0 or at.distance_to(PLACES[i]) < at.distance_to(PLACES[best])):
			best = i
	grab(best)


func standing() -> Array:
	return ["%d of %d red apples" % [points, int(spec.of)], Contest.clock(maxf(0.0, left))]


func _draw() -> void:
	draw_texture(_tub, TUB)
	var font: Font = UITheme.FONT_HEADING
	# the light on the water never lies still
	for i in 9:
		var x := 590.0 + 350.0 * sin(i * 2.4 + _t * 0.11)
		var y := 330.0 + 66.0 * sin(i * 1.7 + _t * 0.17)
		var wide := 34.0 + 16.0 * sin(_t * 1.4 + i)
		draw_line(Vector2(x - wide, y), Vector2(x + wide, y), Color(1, 1, 1, 0.20 + 0.12 * sin(_t * 1.9 + i * 2.0)), 3.0)
	for i in PLACES.size():
		var at: Vector2 = PLACES[i]
		var a: Dictionary = up[i]
		for ring in 2:  # where one may come up the water moves
			var old := fposmod(_t * 0.35 + ring * 0.5 + i * 0.19, 1.0)
			draw_set_transform(at + Vector2(0, 28), 0.0, Vector2(1.0, 0.32))
			draw_arc(Vector2.ZERO, 30.0 + 44.0 * old, 0.0, TAU, 44, Color(0.93, 1.0, 1.0, 0.55 * (1.0 - old)), 5.0, true)
		draw_set_transform(Vector2.ZERO)
		if not a.is_empty():
			var out := clampf(minf(a.age / 0.16, (a.stays - a.age) / 0.16), 0.0, 1.0)
			var side: float = SIDE * (1.0 + (0.22 if a.taken else 0.0))
			var tex: Texture2D = _apples[a.red]
			var shown := 0.80 * out  # the rest of it stays under the water
			var bob := 4.0 * sin(_t * 5.0 + i)
			var lift: float = -80.0 * (1.0 - out) if a.taken else 0.0
			draw_set_transform(at + Vector2(0, 32 + bob), 0.0, Vector2(1.0, 0.3))
			draw_circle(Vector2.ZERO, 54.0 * out, Color(0.05, 0.28, 0.38, 0.45))
			draw_set_transform(Vector2.ZERO)
			draw_texture_rect_region(tex, Rect2(at.x - side / 2.0, at.y + 34.0 - side * shown + bob + lift, side, side * shown), Rect2(0, 0, tex.get_width(), tex.get_height() * shown))
			draw_set_transform(at + Vector2(0, 32 + bob), 0.0, Vector2(1.0, 0.3))
			draw_arc(Vector2.ZERO, 50.0, 0.10, PI - 0.10, 30, Color(0.92, 1.0, 1.0, 0.9 * out), 8.0, true)
			draw_set_transform(Vector2.ZERO)
		if not InputManager.touch:
			var words := str(i + 1)
			var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
			draw_circle(at + Vector2(0, 66), 17.0, Color(Palette.GOLD, 0.8), true, -1.0, true)
			draw_circle(at + Vector2(0, 66), 15.0, Color(0.07, 0.06, 0.09), true, -1.0, true)
			draw_string(font, at + Vector2(-wide / 2.0, 73), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Palette.BONE)
	draw_strips()
	draw_flash()
	draw_tally(_apples[true], int(spec.of), 34.0)
	# the time that is left, along the lower edge
	var part := clampf(left / float(spec.seconds), 0.0, 1.0)
	draw_rect(Rect2(0, size.y - 9, size.x, 9), Color(0.04, 0.03, 0.05, 0.85))
	draw_rect(Rect2(0, size.y - 7, size.x * part, 6), Color("e06a4a") if part < 0.25 else Color("e8b94c"))
