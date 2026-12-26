class_name Festival
extends Node2D
## A festival on the square of Ashbrook or of Valedorn: what stands there on those days, its
## lights, what is in the air, and who dances. Everything is in data/festivals.json. Ashbrook
## and Valedorn have a calendar each and know nothing of the other's. The people go there on
## their own feet when the music begins, and home again when it ends (Npc._next).

const DATA := "res://data/festivals.json"
const ART := "res://assets/environments/festivals/%s.png"
const SONG := "res://assets/audio/music/festival_%d.ogg"
const BURSTS := [Color(1.0, 0.45, 0.35), Color(1.0, 0.82, 0.4), Color(0.5, 0.78, 1.0), Color(0.75, 0.55, 1.0), Color(0.6, 1.0, 0.6)]
const UNSEEN := 640.0  # so far from the hero it is put up and taken down
const FLAMES := 16  # pictures of the bonfire
const STAY_AWAY := ["guard", "rounds", "follow", "walk", "still", "night"]  # those of Valedorn who have work to do (kingdom_days.json)

var world: Node
var spec: Dictionary
var middle := Vector2.ZERO
var couples: Array[Couple] = []
var _things: Array[Node] = []
var _air: Array[Node] = []
var _lamps: Array[PointLight2D] = []
var _solid: StaticBody2D
var _next_burst := 0.4
var _sky: CanvasLayer  # the night does not dim the fireworks
var _comes := {}  # who goes there, as far as asked
var _edges := {}  # who watches from where
var _host: Npc
var _sign: Sprite2D
var _song := false  # its music is playing
var _danced := false
var statue: Sprite2D  # the Straw King on his pole
var cleared := false  # everybody has stepped back to the edge of the square


static func all() -> Array:
	return GameData.load_json(DATA).festivals


## When a place has its festivals: {first, every, lasts, order}. On the test link there is one
## every other day, to see them all soon.
static func plan(place: String) -> Dictionary:
	var book := GameData.load_json(DATA)
	var out: Dictionary = {"lasts": book.lasts}.merged(book.calendar[place])
	return out.merged({"first": 1, "every": 2, "lasts": 1}, true) if TestHero.on() else out


## The festival held on this day in "greenfield" or in "kingdom", or {}.
static func on(place: String, day := TimeManager.day) -> Dictionary:
	var when := plan(place)
	var since := day - int(when.first)
	if since < 0 or since % int(when.every) >= int(when.lasts):
		return {}
	var which: String = when.order[since / int(when.every) % when.order.size()]
	return all().filter(func(f: Dictionary) -> bool: return f.id == which)[0]


## What the character window tells of a place: {name, on, words, part (0 to 1 of the wait, or of the festival)}.
static func timer(place: String) -> Dictionary:
	var today := TimeManager.day
	var now := on(place, today)
	var day := today
	while on(place, day).is_empty() == now.is_empty():  # when it changes: it begins, or is over
		day += 1
	var left := (day - today) * TimeManager.MINUTES_PER_DAY - TimeManager.minute_of_day
	var when := plan(place)
	var whole := int(when.lasts) if not now.is_empty() else mini(day - 1, int(when.every) - int(when.lasts))
	return {"name": (on(place, day) if now.is_empty() else now).name, "on": not now.is_empty(), "part": clampf(1.0 - left / float(whole * TimeManager.MINUTES_PER_DAY), 0.0, 1.0),
		"words": ("Begins in %s" if now.is_empty() else "Now! It lasts another %s") % _span(left)}


## In days and hours of the game.
static func _span(minutes: int) -> String:
	var days := minutes / TimeManager.MINUTES_PER_DAY
	var hours := minutes % TimeManager.MINUTES_PER_DAY / 60
	var parts := []
	if days > 0:
		parts.append("%d day%s" % [days, "" if days == 1 else "s"])
	if hours > 0:
		parts.append("%d hour%s" % [hours, "" if hours == 1 else "s"])
	return " ".join(parts) if not parts.is_empty() else "less than an hour"


## The festival that stands on the square now, "" if there is none.
static func here() -> String:
	var up: Array = Engine.get_main_loop().get_nodes_in_group("festival")
	return up[0].spec.id if not up.is_empty() else ""


