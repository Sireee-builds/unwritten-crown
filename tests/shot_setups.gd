class_name ShotSetups
extends RefCounted
## Scene states for documentation screenshots (tests/screenshot.gd --setup=...).


func creation_appearance(scene: Node) -> void:
	scene._name_edit.text = "Elara"
	scene.appearance = {"presentation": "feminine", "hairstyle": "long", "hair_color": "auburn",
		"skin_tone": "fair", "face": "gentle", "outfit": "traveler"}
	scene._on_name_changed("Elara")


func creation_class(scene: Node) -> void:
	await creation_appearance(scene)
	scene._show_step(1)
	scene._search.text = "ranged"
	scene._on_search_changed("ranged")
	scene._select_class("archer")


func creation_traits(scene: Node) -> void:
	await creation_class(scene)
	scene._show_step(2)
	scene._trait_buttons["agile"].button_pressed = true
	scene._trait_buttons["resourceful"].button_pressed = true
	scene._show_trait("resourceful")


func creation_confirm(scene: Node) -> void:
	await creation_traits(scene)
	scene._show_step(3)


func before_world_new() -> void:
	GameManager.reset_state()
	GameManager.character = CharacterFactory.create("Elara", {"presentation": "feminine", "hairstyle": "long",
		"hair_color": "auburn", "skin_tone": "fair", "face": "gentle", "outfit": "traveler"}, "archer", ["agile", "resourceful"])
	CharacterFactory.grant_starting_kit()


## The opening: the intro narration over the village.
func world_new(_scene: Node) -> void:
	pass


func before_world_village() -> void:
	before_world_new()
	EventManager.set_flag(&"prologue_intro_seen")


## Standing in Ashbrook's square with the elder and the hunter nearby.
func world_village(scene: Node) -> void:
	scene.player.position = Vector2(56.0 * 32, 59.6 * 32)
	scene.camera.reset_smoothing()
	scene.player.rig.face(Vector2.UP)


func before_world_combat() -> void:
	before_world_village()


## Fighting a wolf pack in Wolf Territory with an active quest.
func world_combat(scene: Node) -> void:
	QuestManager.start(&"q002_first_blood")
	QuestManager.record("kill", "green_slime", 3)
	var p: Player = scene.player
	var wolf: Enemy = null
	for e in scene.get_tree().get_nodes_in_group("enemies"):
		if e.id == "forest_wolf" and (wolf == null or e.position.x < wolf.position.x):
			wolf = e
	p.position = wolf.position + Vector2(-120, 6)
	scene.camera.reset_smoothing()
	await scene.get_tree().create_timer(0.9).timeout
	var aim: Vector2 = (wolf.position - p.position).normalized()
	p.basic_attack(aim)
	await scene.get_tree().create_timer(0.25).timeout
	p.use_ability(1, aim)
	await scene.get_tree().create_timer(0.05).timeout


func before_world_melee() -> void:
	before_world_village()
	GameManager.character = CharacterFactory.create("Elara", {"presentation": "feminine", "hairstyle": "long",
		"hair_color": "auburn", "skin_tone": "fair", "face": "gentle", "outfit": "traveler"}, "warrior", ["brave", "determined"])


## A warrior's heavy strike against slimes.
func world_melee(scene: Node) -> void:
	var p: Player = scene.player
	var slime: Enemy = null
	for e in scene.get_tree().get_nodes_in_group("enemies"):
		if e.id == "green_slime":
			slime = e
			break
	p.position = slime.position + Vector2(-26, 4)
	scene.camera.reset_smoothing()
	await scene.get_tree().create_timer(0.3).timeout
	p.use_ability(0, (slime.position - p.position).normalized())
	await scene.get_tree().create_timer(0.07).timeout


func before_world_dialogue() -> void:
	before_world_village()


## The mother offering the first quest.
func world_dialogue(scene: Node) -> void:
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "mother":
			scene.player.position = n.position + Vector2(0, 28)
			scene.camera.reset_smoothing()
			n.interact(scene)


