class_name KingdomThings
extends Node
## Everything that stands in the kingdom: tens of thousands of trees, houses,
## stones and lamps. Only those in the squares around the camera are there; the
## others are made when the hero comes near and go when they are far behind.

const KING := "res://assets/environments/kingdom/props/"
const GREEN := "res://assets/environments/greenfield/props/"
const FLOW := "res://assets/environments/kingdom/flow/"
## What gives light after dark: how far above its foot, how far it reaches, how bright.
const LIGHTS := {"lamp": [50, 1.0, 1.0], "campfire": [12, 1.15, 0.85], "brazier": [40, 1.0, 0.95], "great_forge": [40, 1.2, 0.8], "fire_cauldron": [70, 1.2, 0.95],
	"demon_portal": [70, 1.4, 1.0], "shrine": [26, 0.8, 0.9], "altar": [32, 0.8, 0.9], "crystals": [30, 0.8, 0.6], "castle_front": [90, 2.0, 0.6], "city_tower": [77, 1.0, 0.7], "city_tower_low": [92, 1.2, 0.9], "city_gate": [80, 1.8, 0.8], "camp_great_hut": [78, 1.2, 0.9]}
const LIT_HOUSES := ["house", "mansion", "guild_hall", "jeweller", "potion_shop", "robe_maker", "spellbook_shop", "tavern", "watermill", "cottage", "hall"]

var world: Node2D
var map: Dictionary
var _names: Array = []
var _here := {}  # Vector2i -> [its nodes, its lights]
var _flat: Node2D
var _moving: Array[Sprite2D] = []  # with several pictures, one after the other
var _add: CanvasItemMaterial


func build(w: Node2D) -> void:
	world = w
	map = w.map
	_names = map.sprites.keys()
	_flat = Node2D.new()
	_flat.name = "Flat"
	_flat.z_index = -8
	world.add_child(_flat)
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	process_mode = Node.PROCESS_MODE_ALWAYS


static func texture_of(name: String, spec: Dictionary) -> Texture2D:
	return load((KING if spec.king else GREEN) + name + ".png")


func _view() -> Rect2:
	var middle: Vector2 = world.camera.get_screen_center_position() if world.camera != null else world.home_spot
	return Rect2(middle - Vector2(320, 180), Vector2(640, 360))


func _process(_delta: float) -> void:
	if world.camera == null or world.indoors != "":
		return
	bring(_view())
	var now := Time.get_ticks_msec() / 1000.0
	for s in _moving:
		var strip: Array = s.get_meta("strip")
		s.frame = int(now * float(strip[3]) + float(s.get_meta("begin"))) % int(strip[2])


## What reaches into this part of the map is there after this, whatever it takes; a
## little more around it comes one square at a time.
func bring(view: Rect2) -> void:
	var side := float(map.square)
	var need := view.grow_individual(110, 24, 110, 200)  # tall things stand below the edge of the picture
	var soon := view.grow_individual(420, 340, 420, 560)
	var spare := true
	for y in range(int(floor(soon.position.y / side)), int(floor(soon.end.y / side)) + 1):
		for x in range(int(floor(soon.position.x / side)), int(floor(soon.end.x / side)) + 1):
			var key := Vector2i(x, y)
			if _here.has(key):
				continue
			var must := Rect2(Vector2(key) * side, Vector2(side, side)).intersects(need)
			if must or spare:
				spare = spare and must
				_make(key)
	for key: Vector2i in _here.keys():
		if not Rect2(Vector2(key) * side, Vector2(side, side)).intersects(view.grow(1000.0)):
			_clear(key)


