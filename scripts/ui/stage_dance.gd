extends ContestStage
## Twenty arrows come down in time with the song of the ball.

const BEAT := 0.5  # 120 to the minute
const FIRST := 0.264  # where the first beat lies in the song
const FALL := 1.7  # seconds from the top to the line
const CLOSE := 0.17
const PERFECT := 0.075
const LINE := 470.0
const TOP := -50.0
const PAD := 104.0
const LANES := [738.0, 860.0, 982.0, 1104.0]
const WAYS := ["left", "down", "up", "right"]
const COLOURS := [Color("6fb2e8"), Color("8fd07a"), Color("f0c257"), Color("e98aa8")]
const KEYS := {"left": [KEY_LEFT, KEY_A], "down": [KEY_DOWN, KEY_S], "up": [KEY_UP, KEY_W], "right": [KEY_RIGHT, KEY_D]}
## Beats from one arrow to the next: slowly at first.
const STEPS := [2, 2, 2, 2, 2, 2, 2, 1, 1, 2, 1, 1, 2, 1, 1, 1, 1, 2, 1]
## Who dances: [pair, where they stand, how large]. The nearest last.
const COUPLES := [["potion_ignatia", Vector2(138, 420), 1.0], ["smith_tavern", Vector2(540, 420), 1.0], ["robe_honoria", Vector2(338, 556), 2.0]]

var notes: Array = []  # [lane, when, 0 to come, 1 danced, 2 missed]
var now := 0.0
var _began := 0
var _lit := [0.0, 0.0, 0.0, 0.0]
var _step := 0.0
var _joy := 0.0
var _pairs: Array = []
var _steps: Array = []  # the four pictures
var _row := 0  # steps danced without a miss
var _sparks: Array = []  # [place, way, age, colour]


func _ready() -> void:
	super()
	_steps = WAYS.map(func(w: String) -> Texture2D: return Contests.picture("step_" + w))
	var book: Dictionary = GameData.load_json(Couple.BOOK)
	for c: Array in COUPLES:
		var cell: Dictionary = book[c[0]]
		var s := Sprite2D.new()
		s.texture = load(Festival.ART % ("dance_" + c[0]))
		s.centered = false
		s.region_enabled = true
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if c[2] > 1.0 else CanvasItem.TEXTURE_FILTER_LINEAR
		s.scale = Vector2.ONE * c[2]
		s.position = c[1] - Vector2(cell.cell[0] / 2.0, float(cell.foot)) * c[2]
		s.modulate = Color.WHITE if c[2] > 1.0 else Color(0.82, 0.76, 0.84)
		s.show_behind_parent = true
		s.set_meta("cell", cell)
		add_child(s)
		_pairs.append(s)
	var at := 0.0
	var last := -1
	for i in STEPS.size() + 1:
		var lane := randi() % 4
		while lane == last and randf() < 0.75:
			lane = randi() % 4
		last = lane
		notes.append([lane, at, 0])
		if i < STEPS.size():
			at += STEPS[i] * BEAT


func go() -> void:
	super()
	var song := AudioManager.song_time()
	var lead := FALL + 0.3
	if song >= 0.0:  # so that the first arrow meets a beat
		lead += fposmod(FIRST - (song + lead), BEAT)
	now = -lead
	_began = Time.get_ticks_usec() + int(lead * 1000000.0)


func _process(delta: float) -> void:
	tick(delta)
	_joy = maxf(0.0, _joy - delta)
	_step = fposmod(_step + delta * (10.0 if _joy > 0.0 or not running else 4.0), 16.0)
	for i in _pairs.size():
		var cell: Dictionary = _pairs[i].get_meta("cell")
		_pairs[i].region_rect = Rect2(int(fposmod(_step + i * 5.0, 16.0)) * cell.cell[0], cell.rows.ball * cell.cell[1], cell.cell[0], cell.cell[1])
	for i in 4:
		_lit[i] = maxf(0.0, _lit[i] - delta * 3.4)
	for s: Array in _sparks:
		s[0] += s[1] * delta
		s[1] = s[1] * (1.0 - 2.4 * delta) + Vector2(0, 260.0) * delta
		s[2] += delta
	_sparks = _sparks.filter(func(s: Array) -> bool: return s[2] < 0.6)
	if running:
		now = (Time.get_ticks_usec() - _began) / 1000000.0 if not has_meta("own_time") else now + delta
		for n: Array in notes:
			if n[2] == 0 and now > n[1] + CLOSE:
				n[2] = 2
				_row = 0
				_told()
				word(Vector2(LANES[n[0]], LINE - 84.0), "Missed", Color("d98a7a"), 22)
		if now > notes[-1][1] + 0.9:
			finish()
	queue_redraw()


func _told() -> void:
	tally = notes.filter(func(n: Array) -> bool: return n[2] > 0).map(func(n: Array) -> int: return n[2])


