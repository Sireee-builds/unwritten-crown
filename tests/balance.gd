extends Node
## Prints hits-to-kill and hits-survived for each class against each enemy at
## equal level. Run: godot --headless --path . res://tests/balance.tscn
## With -- --kingdom: health, magic and defence of a mage from level 30 to 80 in
## gear of about that level, which tools/kingdom_list.py takes its monsters from.


func _ready() -> void:
	if "--kingdom" in OS.get_cmdline_user_args():
		_kingdom()
		get_tree().quit()
		return
	var table := GameData.enemy_table()
	for cls in ["warrior", "archer", "mage", "assassin", "paladin"]:
		for level in ([1, 5, 10, 15, 20, 25, 30] if cls == "mage" else [1, 5, 10]):
			GameManager.reset_state()
			GameManager.character = CharacterFactory.create("B", GameData.default_appearance(), cls, ["greedy", "charismatic"])
			while int(GameManager.character.level) < level:
				Progression.grant_exp(Progression.exp_to_next(int(GameManager.character.level)))
			var a: Dictionary = GameManager.character.attributes
			var atk: float = a.magic_attack + a.intelligence * 0.5 if cls == "mage" else a.attack + a.strength * 0.5
			var line := "%-8s L%-2d" % [cls, level]
			for id in ["green_slime", "wild_boar", "forest_wolf", "goblin_scout", "goblin_warrior", "forest_guardian", "ancient_beast"]:
				var d := GameData.enemy(id)
				var hp: float = d.hp * (1.0 + table.hp_per_level * (level - 1))
				var defense: float = d.defense + level - 1
				var hit: float = atk * 100.0 / (100.0 + defense * 4.0)
				var bite: float = d.attack * (1.0 + table.attack_per_level * (level - 1))
				var taken: float = bite * 100.0 / (100.0 + a.defense * 0.75 * 4.0)
				line += "   %s kill %2d / survive %2d" % [id.get_slice("_", 1).left(5), ceili(hp / hit), ceili(a.hp / taken)]
			print(line)
	get_tree().quit()


func _kingdom() -> void:
	for level in range(30, 81, 5):
		var sum := [0.0, 0.0, 0.0]
		for path in ["archmage", "necromancer"]:
			GameManager.reset_state()
			InventoryManager.reset()
			GameManager.character = CharacterFactory.create("B", GameData.default_appearance(), "mage", ["agile", "brave"])
			while Progression.level() < level:
				Progression.grant_exp(Progression.exp_to_next(Progression.level()))
			for id: String in GameData.item_ids():
				if GameData.item(id).get("type", "") == "gear":
					InventoryManager.add_item(StringName(id))
			TestHero.take_path(path)
			sum[0] += Equipment.stat("hp") / 2.0
			sum[1] += Equipment.stat("magic_attack") / 2.0
			sum[2] += Equipment.stat("defense") / 2.0
		print("%d: (%d, %d, %d)," % [level, sum[0], sum[1], sum[2]])