func _make(key: Vector2i) -> void:
	var nodes := []
	var lights := []
	_here[key] = [nodes, lights]
	var q: Dictionary = map.squares.get("%d,%d" % [key.x, key.y], {})
	for t: Array in q.get("t", []):
		if t[0] is String:
			_flowing(t, nodes)
			continue
		var name: String = _names[int(t[0])]
		var spec: Dictionary = map.sprites[name]
		var s := Sprite2D.new()
		if name == OwnHouse.PICTURE:
			name = "own_house_%d" % maxi(OwnHouse.stage(), 1)
			if OwnHouse.stage() == 0:
				nodes.append(_for_sale(Vector2(t[1] + 40.0, t[2] + 12.0)))
		s.texture = texture_of(name, spec)
		s.centered = false
		var parts := Vector2(1, 1)
		if spec.has("strip"):
			parts = Vector2(spec.strip[0], spec.strip[1])
			s.hframes = int(parts.x)
			s.vframes = int(parts.y)
			s.set_meta("strip", spec.strip)
			s.set_meta("begin", key.x * 3 + nodes.size())
			_moving.append(s)
		var picture := Vector2(s.texture.get_size()) / parts
		var size := Vector2(spec.w, spec.h) * float(t[5])
		var foot := float(spec.get("foot", 2.0))  # how much of it lies below the line where it stands
		s.offset = Vector2(-picture.x / 2.0, -picture.y * (1.0 - foot / float(spec.h)))
		s.position = Vector2(t[1], t[2])
		s.scale = size / picture
		s.flip_h = int(t[4]) == 1
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var c: Array = map.tints[int(t[3])]
		s.modulate = Color(c[0], c[1], c[2])
		(_flat if int(t[6]) < 0 else world.entities).add_child(s)
		nodes.append(s)
		if size.y > 50.0 and int(t[6]) >= 0 and name != "bridge_rail":
			world.cover(s, Rect2(s.position - Vector2(size.x / 2.0, size.y - 2.0), size).grow(-4))
		HouseLife.bring(s, name, nodes.size() + key.x * 3 + key.y, world.glow_texture())
		if name == "campfire":  # those of Greenfield: Ambience
			var fire := HouseLife.strip(s, "fire_campfire", 4, Vector2.ZERO, 9.0, nodes.size())
			fire.offset = Vector2(0, -28) * Hd.PX
			fire.material = FlameRow.bright()
		if name == "great_forge":  # the beacon on its tower
			lights.append(world._add_lamp(s.position + Vector2(80, -146), 1.0, 0.85))
		if LIGHTS.has(name):
			var l: Array = LIGHTS[name]
			lights.append(world._add_lamp(s.position + Vector2(0, -float(l[0])), l[1], l[2]))
			if name == "demon_portal":
				lights[-1].color = Color(1.0, 0.25, 0.15)
			elif name == "crystals":
				lights[-1].color = Color(0.6, 0.45, 1.0)
		elif LIT_HOUSES.any(func(h: String) -> bool: return name.contains(h)):
			lights.append(world._add_lamp(s.position + Vector2(0, -float(spec.h) * 0.2), 1.1, 0.4))
	for g: Array in map.glow:
		if int(floor(float(g[0]) / float(map.square))) == key.x and int(floor(float(g[1]) / float(map.square))) == key.y:
			nodes.append(_shine(Vector2(g[0], g[1]), float(g[2]), Color(1.0, 0.33, 0.06, 0.34)))
	for kind: Array in [["c", Combat.LAYER_WORLD], ["l", Combat.LAYER_WATER]]:
		if not q.has(kind[0]):
			continue
		var body := StaticBody2D.new()
		body.collision_layer = kind[1]
		body.collision_mask = 0
		for r: Array in q[kind[0]]:
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(r[2], r[3])
			shape.shape = box
			shape.position = Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
			body.add_child(shape)
		world.add_child(body)
		nodes.append(body)


## Fire over the lava, and the falling water with the spray at its foot.
func _flowing(t: Array, nodes: Array) -> void:
	var at := Vector2(t[1], t[2])
	var s := Sprite2D.new()
	s.centered = false
	s.position = at
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	match str(t[0]):
		"~flames":
			s.texture = load(FLOW + "flames.png")
			s.hframes = 16
			s.offset = Vector2(-56, -124)
			s.scale = Vector2.ONE * float(t[5]) * 46.0 / 112.0
			s.flip_h = int(t[4]) == 1
			s.set_meta("strip", [16, 1, 16, 12])
			var lit := CanvasItemMaterial.new()
			lit.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			s.material = lit
			world.entities.add_child(s)
			nodes.append(_shine(at + Vector2(0, -16), 110.0 * float(t[5]) + 40.0, Color(1.0, 0.47, 0.16, 0.26)))
		"~fall":
			var half := float(t[7])
			var whole := Vector2(half * 2.0 + 72.0, 246.0)  # with room for the spray
			var paint := ShaderMaterial.new()
			paint.shader = preload("res://scripts/world/waterfall.gdshader")
			paint.set_shader_parameter("current", KingdomGround.current())
			paint.set_shader_parameter("half_wide", half)
			paint.set_shader_parameter("size", whole)
			s.texture = load("res://assets/fx/dot.png")
			s.scale = whole / Vector2(s.texture.get_size())
			s.position = at - Vector2(whole.x / 2.0, 190.0)
			s.material = paint
			_flat.add_child(s)
	if s.has_meta("strip"):
		s.set_meta("begin", int(t[7]))
		_moving.append(s)
	nodes.append(s)


func _shine(at: Vector2, reach: float, color: Color) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = world.glow_texture()
	s.scale = Vector2.ONE * reach / 128.0
	s.position = at
	s.modulate = color
	s.material = _add
	_flat.add_child(s)
	return s


func _for_sale(at: Vector2) -> Sprite2D:
	var sign := Sprite2D.new()
	sign.texture = load(KING + "house_for_sale.png")
	sign.offset.y = -sign.texture.get_height() / 2.0
	sign.position = at
	sign.scale = Vector2.ONE * 40.0 / sign.texture.get_height()
	sign.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	world.entities.add_child(sign)
	return sign


## Makes the squares again in which such a thing stands.
func renew(name: String) -> void:
	var which := _names.find(name)
	for key: Vector2i in _here.keys():
		if map.squares.get("%d,%d" % [key.x, key.y], {}).get("t", []).any(func(t: Array) -> bool: return not t[0] is String and int(t[0]) == which):
			_clear(key)
			_make(key)


func _clear(key: Vector2i) -> void:
	for n: Node in _here[key][0]:
		if n is Sprite2D:
			_moving.erase(n)
		n.queue_free()
	for l: Node in _here[key][1]:
		world._lights.erase(l)
		l.queue_free()
	world.uncover(Rect2(Vector2(key) * float(map.square), Vector2.ONE * float(map.square)))
	_here.erase(key)