func before_world_character() -> void:
	before_world_village()
	for i in 9:
		Progression.grant_exp(Progression.exp_to_next(int(GameManager.character.level)))


func world_character(scene: Node) -> void:
	scene.hud.toggle_character()


func before_world_skills() -> void:
	before_world_character()


func world_skills(scene: Node) -> void:
	scene.hud.toggle_character(1)


func before_world_map() -> void:
	before_world_village()


func world_map(scene: Node) -> void:
	scene.hud.toggle_map()


func before_world_night() -> void:
	before_world_village()
	TimeManager.minute_of_day = 23 * 60


## Ashbrook at night: lamplight and fireflies.
func world_night(scene: Node) -> void:
	scene.player.position = Vector2(54.0 * 32, 60.5 * 32)
	scene.camera.reset_smoothing()


func creation_paladin(scene: Node) -> void:
	await creation_appearance(scene)
	scene._show_step(1)
	scene._select_class("paladin")


# --- Phase 5 -------------------------------------------------------------------
func _equip_all() -> void:
	for id in ["iron_helm", "iron_mail", "iron_greaves", "hunter_bow", "tusk_charm", "bread", "minor_health_potion", "wolf_pelt", "copper_ore", "goblin_coin", "slime_gel", "guardian_armor", "leather_cap", "mana_potion"]:
		InventoryManager.add_item(StringName(id), 1 if GameData.item(id).type == "gear" else 4)
	GameManager.character.level = 8
	for id in ["iron_helm", "iron_mail", "iron_greaves", "hunter_bow", "tusk_charm"]:
		Equipment.equip(id)
	InventoryManager.add_gold(400)


func _go(scene: Node, at: Vector2) -> void:
	scene.hud.close_dialogue()
	scene.player.position = at
	scene.player.refresh_gear()
	scene.camera.position = at
	scene.camera.reset_smoothing()


func before_world_bag() -> void:
	before_world_village()


func world_bag(scene: Node) -> void:
	_equip_all()
	_go(scene, scene.player.position)
	scene.hud.toggle_bag()


func before_world_forge() -> void:
	before_world_village()


func world_forge(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(2250, 1850))


func before_world_smith() -> void:
	before_world_village()


func world_smith(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(2250, 1850))
	scene.hud.open_shop("smith", "Brannoc")


func before_world_shop() -> void:
	before_world_village()


func world_shop(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(1650, 2290))
	scene.hud.open_shop("shop", "Tansy")


func before_world_southshop() -> void:
	before_world_village()


func world_southshop(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(1680, 2270))


func before_world_camp() -> void:
	before_world_village()


func world_camp(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(135 * 32, 33 * 32))


func before_world_boss() -> void:
	before_world_village()


func world_boss(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(149 * 32, 14.5 * 32))


func before_world_hills() -> void:
	before_world_village()


func world_hills(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(103 * 32, 94 * 32))



func before_world_quests() -> void:
	before_world_village()


func world_quests(scene: Node) -> void:
	_go(scene, scene.player.position)
	QuestManager.start(&"q001_poor_villagers_task")
	QuestManager.start(&"q002_first_blood")
	QuestManager.start(&"q009_ore_for_the_forge")
	scene.hud.toggle_journal()


func before_world_bigmap() -> void:
	before_world_village()


func world_bigmap(scene: Node) -> void:
	_go(scene, scene.player.position)
	QuestManager.start(&"q002_first_blood")
	for i in 4:
		await scene.get_tree().process_frame
	scene.current_area = "Ashbrook"
	scene.hud.toggle_map()


func before_world_boars() -> void:
	before_world_village()


func world_boars(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(2720, 1320))


func before_world_grove() -> void:
	before_world_village()


func world_grove(scene: Node) -> void:
	_equip_all()
	_go(scene, Vector2(3720, 420))


func _indoors(scene: Node, key: String) -> void:
	await scene.enter(key, scene.player.position, false)
	scene.player.position = scene.rooms.room(key).position + Vector2(224, 214)
	scene.player.rig.face(Vector2.DOWN)