static func dress(w: Node, id: String) -> Festival:
	var f := Festival.new()
	f.name = "Festival"
	f.world = w
	f.spec = all().filter(func(s: Dictionary) -> bool: return s.id == id)[0]
	w.festival = f
	w.add_child(f)
	return f


## Asked a few times a second: puts up what today brings and takes down what is over, where
## the hero does not see it happen. Tells what is coming.
static func look(w: Node, first := false) -> void:
	var today := on(w.map_id())
	var up: Festival = w.festival
	if (up.spec.id if up != null else "") != today.get("id", ""):
		var at := square_of(w.map_id())
		if first or w.indoors != "" or SceneManager.is_dark() or w.player.position.distance_to(at) > UNSEEN:
			if up != null:
				up.queue_free()
				w.festival = null
			if not today.is_empty():
				dress(w, today.id)
	_tell(w, today)


static func square_of(place: String) -> Vector2:
	var at: Array = GameData.load_json(DATA).middle[place]
	return Vector2(at[0], at[1])


static func _tell(w: Node, today: Dictionary) -> void:
	if TimeManager.minute_of_day < 8 * 60 or TimeManager.minute_of_day >= 20 * 60 or int(w.get_meta("told_of_feast", 0)) == TimeManager.day:
		return
	w.set_meta("told_of_feast", TimeManager.day)
	var before := on(w.map_id(), TimeManager.day - 1)
	var after := on(w.map_id(), TimeManager.day + 1)
	var where := "Ashbrook" if w.map_id() == "greenfield" else "Valedorn"
	if today.is_empty() and not after.is_empty():
		w.hud.show_area("Tomorrow: %s" % after.name, "The square of %s is being made ready." % where)
	elif not today.is_empty() and before.is_empty():
		w.hud.show_area(today.name, "It has begun. Music and dancing on the square from noon until late.")
	elif not today.is_empty() and after.is_empty():
		w.hud.show_area(today.name, "The last day. Tonight they dance once more.")


func _ready() -> void:
	add_to_group("festival")
	middle = square_of(spec.place)
	for p: Array in spec.pieces:
		_place(p)
	_solid = StaticBody2D.new()
	_solid.collision_layer = Combat.LAYER_WORLD
	_solid.collision_mask = 0
	add_child(_solid)
	for r: Array in spec.solid:
		var box := RectangleShape2D.new()
		box.size = Vector2(r[2], r[3])
		var shape := CollisionShape2D.new()
		shape.shape = box
		shape.position = Vector2(r[0], r[1]) + box.size / 2.0
		_solid.add_child(shape)
		world.stand_in_the_way(Rect2(r[0], r[1], r[2], r[3]), true)
	for c: Array in spec.couples:
		_invite(Couple.create(self, c[0], spec.id, Vector2(c[1], c[2])))
	for s: Array in spec.solos:
		_invite(Couple.create(self, "solo_" + s[1], spec.id, Vector2(s[2], s[3]), Vector2(s[4], s[5]) if s.size() > 4 else Vector2.ZERO, s[6] if s.size() > 4 else 0.0))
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
	_danced = is_dancing()
	_house_them.call_deferred(true)


func _invite(c: Couple) -> void:
	world.entities.add_child.call_deferred(c)
	couples.append(c)
	_things.append(c)


## Who lives outside the wall sleeps in the village as long as it lasts.
func _house_them(first := false) -> void:
	var beds: Dictionary = spec.get("beds", {})
	if beds.is_empty():
		return
	var late := first and VillageGates.closing(TimeManager.minute_of_day)
	for n: Node in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id in beds and (late or n.room == ""):
			n.lodge(beds[n.npc_id])
			if late:
				n.be_home()


func is_dancing() -> bool:
	var hours: Array = GameData.load_json(DATA).dance
	return TimeManager.minute_of_day >= int(hours[0]) and TimeManager.minute_of_day < int(hours[1])


