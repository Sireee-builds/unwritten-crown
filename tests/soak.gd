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
		GameManager.character = CharacterFactory.create("Soak", GameData.default_appearance(), cls, ["brave", "determined"])
		CharacterFactory.grant_starting_kit()
		GameManager.character.level = 10  # the advanced skill and specialisations too
		Progression.choose_specialization(Progression.specialization_choices()[0].id)
		EventManager.set_flag(&"prologue_intro_seen")
		await SceneManager.change_scene(SceneManager.WORLD, 0.01)
		var world := get_tree().current_scene
		var p: Player = world.player
		for target in ["green_slime", "wild_boar", "forest_wolf", "goblin_scout", "goblin_warrior", "forest_guardian", "ancient_beast"]:
			var e: Enemy = null
			for x in get_tree().get_nodes_in_group("enemies"):
				if x.id == target and x.is_alive():
					e = x
					break
			p.position = e.position + Vector2(-50, 10)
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
				match f % 50:
					0: p.use_ability(0, dir)
					10: p.use_ability(1, dir)
					20: p.use_ability(2, dir)
					30: p.dodge(-dir)
					40: p.use_ability(3, dir)
					_: p.basic_attack(dir)
				p._set_mp(p.max_mp())
			print("%s vs %s: level %d, exp %d, hp %d/%d" % [cls, target, GameManager.character.level, GameManager.character.exp, p.hp(), p.max_hp()])
	print("SOAK DONE")
	get_tree().quit()
