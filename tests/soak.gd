extends Node
## Each class fights live enemies for a while, using every move, to catch
## runtime errors. Run: godot --headless --path . res://tests/soak.tscn
## Add `-- --class=mage` for one class, so the five can run side by side.


func _ready() -> void:
	var stand_in := Node.new()
	get_tree().root.add_child.call_deferred(stand_in)
	await get_tree().process_frame
	get_tree().current_scene = stand_in
	var classes := ["warrior", "archer", "mage", "assassin", "paladin"]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--class="):
			classes = [arg.trim_prefix("--class=")]
	for cls in classes:
		GameManager.reset_state()
		GameManager.character = CharacterFactory.create("Soak", _look(), cls, ["brave", "determined"])
		CharacterFactory.grant_starting_kit()
		while Progression.level() < Progression.MAX_LEVEL:  # everything the tree can teach
			Progression.grant_exp(Progression.exp_to_next(Progression.level()))
		var path := 0
		_learn_all(path)
		EventManager.set_flag(&"prologue_intro_seen")
		await SceneManager.change_scene(SceneManager.WORLD, 0.01)
		var world := get_tree().current_scene
		var used := {}
		var turn := 0
		var tries := 0
		var p: Player = world.player
		for target in ["green_slime", "wild_boar", "forest_wolf", "goblin_scout", "goblin_warrior", "forest_guardian", "goblin_lord", "ancient_beast"]:
			var e: Enemy = null
			for x in get_tree().get_nodes_in_group("enemies"):
				if x.id == target and x.is_alive():
					e = x
					break
			p.position = e.position + Vector2(-50, 10)
			path = 1 - path  # both paths get their turn
			_learn_all(path)
			var known := Progression.known_skills()
			var kills := 0
			for f in 360:
				await get_tree().physics_frame
				if not p.is_alive():
					p.revive()
				var near: Enemy = null
				for x in get_tree().get_nodes_in_group("enemies"):
					if x.is_alive() and x.position.distance_to(p.position) < 260:
						near = x
						break
				var dir := (near.position - p.position).normalized() if near != null else Vector2.RIGHT
				p.use_test_input = true
				p.test_input = dir if near != null and near.position.distance_to(p.position) > 36 else Vector2.ZERO
				if f % 12 == 0:
					Progression.set_slot(0, known[(turn + int(path) * 3) % known.size()])
					p.cooldowns.clear()
					var id: String = p.ability(0).id
					tries += 1
					if p.use_ability(0, dir):
						used[id] = true
						tries = 0
						turn += 1
					elif tries > 9:  # pressed again and again, as a player would, before giving up on it
						tries = 0
						turn += 1
				elif f % 60 > 40 and not used.has(Progression.ultimate().id):
					p.cooldowns.clear()
					if p.use_ability(Player.ULTIMATE, dir):
						used[Progression.ultimate().id] = true
				elif f % 150 == 31:  # a roll takes half a second: leave time for every skill
					p.dodge(-dir)
				else:
					p.basic_attack(dir)
				p._set_mp(p.max_mp())
			print("%s vs %s: level %d, exp %d, hp %d/%d" % [cls, target, GameManager.character.level, GameManager.character.exp, p.hp(), p.max_hp()])
		var unused := Progression.nodes().keys().filter(func(id: String) -> bool: return Progression.node(id).kind in ["skill", "ultimate"] and not used.has(id))
		print("%s used %d skills%s" % [cls, used.size(), "" if unused.is_empty() else ", NOT USED: %s" % [unused]])
	print("SOAK DONE")
	get_tree().quit()


## With --boy, the painted hero.
func _look() -> Dictionary:
	var look := GameData.default_appearance().duplicate()
	if "--boy" in OS.get_cmdline_user_args():
		look.presentation = "masculine"
	return look


func _learn_all(path: int) -> void:
	var ch := GameManager.character
	ch.tree = {}
	ch.erase("specialization")
	ch.erase("loadout")
	Progression.choose_specialization(Progression.specialization_choices()[path].id)
	for n in Progression.nodes().values():
		if n.kind != "stat":
			Progression.learn(n.id)