func press(way: String) -> void:
	var lane := WAYS.find(way)
	_lit[lane] = 1.0
	var best: Array = []
	for n: Array in notes:
		if n[0] == lane and n[2] == 0 and absf(n[1] - now) <= CLOSE and (best.is_empty() or absf(n[1] - now) < absf(best[1] - now)):
			best = n
	if best.is_empty():
		return
	best[2] = 1
	points += 1
	_row += 1
	_joy = 1.1
	_told()
	var perfect := absf(best[1] - now) <= PERFECT
	for i in (16 if perfect else 9):
		_sparks.append([Vector2(LANES[lane], LINE), Vector2.from_angle(randf() * TAU) * randf_range(120.0, 330.0), randf() * 0.15, COLOURS[lane].lerp(Color.WHITE, randf() * 0.7)])
	word(Vector2(LANES[lane], LINE - 84.0), "Perfect" if perfect else "Good", Palette.GOLD if perfect else Palette.BONE, 27)


func key(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		for way: String in KEYS:
			if event.physical_keycode in KEYS[way] or event.keycode in KEYS[way]:
				if running:
					press(way)
				return true
	elif event is InputEventJoypadButton and event.pressed:
		var i: int = [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT].find(event.button_index)
		if i >= 0:
			if running:
				press(WAYS[i])
			return true
	return false


func touched(at: Vector2) -> void:
	for i in 4:
		if absf(at.x - LANES[i]) < 61.0:
			press(WAYS[i])
			return


func standing() -> Array:
	return ["%d of %d steps" % [points, notes.size()], ""]


func _draw() -> void:
	for c: Array in COUPLES:  # the ground under their feet
		draw_set_transform(c[1] + Vector2(0, -4), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 58.0 * c[2], Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2.ZERO)
	var board := Rect2(LANES[0] - 72.0, -4, LANES[3] - LANES[0] + 150.0, size.y + 8.0)
	draw_rect(board, Color(0.055, 0.045, 0.085, 0.84))
	for x in [board.position.x, board.end.x]:
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(0.05, 0.03, 0.03), 7.0)
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("a8813c"), 3.0)
	for i in 4:
		var x: float = LANES[i]
		var c: Color = COLOURS[i]
		var glow: float = 0.10 + 0.32 * _lit[i]
		draw_polygon(PackedVector2Array([Vector2(x - 56, 0), Vector2(x + 56, 0), Vector2(x + 56, LINE), Vector2(x - 56, LINE)]), PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c, glow), Color(c, glow)]))
		if i > 0:
			draw_line(Vector2(x - 61, 0), Vector2(x - 61, size.y), Color(1, 0.9, 0.7, 0.09), 1.0)
	draw_line(Vector2(board.position.x + 4, LINE), Vector2(board.end.x - 4, LINE), Color(Palette.GOLD, 0.45), 3.0)
	for i in 4:
		var at := Vector2(LANES[i], LINE)
		var side: float = PAD * (1.0 + 0.10 * _lit[i])
		draw_circle(at, side * 0.56, Color(0.03, 0.02, 0.04, 0.9), true, -1.0, true)
		draw_texture_rect(_steps[i], Rect2(at - Vector2.ONE * side / 2.0, Vector2.ONE * side), false, Color(0.36, 0.34, 0.42).lerp(Color.WHITE, _lit[i]))
		if _lit[i] > 0.0:
			draw_arc(at, side * (0.55 + 0.35 * (1.0 - _lit[i])), 0.0, TAU, 48, Color(COLOURS[i], _lit[i] * 0.8), 5.0, true)
	for n: Array in notes:
		var y: float = LINE - (n[1] - now) / FALL * (LINE - TOP)
		if n[2] == 1 or y < TOP or y > size.y + 60.0:
			continue
		var at := Vector2(LANES[n[0]], y)
		var close := clampf(1.0 - absf(LINE - y) / 70.0, 0.0, 1.0)
		if n[2] == 0 and close > 0.0:
			draw_circle(at, 50.0 + 8.0 * close, Color(COLOURS[n[0]], 0.28 * close), true, -1.0, true)
		draw_texture_rect(_steps[n[0]], Rect2(at - Vector2(43, 43), Vector2(86, 86)), false, Color(0.5, 0.42, 0.42, 0.45) if n[2] == 2 else Color.WHITE)
	for s: Array in _sparks:
		draw_rect(Rect2((s[0] - Vector2(3, 3)).floor(), Vector2(6, 6) * (1.0 - s[2] / 0.7)), Color(s[3], 1.0 - s[2] / 0.6))
	if _row >= 3:
		var font: Font = UITheme.FONT_HEADING
		var words := "%d in a row" % _row
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		var at := Vector2((LANES[1] + LANES[2] - wide) / 2.0, 566.0)
		draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 8, Color(0.04, 0.03, 0.05))
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Palette.GOLD)
	_draw_steps_done()


## Twenty small lights over the dancers, one for each step.
func _draw_steps_done() -> void:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.05, 0.04, 0.07, 0.78)
	plate.border_color = Color(Palette.GOLD, 0.6)
	plate.set_border_width_all(2)
	plate.border_width_top = 0
	plate.corner_radius_bottom_left = 12
	plate.corner_radius_bottom_right = 12
	draw_style_box(plate, Rect2(94, -2, 488, 38))
	for i in notes.size():
		var how: int = tally[i] if i < tally.size() else 0
		var at := Vector2(94 + 24.4 * (i + 0.5), 16)
		draw_circle(at, 8.0, Color(0.02, 0.02, 0.03), true, -1.0, true)
		draw_circle(at, 6.0, [Color(0.26, 0.24, 0.3), Color("f2c14e"), Color("a83a2c")][how], true, -1.0, true)
