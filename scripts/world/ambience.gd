class_name Ambience
extends RefCounted
## Looping life on the map: fires, chimney smoke and glints on the water.

## Chimney tops, measured from the middle of each building's base.
const CHIMNEYS := {"cottage": Vector2(-46, -128), "lodge": Vector2(-53, -122), "farmhouse": Vector2(-43, -122),
	"shop": Vector2(-45, -124), "house_stone": Vector2(-38, -117), "house_tile": Vector2(-36, -117)}

static var _cache := {}


static func loop(parent: Node, fx: String, frames: int, at: Vector2, fps: float, scale := 1.0, z := 0) -> AnimatedSprite2D:
	if not _cache.has(fx):
		var sheet: Texture2D = load("res://assets/fx/%s.png" % fx)
		var set := SpriteFrames.new()
		var w := sheet.get_width() / frames
		for i in frames:
			var cell := AtlasTexture.new()
			cell.atlas = sheet
			cell.region = Rect2(i * w, 0, w, sheet.get_height())
			set.add_frame(&"default", cell)
		_cache[fx] = set
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _cache[fx]
	s.position = at
	Hd.fit(s)
	s.scale *= scale
	s.z_index = z
	s.speed_scale = fps / 5.0
	parent.add_child(s)
	s.play(&"default")
	s.frame = randi() % frames
	return s


static func build(world: Node) -> void:
	for p in world.map.props:
		var base := Vector2(p.x, p.y)
		if p.s == "campfire":
			var fire := loop(world.entities, "fire_campfire", 4, base + Vector2(0, 1), 9.0)
			fire.offset = Vector2(0, -28) * Hd.PX
		elif p.s == "furnace":
			var flame := loop(world.entities, "fire_furnace", 4, base + Vector2(0, 1), 9.0, 0.6)
			flame.offset = Vector2(0, -36) * Hd.PX
		elif CHIMNEYS.has(p.s):
			var smoke := loop(world.entities, "smoke", 4, base + Vector2(0, 1), 3.0)
			smoke.offset = (CHIMNEYS[p.s] + Vector2(2, -23)) * Hd.PX
			smoke.modulate.a = 0.9
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for r in world.map.water:
		for i in int(float(r[2]) * float(r[3]) / 5200.0):
			var at := Vector2(rng.randf_range(r[0] + 8, r[0] + r[2] - 8), rng.randf_range(r[1] + 8, r[1] + r[3] - 8))
			var glint := loop(world, "water_sparkle", 4, at, rng.randf_range(2.0, 4.0), 0.6, -5)
			glint.modulate.a = 0.55
