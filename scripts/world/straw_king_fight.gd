extends Contest
## After dark the Straw King climbs from his pole and the hero fights him on the square.
## The villagers step back to its edge. Whoever falls gets up again and has lost nothing.

const GROUND := 330.0  # farther from the square the fight is over
const CLIMBS := 4.5

var king: StrawKing
var _fell := false
var _mine: ProgressBar
var _blue: ProgressBar
var _health := 0
var _mana := 0


func _init() -> void:
	wait = CLIMBS


func _prepare() -> void:
	_health = world.player.hp()
	_mana = world.player.mp()
	world.festival.clear_square(true)
	_shout("The Straw King stirs", 38)
	AudioManager.play_creature("crow", "call", 0.6)
	var statue: Sprite2D = world.festival.statue
	if statue == null:
		return
	var tw := statue.create_tween()
	for i in 14:
		tw.tween_property(statue, "rotation", 0.035 * (1 if i % 2 == 0 else -1) * (0.4 + i / 14.0), 0.12)
	tw.tween_property(statue, "rotation", 0.0, 0.05)


func _count_down() -> void:
	pass


func _go() -> void:
	_health = maxi(_health, world.player.hp())
	var at := Festival.square_of("greenfield") + Vector2(0, 40)
	var statue: Sprite2D = world.festival.statue
	if statue != null:
		statue.texture = load(Festival.ART % "straw_king_pole")  # he has climbed down
	king = StrawKing.new()
	king.world = world
	king.setup("straw_king", int(GameManager.character.get("level", 1)), at, Rect2(at - Vector2(60, 60), Vector2(120, 120)))
	king.killed.connect(func(_e: Enemy) -> void: _won())
	world.entities.add_child(king)
	Fx.strip(world.fx_layer, "straw", at + Vector2(0, -30), 160.0)
	AudioManager.play_sfx(&"slam")
	world.shake(0.5)
	_shout("Fight!", 56)


## The hero's own health stands under his: their panel is put away while it lasts.
func _more(box: VBoxContainer) -> void:
	var line: ColorRect = ColorRect.new()
	line.color = Color(Palette.GOLD, 0.25)
	line.custom_minimum_size.y = 1
	box.add_child(line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	row.add_child(UIBuild.icon("icons/hp", 20))
	_mine = _new_bar(Color("a8322c"))
	_mine.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_mine)
	row.add_child(UIBuild.icon("icons/mp", 20))
	_blue = _new_bar(Color("3f78c4"))
	_blue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_blue)


func _process(_delta: float) -> void:
	_mine.value = float(world.player.hp()) / world.player.max_hp()
	_blue.value = float(world.player.mp()) / maxf(1.0, world.player.max_mp())


func beaten() -> int:
	return 0 if king == null or not is_instance_valid(king) else roundi(100.0 * (1.0 - float(maxi(0, king.hp)) / king.max_hp))


func _play(_delta: float) -> void:
	if _fell or king == null or not is_instance_valid(king) or not king.is_alive():
		return
	if world.player.position.distance_to(Festival.square_of("greenfield")) > GROUND or world.indoors != "":
		world.hud.toast("You left the square. The Straw King climbs back onto his pole.")
		finish(mini(99, beaten()))


func _won() -> void:
	GameManager.character.get_or_add("contests", {}).get_or_add("harvest", {}).beaten = Contests.this_time(world)
	world.hit_stop(0.12)
	world.shake(0.7)
	await get_tree().create_timer(1.8, false).timeout
	if is_inside_tree():
		finish(100)


func takes_fall() -> bool:
	if not is_on():
		return false
	_fell = true
	_get_up()
	return true


func _get_up() -> void:
	_shout("You fell", 48)
	await get_tree().create_timer(1.8, false).timeout
	if not is_inside_tree() or over:
		return
	finish(mini(99, beaten()))


func _standing() -> Array:
	if king == null or not is_instance_valid(king):
		return ["", "The villagers step back...", 1.0]
	return ["%d%%" % maxi(0, 100 - beaten()), "Watch the ground: step out of the red marks" if king.blows.stage > 0 else "Beat him before he beats you", 1.0 - beaten() / 100.0]


func _clear() -> void:
	if world.player.state == Player.State.DEAD:
		world.player.revive()
	world.player.restore_to(maxi(_health, 1), _mana)
	if king != null and is_instance_valid(king) and king.is_alive():
		Fx.strip(world.fx_layer, "straw", king.position + Vector2(0, -30), 160.0)
		king.killed.disconnect(king.killed.get_connections()[0].callable)
		king.fade()
	if world.festival != null:
		world.festival.clear_square(false)
		if world.festival.statue != null:
			world.festival.statue.texture = load(Festival.ART % "straw_king")
			world.festival.statue.create_tween().tween_property(world.festival.statue, "modulate:a", 1.0, 1.2).from(0.0)
