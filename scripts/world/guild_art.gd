class_name GuildArt
extends RefCounted
## The pictures of the eight adventurers and of what their skills look like, as
## tools/pack_adventurers.py laid them out (data/npcs/guild_art.json).

const PATH := "res://data/npcs/guild_art.json"
const SHEET := "res://assets/guild/%s.png"
const FACE := "res://assets/guild/faces/%s.png"
const FX := "res://assets/guild/fx/%s.png"
const TICK := 1.0 / 15.0  # what all of it was drawn to
const DOT := 45.0 / 200.0  # the drawings are 200 dots tall, the people 45


static func book() -> Dictionary:
	return GameData.load_json(PATH)


static func face(who: String) -> Texture2D:
	return load(FACE % who)


## Is their picture there already? On the web it is fetched last of all.
static func is_there() -> bool:
	return GameParts.guild_there()


## Shows one of the packed pictures so that its point lies on the node's own spot.
static func _put(s: Sprite2D, cell: Array, flip: bool) -> void:
	s.region_rect = Rect2(cell[0], cell[1], cell[2], cell[3])
	s.flip_h = flip
	s.offset = Vector2(-(cell[4] + cell[2]) if flip else cell[4], cell[5])


## One of the eight, drawn. The feet stand on the node's own spot.
class Figure:
	extends Sprite2D

	const LOOPS := ["stand", "walk"]

	var who := ""
	var clip := "stand"
	var pace := 1.0
	var _way := "south"
	var _left := false
	var _time := 0.0
	var _clips: Dictionary

	func _init(id: String) -> void:
		who = id
		_clips = GuildArt.book().people[id]
		texture = load(GuildArt.SHEET % id)
		centered = false
		region_enabled = true
		region_filter_clip_enabled = true
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		scale = Vector2.ONE / float(GuildArt.book().dots)
		_show()

	func info(of: String) -> Dictionary:
		return _clips[of]

	func play(what: String) -> void:
		if what == clip and what in LOOPS:
			return
		clip = what
		_time = 0.0
		pace = 1.0
		_show()

	## Turns to look this way.
	func look(dir: Vector2) -> void:
		if dir.length() < 0.01:
			return
		_left = dir.x < 0.0 if absf(dir.x) > 0.01 else _left
		if absf(dir.x) > absf(dir.y) * 2.0:
			_way = "east"
		elif absf(dir.y) > absf(dir.x) * 2.0:
			_way = "south" if dir.y > 0.0 else "north"
		else:
			_way = "south-east" if dir.y > 0.0 else "north-east"
		_show()

	func side() -> float:
		return -1.0 if _left else 1.0

	func ticks() -> int:
		return int(_time / GuildArt.TICK)

	func is_over() -> bool:
		return not clip in LOOPS and ticks() >= _shows().size()

	func _drawn() -> String:
		var at: Dictionary = _clips[clip].at
		if at.has(_way):
			return _way
		if "-" in _way and at.has("east"):
			return "east"
		return "south" if at.has("south") and not at.has("east") else "east"

	func _shows() -> Array:
		return _clips[clip].shows[_drawn()]

	func _process(delta: float) -> void:
		_time += delta * pace
		_show()

	func _show() -> void:
		var shows := _shows()
		var at := ticks()
		var i := int(shows[at % shows.size() if clip in LOOPS else mini(at, shows.size() - 1)])
		self_modulate.a = 0.0 if i < 0 else 1.0
		if i >= 0:
			var way := _drawn()
			GuildArt._put(self, _clips[clip].at[way][i], _left and not way in ["south", "north"])


## Something a skill makes, on its way or at its place. It is gone when it is over.
class Effect:
	extends Sprite2D

	var kind := ""
	var time := 0.0
	var lasts := 0.0  # 0: once through all its pictures
	var turned := false  # to the left
	var _cells: Array
	var _step := 0.0

	func _init(what: String, left := false, size := 1.0) -> void:
		kind = what
		turned = left
		var def: Dictionary = GuildArt.book().fx[what]
		_cells = def.at
		_step = float(def.ticks) * GuildArt.TICK
		texture = load(GuildArt.FX % what)
		centered = false
		region_enabled = true
		region_filter_clip_enabled = true
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		scale = Vector2.ONE * float(def.scale) * size
		var lit := CanvasItemMaterial.new()
		lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = lit
		_show()

	func _process(delta: float) -> void:
		time += delta
		if time >= (lasts if lasts > 0.0 else _step * _cells.size()):
			queue_free()
			return
		_show()

	func _show() -> void:
		GuildArt._put(self, _cells[int(time / _step) % _cells.size()], turned)