## Where this one could be now because of the festival. Empty: they live as always.
## One place alone is theirs to dance.
func stops(n: Npc) -> Array:
	if not is_dancing():
		return []
	if n.npc_id == Contests.spec(spec.id).host:
		return [_edge(n)] if cleared else [Contests.spec(spec.id).at]
	if cleared and comes(n):
		return [_edge(n)]
	for c in couples:
		if n.npc_id in c.who:
			return [c.place_of(n.npc_id)]
	return GameData.load_json(DATA).stand[spec.place] if comes(n) else []


func is_dancer(n: Npc) -> bool:
	return couples.any(func(c: Couple) -> bool: return n.npc_id in c.who)


## Room for a fight on the square, or back to the dance.
func clear_square(yes: bool) -> void:
	if cleared == yes:
		return
	cleared = yes
	if yes:
		for c in couples:
			c.scatter()
	for n: Node in get_tree().get_nodes_in_group("npcs"):
		if comes(n):
			n._wait = randf_range(0.0, 0.5) if yes else randf_range(1.0, 5.0)
			n.hurry = 2.6 if yes else 1.0
			if yes and n.room == "" and not n._leaving and n.dances == null:  # at once, whatever they were about to do
				n._head_for(_edge(n))


## Where this one watches from.
func _edge(n: Npc) -> Array:
	if not _edges.has(n.npc_id):
		var best := middle + Vector2(0, 190)
		for k in 40:
			var i := _edges.size() + k * 5
			var at := middle + Vector2(cos(i * 0.83) * 205.0, sin(i * 0.83) * 158.0).round()
			if world.is_walkable(at) and world.is_walkable(at + Vector2(0, 8)) and _edges.values().all(func(o: Array) -> bool: return Vector2(o[0], o[1]).distance_to(at) > 30.0) \
				and not world.route(middle + Vector2(0, 50), at).is_empty():
				best = at
				break
		var way := middle - best
		_edges[n.npc_id] = [best.x, best.y, ("right" if way.x > 0.0 else "left") if absf(way.x) > absf(way.y) else "down" if way.y > 0.0 else "up"]
	return _edges[n.npc_id]


## Whether this one goes to festivals here: whoever lives in the village or in the city and is not on duty.
func comes(n: Npc) -> bool:
	if not _comes.has(n.npc_id):
		_comes[n.npc_id] = is_dancer(n) or (n.npc_id == Contests.spec(spec.id).host and not n is Guest) or (not n is Guest and not STAY_AWAY.any(func(k: String) -> bool: return n.def.has(k)) \
			and not n.npc_id in ["prisoner_knight", "prisoner_thief", "guard_captain"] and (spec.place == "greenfield" or world.village.has_point(n.home)))
	return _comes[n.npc_id]


## Places others leave free: where couples dance, and where something stands.
func holds(spot: Vector2, n: Npc) -> bool:
	return is_dancing() and (Vector2(Contests.spec(spec.id).at[0], Contests.spec(spec.id).at[1]).distance_to(spot) < 30.0 and n.npc_id != Contests.spec(spec.id).host or couples.any(func(c: Couple) -> bool: return not n.npc_id in c.who and c.covers(spot)) \
		or spec.solid.any(func(r: Array) -> bool: return Rect2(r[0], r[1], r[2], r[3]).grow(14.0).has_point(spot)))


