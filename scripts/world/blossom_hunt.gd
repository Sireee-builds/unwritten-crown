extends Contest
## Blossoms lie all over Ashbrook. The hero gathers them and brings them to the maypole.

const MANY := 18  # more than it takes
const APART := 130.0
const REACH := 22.0
const POLE := 46.0  # so near the maypole they are handed over

var lying: Array[Sprite2D] = []
var carried := 0
var brought := 0
var _shine := 1.0


func _prepare() -> void:
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	_shine = 62.0 / world.glow_texture().get_width()
	for at in spots(dice):
		var s := Sprite2D.new()
		s.texture = Contests.picture("blossom")
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.scale = Vector2.ONE * 30.0 / s.texture.get_width()
		s.position = at
		s.offset.y = -s.texture.get_height() * 0.42
		var shine := Sprite2D.new()  # so that nobody takes it for one of the flowers of the meadow
		shine.name = "Shine"
		shine.texture = world.glow_texture()
		shine.material = Festival._bright()
		shine.modulate = Color(1.0, 0.45, 0.72, 0.8)
		shine.position.y = -s.texture.get_height() * 0.42
		shine.show_behind_parent = true
		s.add_child(shine)
		world.entities.add_child(s)
		lying.append(s)


## Free ground inside the wall that one can walk to, not too close to each other.
func spots(dice: RandomNumberGenerator) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var middle := Festival.square_of("greenfield")
	var area: Rect2 = world.village.grow(-44.0)
	for tries in 900:
		if out.size() >= MANY:
			break
		var at := area.position + Vector2(dice.randf(), dice.randf()) * area.size
		if at.distance_to(middle) < 110.0 or out.any(func(o: Vector2) -> bool: return o.distance_to(at) < APART):
			continue
		if not [Vector2.ZERO, Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)].all(func(o: Vector2) -> bool: return world.is_walkable(at + o)):
			continue
		var way: Array[Vector2] = world.route(middle + Vector2(0, 40), at)
		if way.is_empty() or way[-1].distance_to(at) > 6.0:
			continue
		out.append(at)
	return out


func _play(delta: float) -> void:
	left -= delta
	var hero: Vector2 = world.player.position
	if world.indoors == "":
		for s: Sprite2D in lying.duplicate():
			if s.position.distance_to(hero) < REACH:
				lying.erase(s)
				carried += 1
				AudioManager.play_sfx(&"gather")
				Fx.text(world.fx_layer, hero + Vector2(0, -46), "Blossom %d" % (brought + carried), Color("ffb7d0"))
				s.queue_free()
		if carried > 0 and hero.distance_to(Festival.square_of("greenfield") + Vector2(0, 16)) < POLE:
			brought += carried
			AudioManager.play_sfx(&"quest_accept")
			Fx.text(world.fx_layer, hero + Vector2(0, -52), "%d at the maypole" % brought, Palette.GOLD, true)
			carried = 0
	if brought >= int(spec.of) or left <= 0.0:
		finish(mini(brought, int(spec.of)))


func _process(_delta: float) -> void:
	for i in lying.size():
		var beat := sin(Time.get_ticks_msec() / 300.0 + i)
		lying[i].offset.y = -lying[i].texture.get_height() * (0.5 + 0.06 * beat)
		var shine: Sprite2D = lying[i].get_node("Shine")
		shine.scale = Vector2.ONE * (_shine / lying[i].scale.x) * (1.0 + 0.18 * beat)


func _standing() -> Array:
	var words := "Gather blossoms and bring them to the maypole"
	if carried > 0:
		words = "You carry %d. %s" % [carried, "Back to the maypole!" if brought + carried >= int(spec.of) or left < 20.0 else "At the maypole: %d" % brought]
	return ["%d / %d    %s" % [brought, int(spec.of), clock(left)], words, left / float(spec.seconds)]


func marks() -> Array:
	var hero: Vector2 = world.player.position
	var near := lying.duplicate()  # only the nearest, or the edge would be full of them
	near.sort_custom(func(a: Sprite2D, b: Sprite2D) -> bool: return a.position.distance_squared_to(hero) < b.position.distance_squared_to(hero))
	var out := near.slice(0, 4).map(func(s: Sprite2D) -> Array: return [s.position, Contests.picture("blossom")])
	if carried > 0:
		out.append([Festival.square_of("greenfield"), Contests.picture("flower_wreath")])
	return out


func _clear() -> void:
	for s in lying:
		s.queue_free()
	lying.clear()


func _exit_tree() -> void:
	super()
	for s in lying:
		if is_instance_valid(s):
			s.queue_free()