func before_world_home() -> void:
	before_world_village()


func world_home(scene: Node) -> void:
	await _indoors(scene, "cottage")


func before_world_shopin() -> void:
	before_world_village()


func world_shopin(scene: Node) -> void:
	await _indoors(scene, "shop")


func before_world_hall() -> void:
	before_world_village()


func world_hall(scene: Node) -> void:
	await _indoors(scene, "hall")


func before_world_smithy() -> void:
	before_world_village()


func world_smithy(scene: Node) -> void:
	await _indoors(scene, "forge")


func before_world_lake() -> void:
	before_world_village()


func world_lake(scene: Node) -> void:
	scene.player.position = Vector2(128.5 * 32, 76.6 * 32)
	scene.camera.reset_smoothing()


func before_world_doorstep() -> void:
	before_world_village()


func world_doorstep(scene: Node) -> void:
	scene.player.position = Vector2(43.1 * 32 + 40, 69.9 * 32 + 26)
	scene.camera.reset_smoothing()


func before_world_square() -> void:
	before_world_village()


func world_square(scene: Node) -> void:
	scene.player.position = Vector2(48.0 * 32, 57.6 * 32)
	scene.camera.reset_smoothing()


func before_world_talk() -> void:
	before_world_village()


func world_talk(scene: Node) -> void:
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "elder":
			scene.player.position = n.position + Vector2(0, 26)
			scene.camera.reset_smoothing()
			n.interact(scene)


func before_world_tracker() -> void:
	before_world_village()


## The quest panel with a finished quest, a half-done one and a long title.
func world_tracker(scene: Node) -> void:
	world_village(scene)
	for id in [&"q001_poor_villagers_task", &"q002_first_blood", &"q008_the_ancient_beast"]:
		QuestManager.start(id)
	QuestManager.record("gather", "wood", 5)
	QuestManager.record("kill", "green_slime", 3)


func before_world_kit() -> void:
	before_world_new()


## The pause menu with its music buttons.
func world_kit(scene: Node) -> void:
	scene.hud.close_dialogue()
	scene.hud.toggle_menu()


func before_world_news() -> void:
	before_world_new()


func world_news(scene: Node) -> void:
	scene.hud.close_dialogue()
	scene.hud._news.clear()
	scene.hud.show_area("Quest complete", "Wolves at the Fence", "quest_done_banner")


func before_world_fallen() -> void:
	before_world_new()


func world_fallen(scene: Node) -> void:
	scene.hud.close_dialogue()
	scene.hud.show_death()


func before_world_level() -> void:
	before_world_new()


func world_level(scene: Node) -> void:
	scene.hud.close_dialogue()
	scene.hud._news.clear()
	scene.hud._on_level_up(5)


func before_world_buy() -> void:
	before_world_shop()


## Buying three potions at once.
func world_buy(scene: Node) -> void:
	world_shop(scene)
	var shop: ShopWindow = scene.hud._shop
	shop._focus_key = "item1"
	shop._pick("minor_health_potion")
	shop.amount = 3
	shop._rebuild()


func settings_controls(scene: Node) -> void:
	scene.find_children("*", "SettingsTabs", true, false)[0].current_tab = 2


func settings_display(scene: Node) -> void:
	scene.find_children("*", "SettingsTabs", true, false)[0].current_tab = 1


func before_world_settings() -> void:
	before_world_kit()


func world_settings(scene: Node) -> void:
	scene.hud.close_dialogue()
	scene.hud.toggle_menu()
	scene.hud._show_settings_page()


func before_world_options() -> void:
	before_world_kit()


func world_options(scene: Node) -> void:
	world_settings(scene)
	scene.find_children("*", "SettingsTabs", true, false)[0].current_tab = 1


func before_world_keys() -> void:
	before_world_kit()


func world_keys(scene: Node) -> void:
	world_settings(scene)
	scene.find_children("*", "SettingsTabs", true, false)[0].current_tab = 2