func _place(p: Array) -> void:
	var s := Sprite2D.new()
	s.texture = load(ART % p[0])
	if p[0] == "bonfire":
		s.hframes = FLAMES
		s.material = _bright()
		_burn(s)
	Hd.fit(s)
	s.scale *= float(p[3])
	s.flip_h = int(p[4]) == 1
	s.position = Vector2(p[1], p[2])
	s.offset = Vector2(0, -s.texture.get_height() / 2.0 - float(p[5]) * Hd.PX / float(p[3]))
	world.entities.add_child.call_deferred(s)
	_things.append(s)
	if p[0] == "straw_king":
		statue = s
	var high: float = s.texture.get_height() / Hd.PX * float(p[3])
	if p[0] in ["tree", "straw_king", "stall", "arch", "prize_stall"]:
		var wide: float = _wide(s) / Hd.PX * float(p[3])
		world.cover(s, Rect2(s.position + Vector2(-wide * 0.4, 12 - high), Vector2(wide * 0.8, high - 20)))
	if float(p[5]) == 0.0:
		var shade := Sprite2D.new()
		shade.texture = world.glow_texture()
		shade.modulate = Color(0.02, 0.03, 0.02, 0.5)
		shade.scale = Vector2(_wide(s) / Hd.PX * float(p[3]) / 150.0, 0.13)
		shade.position = s.position + Vector2(3, -2)
		shade.z_index = -7
		add_child(shade)
	StillLife.bring(s, p[0], int(p[1]), world.glow_texture())
	match str(p[0]):
		"maypole":
			var cloth := Sprite2D.new()
			cloth.texture = load(ART % "maypole_ribbons")
			cloth.offset = s.offset
			cloth.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			cloth.material = ShaderMaterial.new()
			cloth.material.shader = load("res://scripts/world/ribbons.gdshader")
			s.add_child(cloth)
		"bonfire":
			_lamp(s.position + Vector2(0, -34), 2.6, 1.3).color = Color(1.0, 0.62, 0.3)
		"lantern":
			_lamp(s.position + Vector2(14 if s.flip_h else -14, -36), 0.95, 0.75 if spec.air == "snow" else 1.0)
		"tree":
			_lamp(s.position + Vector2(0, -60), 1.7, 0.45)
		"prize_stall":
			_prizes(s)
			var look := RoomSpot.create("prizes", s.position + Vector2(0, 8), spec.name)
			world.entities.add_child.call_deferred(look)
			_things.append(look)
			_lamp(s.position + Vector2(0, -44), 0.9, 0.45 if spec.air == "snow" else 0.8)
		"stall", "table":
			var taste := RoomSpot.create("feast", s.position + Vector2(0, 8), spec.name)
			world.entities.add_child.call_deferred(taste)
			_things.append(taste)
			_lamp(s.position + Vector2(0, -30), 0.8, 0.45 if spec.air == "snow" else 0.8)


## On the stall lies what can be won today, and on its shelves what the other festivals give.
func _prizes(stall: Sprite2D) -> void:
	var others := Contests.all().keys().filter(func(id: String) -> bool: return id != spec.id)
	for i in others.size() + 1:
		var today := i == others.size()
		var one := Sprite2D.new()
		one.texture = Contests.picture(Contests.spec(spec.id if today else others[i]).prize.id)
		one.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		one.scale = Vector2.ONE * (0.42 if today else 0.25)
		var at := Vector2(252, 268) if today else Vector2(172 + i * 80, 163) if i < 3 else Vector2(152 + (i - 3) * 200, 219)
		one.position = stall.offset + at - Vector2(stall.texture.get_size()) / 2.0
		stall.add_child(one)


static func _wide(s: Sprite2D) -> float:
	return s.texture.get_width() / float(s.hframes)


## The flames: 16 pictures, the last leads back to the first.
func _burn(s: Sprite2D) -> void:
	var t := s.create_tween().set_loops()
	t.tween_property(s, "frame", FLAMES - 1, (FLAMES - 1) / 11.0).from(0)
	t.tween_interval(1.0 / 11.0)


func _lamp(at: Vector2, reach: float, power: float) -> PointLight2D:
	var l: PointLight2D = world._add_lamp(at, reach, power)
	_lamps.append(l)
	return l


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
		_air.append(p)


## As far as petals, leaves and snow lie: the whole village, or the square of the city.
func _ground() -> Rect2:
	return world.village if spec.place == "greenfield" else Rect2(middle - Vector2(420, 350), Vector2(840, 700))


