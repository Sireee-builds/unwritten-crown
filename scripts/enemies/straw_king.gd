class_name StrawKing
extends Foe
## The Straw King of the Harvest Feast (tools/make_straw_king.py). He is as strong as the
## hero who fights him, whatever their level, fights inside the village, and earns nobody
## experience: it is a contest (scripts/world/straw_king_fight.gd).

const BOOK := "res://data/enemies/straw_king.json"
const BLOWS := 46.0  # plain spells of this hero he stands up to
const HARM := 0.11  # what one of his blows takes of the hero's health


func setup(_id: String, lvl: int, at: Vector2, area: Rect2) -> void:
	data = GameData.load_json(BOOK).duplicate()
	id = "straw_king"
	level = lvl
	home = at
	position = at
	zone = area
	blows = Blows.new(self)
	respawns = false


func _measure() -> void:
	defense = float(data.defense)
	var hit := (Equipment.stat("magic_attack") + Equipment.stat("intelligence") * 0.5) * 100.0 / (100.0 + defense * 4.0)
	max_hp = int(maxf(60.0, hit * BLOWS))
	var hero: Player = world.player
	attack = maxf(4.0, hero.max_hp() * HARM * (100.0 + Equipment.stat("defense") * 3.0) / 100.0)


func exp_worth() -> float:
	return 0.0


func _player_safe() -> bool:
	return false


func _sees(_dist: float) -> bool:
	return true


func take_hit(amount: int, crit: bool, from_pos: Vector2, knockback := 0.0, _stun_time := 0.0, opts := {}) -> void:
	super(amount, crit, from_pos, knockback * 0.2, 0.0, opts)
	if hp > 0 and hp <= max_hp / 2 and blows.stage == 0:
		blows.stage = 1
		blows.hurry = 0.85
		cry("call", 0.8)
		world.shake(0.6)
		Fx.strip(world.fx_layer, "straw", global_position + Vector2(0, -30), 150.0)
		world.hud.show_area("The Straw King is angry!", "", "alarm")