## Petals and leaves that have come down already.
func _litter(colours: Array, many: int, size: float) -> void:
	var floor_ := Node2D.new()
	floor_.z_index = -8
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var area := _ground().grow(-24)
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
	var area := _ground()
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
	var near: bool = world.indoors == "" and world.player.position.distance_to(middle) < 1100.0
	for p in _air:
		p.visible = near
	if _danced != is_dancing():  # they set out one after the other, and go home the same way
		_danced = not _danced
		for n: Node in get_tree().get_nodes_in_group("npcs"):
			if comes(n):
				if _danced:
					n._wait = minf(n._wait, randf_range(0.5, 14.0))
				else:
					get_tree().create_timer(randf_range(0.5, 14.0)).timeout.connect(n._on_period.bind(TimeManager.period()))
	_house_them()
	_play_song()
	_show_host()
	if near and world.player.position.distance_to(middle) < 300.0:
		_open()
	if near and _danced and world.player.position.distance_to(middle) < 300.0 and AchievementManager.counted("fest:" + spec.id) == 0:
		AchievementManager.note("fest:" + spec.id)
	if spec.air != "fireworks" or world._dark < 0.35 or not near:
		return
	_next_burst -= delta
	if _next_burst <= 0.0:
		_next_burst = randf_range(0.5, 1.4)
		var screen := get_viewport_rect().size
		_burst(Vector2(randf_range(0.12, 0.88) * screen.x, randf_range(0.10, 0.34) * screen.y))


## Over whoever runs the contest hangs its prize, so that they are found in the crowd.
func _show_host() -> void:
	var who := Contests.spec(spec.id)
	if _host == null or not is_instance_valid(_host):
		_host = null
		for n: Node in get_tree().get_nodes_in_group("npcs"):
			if n.npc_id == who.host and not n is Guest:
				_host = n
	if _sign == null:
		_sign = Sprite2D.new()
		_sign.texture = Contests.picture(who.prize.id)
		_sign.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_sign.scale = Vector2.ONE * 24.0 / _sign.texture.get_width()
		_sign.material = _bright()
		_things.append(_sign)
		world.fx_layer.add_child(_sign)
	_sign.visible = _host != null and _host.visible and _host.room == "" and Contests.run_by(world, who.host) != "" and not _host._bubble.visible and _host.position.distance_to(host_place()) < 40.0
	if _sign.visible:
		_sign.position = _host.position + Vector2(0, (-96.0 if _host.marker() in ["!", "?"] else -80.0) + 2.0 * sin(Time.get_ticks_msec() / 380.0))


func host_place() -> Vector2:
	var at: Array = Contests.spec(spec.id).at
	return Vector2(at[0], at[1])


## Its own song near the square while they dance; elsewhere the tune the player has chosen.
func _play_song() -> void:
	var far: float = world.player.position.distance_to(middle)
	var wanted: bool = _danced and world.indoors == "" and far < (760.0 if _song else 620.0)
	var path := SONG % int(spec.song)
	if wanted and AudioManager.current_music() != path:
		AudioManager.play_music(path, 2.0)
	elif _song and not wanted:
		AudioManager.play_theme(2.0)
	_song = wanted


## The first time the hero comes to the square, a painting of it. Once each time it is held.
func _open() -> void:
	var from := TimeManager.day
	while not on(spec.place, from - 1).is_empty():
		from -= 1
	var mark := "%s %d" % [spec.id, from]
	if GameManager.character.get("saw_feast", "") == mark or TimeManager.minute_of_day < 8 * 60 or world.hud.is_modal() or SceneManager.is_dark() or DisplayServer.get_name() == "headless" and not has_meta("show"):
		return
	GameManager.character.saw_feast = mark
	world.hud.narrate("Valedorn" if spec.place == "kingdom" else "Ashbrook", [{"title": spec.name, "text": spec.about, "painting": "festivals/" + spec.id}], [["To the square", world.hud.close_dialogue]])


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
	if _song:
		AudioManager.play_theme(2.0)
	if world.is_queued_for_deletion() or not world.is_inside_tree():
		return
	for c in couples:
		if is_instance_valid(c):
			c.scatter()
	for r: Array in spec.solid:
		world.stand_in_the_way(Rect2(r[0], r[1], r[2], r[3]), false)
	for l in _lamps:
		world._lights.erase(l)
		l.queue_free()
	for key: Vector2i in world._tall:
		world._tall[key] = world._tall[key].filter(func(entry: Array) -> bool: return not entry[0] in _things)
	world._faded = world._faded.filter(func(s: Variant) -> bool: return not s in _things)
	for t in _things:
		if is_instance_valid(t):
			t.queue_free()
	for n: Node in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id in spec.get("beds", {}):
			n.leave_lodging()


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
