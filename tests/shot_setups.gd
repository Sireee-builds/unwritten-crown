class_name ShotSetups
extends RefCounted
## Scene states for documentation screenshots (tests/screenshot.gd --setup=...).


func creation_class(scene: Node) -> void:
	scene._name_edit.text = "Elara"
	scene._on_name_changed("Elara")


func creation_girl(scene: Node) -> void:
	creation_class(scene)
	scene._choose_hero("girl")


## The boy and the girl throwing their ball of light.
func creation_magic(scene: Node) -> void:
	creation_girl(scene)
	scene._figure.set_process(false)
	scene._figure._sprite.frame = 4


func creation_traits(scene: Node) -> void:
	creation_class(scene)
	scene._show_step(1)
	scene._trait_buttons["agile"].button_pressed = true
	scene._trait_buttons["resourceful"].button_pressed = true
	scene._show_trait("resourceful")


func creation_begin(scene: Node) -> void:
	creation_traits(scene)
	scene._show_step(2)


func before_world_new() -> void:
	GameManager.reset_state()
	GameManager.character = CharacterFactory.create("Elara", GameData.hero_look("girl"), "mage", ["agile", "resourceful"])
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


## The same in the kingdom, with the timers of the festivals.
func before_world_k_character() -> void:
	before_world_character()
	_kingdom_story(36, ["k10_the_kings_harvest"], [])
	TimeManager.day = 37


func world_k_character(scene: Node) -> void:
	scene.hud.toggle_character()


func before_world_skills() -> void:
	before_world_character()


func world_skills(scene: Node) -> void:
	for id in ["meteor", "chain_lightning", "attack_1", "attack_1", "attack_1", "attack_2", "haste_1", "speed_1", "health_1", "health_1"]:
		Progression.learn(id)
	scene.hud.toggle_character(1)


func before_world_tree() -> void:
	before_world_village()
	GameManager.character.level = 50


## A finished hero's tree and wardrobe.
func world_tree(scene: Node) -> void:
	_finish_tree()
	scene.hud.toggle_character(1)
	scene.hud._character.tree._press("signature")


func _finish_tree() -> void:
	Progression.choose_specialization("archmage")
	for n in Progression.nodes().values():
		if n.kind != "stat":
			Progression.learn(n.id)
	for step in range(1, 5):
		for line in ["attack", "critical", "haste", "health", "speed"]:
			for i in 3:
				Progression.learn("%s_%d" % [line, step])
	Progression.choose_signature("meteor")


func before_world_looks() -> void:
	before_world_tree()


func world_looks(scene: Node) -> void:
	_finish_tree()
	Looks.wear("archmage")
	scene.player.refresh_gear()
	scene.hud.toggle_character()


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


# --- Phase 5 -------------------------------------------------------------------
func _equip_all() -> void:
	for id in ["leather_cap", "padded_robe", "hide_boots", "copper_primer", "tusk_charm", "beast_eye_ring", "bread", "minor_health_potion", "wolf_pelt", "copper_ore", "goblin_coin", "slime_gel", "windstep_boots", "book_of_embers", "gravediggers_notes", "the_unwritten_crown", "linen_hood", "mana_potion", "arcane_dust", "silver_ore", "elixir_of_power", "scroll_of_return"]:
		InventoryManager.add_item(StringName(id), 1 if GameData.item(id).type == "gear" else 4)
	GameManager.character.level = 8
	for id in ["leather_cap", "padded_robe", "hide_boots", "copper_primer", "tusk_charm", "beast_eye_ring"]:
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
	scene.hud.show_area("Quest complete", "Wolves at the Fence", "done")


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


# --- skills in action ------------------------------------------------------------
func _cast(scene: Node, id: String, path := 0) -> void:
	GameManager.character = CharacterFactory.create("Elara", GameData.hero_look("girl"), "mage", ["agile", "brave"])
	while Progression.level() < 50:
		Progression.grant_exp(Progression.exp_to_next(Progression.level()))
	scene.hud._news.clear()
	Progression.choose_specialization(Progression.specialization_choices()[path].id)
	for n in Progression.nodes().values():
		if n.kind != "stat":
			Progression.learn(n.id)
	var p: Player = scene.player
	p.refresh_gear()
	_go(scene, Vector2(3300, 2150))
	for i in 3:
		scene.spawn_enemy("forest_guardian", 45, p.position + Vector2(70 + i * 22, (i - 1) * 34), Rect2(p.position, Vector2(200, 200)))
	p.use_test_input = true
	p.aim = Vector2.RIGHT
	p._set_mp(p.max_mp())
	if Progression.node(id).kind == "ultimate":
		p.use_ability(Player.ULTIMATE, Vector2.RIGHT)
	else:
		Progression.set_slot(0, id)
		p.use_ability(0, Vector2.RIGHT)


func before_world_beam() -> void:
	before_world_village()


func world_beam(scene: Node) -> void:
	_cast(scene, "arcane_beam")


func before_world_firewall() -> void:
	before_world_village()


func world_firewall(scene: Node) -> void:
	_cast(scene, "wall_of_fire")


func before_world_starfall() -> void:
	before_world_village()


func world_starfall(scene: Node) -> void:
	_cast(scene, "starfall")


func before_world_mira() -> void:
	before_world_village()


## Mira on her way across the village.
func world_mira(scene: Node) -> void:
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "mother":
			_go(scene, n.position + Vector2(90, 20))
			n._head_for([1602, 2246, "right"])


func before_world_mirahome() -> void:
	before_world_village()


## Mira indoors, by the fire.
func world_mirahome(scene: Node) -> void:
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "mother":
			n._goal = ["home"]
			n._go_in()
			scene.enter("cottage", n.door, false)
			scene.player.position += Vector2(-40, -40)


func before_world_chat() -> void:
	before_world_village()


## Mira and Tansy talking outside the shop, with the player listening.
func world_chat(scene: Node) -> void:
	var who := {}
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		who[n.npc_id] = n
	_go(scene, Vector2(1640, 2320))
	who.mother.position = Vector2(1626, 2262)
	who.shopkeeper.position = Vector2(1652, 2262)
	who.mother._goal = [1626, 2262, "right"]
	who.mother._with = who.shopkeeper
	who.shopkeeper._with = who.mother
	who.mother._script = [[who.mother, "Is there flour left, Tansy?", ""], [who.shopkeeper, "One sack. I kept it for you.", ""]]
	who.villager_2.position = Vector2(1560, 2330)
	who.villager_2._path.assign([Vector2(1500, 2390)])


func before_world_buying() -> void:
	before_world_village()


## Bram at Tansy's counter.
func world_buying(scene: Node) -> void:
	var who := {}
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		who[n.npc_id] = n
	who.shopkeeper._goal = ["home"]
	who.shopkeeper._go_in()
	who.shopkeeper.position = who.shopkeeper._path[-1]
	who.shopkeeper._path.clear()
	who.hunter._goal = ["buy", "shop"]
	who.hunter._go_in()
	who.hunter.position = who.hunter._path[-2]
	who.hunter._path = who.hunter._path.slice(-1)
	scene.enter("shop", who.shopkeeper.door, false)
	scene.player.position += Vector2(70, -30)


func before_world_intro4() -> void:
	before_world_new()


## The last page of the opening: how to play.
func world_intro4(scene: Node) -> void:
	for i in 3:
		scene.hud._next_page()


func before_world_offer() -> void:
	before_world_village()


## The mother's quest, on the page with the choices.
func world_offer(scene: Node) -> void:
	world_dialogue(scene)
	while scene.hud._dlg_pages.size() > 0:
		scene.hud._next_page()


func before_world_dusk() -> void:
	before_world_village()
	TimeManager.minute_of_day = 20 * 60 + 10


func world_dusk(scene: Node) -> void:
	world_night(scene)


func before_world_nighthome() -> void:
	before_world_night()


func world_nighthome(_scene: Node) -> void:
	pass


func before_world_nightwild() -> void:
	before_world_night()


## Out among the slimes at night, with only the lantern.
func world_nightwild(scene: Node) -> void:
	_go(scene, Vector2(42.0 * 32, 39.0 * 32))


func before_world_overview() -> void:
	before_world_village()
	TimeManager.minute_of_day = 12 * 60


## All of Ashbrook at once, without the HUD.
func world_overview(scene: Node) -> void:
	scene.hud.visible = false
	scene.player.position = Vector2(1715, 1950)
	scene.camera.zoom = Vector2(0.62, 0.62)
	scene.camera.limit_top = 0
	scene.camera.reset_smoothing()


func before_world_gate() -> void:
	before_world_overview()


## The south gatehouse from outside.
func world_gate(scene: Node) -> void:
	_go(scene, Vector2(1948, 2466))


func before_world_gatenight() -> void:
	before_world_night()


func world_gatenight(scene: Node) -> void:
	_go(scene, Vector2(1598, 1562))


func before_world_westgate() -> void:
	before_world_overview()


func world_westgate(scene: Node) -> void:
	_go(scene, Vector2(1130, 1975))


func before_world_walltop() -> void:
	before_world_overview()


## Behind the south wall, which turns see-through.
func world_walltop(scene: Node) -> void:
	_go(scene, Vector2(1500, 2412))


# --- the teen mage ---------------------------------------------------------------
func _teen() -> void:
	before_world_village()
	GameManager.character = CharacterFactory.create("Rowan", GameData.hero_look("boy"), "mage", ["intelligent", "brave"])
	TimeManager.minute_of_day = 11 * 60


## Two slimes near him, on open grass south of the village.
func _teen_field(scene: Node) -> Array:
	_go(scene, Vector2(1500, 2640))
	scene.hud.visible = false
	scene.player.use_test_input = true
	var near := []
	for e in scene.get_tree().get_nodes_in_group("enemies"):
		if e.id == "green_slime" and near.size() < 3:
			near.append(e)
			e.max_hp = 400
			e.hp = 400
			e.home = Vector2(1610, 2640) + Vector2(near.size() * 18 - 36, near.size() * 26 - 52)
			e.zone = Rect2(e.home - Vector2(20, 20), Vector2(40, 40))
			e.position = e.home
			e.data = e.data.duplicate()
			e.data.detect = 1.0
			e.data.speed = 1.0
			e.data.chase_speed = 0.5
			e.data.attack_range = 1.0
		elif e.position.distance_to(Vector2(1500, 2640)) < 420.0:
			e.position += Vector2(0, 5000)
	return near


func before_world_teenfilm() -> void:
	_teen()


## Everything the teen mage can do, for a film (--write-movie).
func world_teenfilm(scene: Node) -> void:
	_teen_field(scene)
	var p: Player = scene.player
	var tree := scene.get_tree()
	scene.camera.zoom *= 1.35
	var wait := func(s: float) -> Signal: return tree.create_timer(s).timeout
	print("FILM ", Engine.get_process_frames())
	await wait.call(0.8)
	for go: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT, Vector2(1, 1), Vector2(-1, -1)]:
		p.test_input = go.normalized()
		await wait.call(0.75)
	p.test_input = Vector2.ZERO
	await wait.call(0.4)
	for go: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT]:
		p.cooldowns.clear()
		p.dodge(go)
		await wait.call(0.7)
	print("SPELLS ", Engine.get_process_frames())
	p.position = Vector2(1500, 2640)
	p.aim = Vector2.RIGHT
	for i in 3:
		p.cooldowns.clear()
		p.basic_attack(Vector2.RIGHT)
		await wait.call(0.95)
	GameManager.character.mp = p.max_mp()
	p.use_ability(0, Vector2.RIGHT)
	await wait.call(1.5)
	p.use_ability(1, Vector2.RIGHT)
	await wait.call(1.6)
	p.use_ability(2, Vector2.DOWN)
	await wait.call(1.2)
	p._invuln = 0.0
	p.take_damage(8.0, p.position + Vector2(20, 0))
	await wait.call(1.2)
	p.test_input = Vector2.DOWN
	await wait.call(0.5)
	p.test_input = Vector2.ZERO
	await wait.call(1.8)
	p.aim = Vector2.DOWN
	SkillMoves.use(p, "blink")
	await wait.call(1.0)
	p.aim = Vector2.UP
	SkillMoves.use(p, "blink")
	await wait.call(1.0)
	print("END ", Engine.get_process_frames())


func before_world_teenbar() -> void:
	_teen()
	GameManager.character.level = 5


func world_teenbar(scene: Node) -> void:
	_go(scene, Vector2(1700, 1900))


## The tax collectors in the square.
func before_world_tax() -> void:
	_teen()


func world_tax(scene: Node) -> void:
	_go(scene, Vector2(1740, 1900))
	_line_up(scene)
	for s in scene.collectors.men:
		s.face(Vector2(-1, 0.6))


func _line_up(scene: Node) -> void:
	var c: TaxParty = scene.collectors
	c.arrive()
	c.settled = true
	c.step = TaxParty.Step.COLLECTING
	c._wait = 99.0
	c.set_physics_process(false)
	c.men[0].position = Vector2(1850, 1860)
	c.men[1].position = Vector2(1800, 1885)
	c.men[2].position = Vector2(1895, 1885)


func before_world_taxask() -> void:
	_teen()
	InventoryManager.gold = 60


func world_taxask(scene: Node) -> void:
	world_tax(scene)
	scene.hud.open_tax("Tax Collector", TaxParty.due(), func(_paid: bool) -> void: pass)
	scene.hud._next_page()


func before_world_taxfight() -> void:
	_teen()


func world_taxfight(scene: Node) -> void:
	world_tax(scene)
	scene.collectors.answer(false)


## The goblins' camp with their lord.
func before_world_lord() -> void:
	_teen()


func world_lord(scene: Node) -> void:
	_go(scene, Vector2(5990, 1330))
	scene.player.set_process(false)


func before_world_wild() -> void:
	_teen()


func world_wild(scene: Node) -> void:
	_go(scene, Vector2(1500, 1240))


func before_world_newfilm() -> void:
	_teen()
	InventoryManager.gold = 60


## The monsters' movements, then the tax collectors: for a film.
func world_newfilm(scene: Node) -> void:
	var tree := scene.get_tree()
	var p: Player = scene.player
	var wait := func(s: float) -> Signal: return tree.create_timer(s).timeout
	scene.hud.visible = false
	TaxParty.enabled = false
	GateAttack.enabled = false
	Autosave.enabled = false
	for e in tree.get_nodes_in_group("enemies"):
		e.position += Vector2(0, 6000)
		e.home = e.position
	_go(scene, Vector2(1500, 2640))
	scene.camera.zoom *= 1.2
	p._invuln = 9999.0
	print("FILM ", Engine.get_process_frames())
	for id in ["green_slime", "wild_boar", "forest_wolf", "goblin_scout", "goblin_warrior", "forest_guardian", "goblin_lord"]:
		p.position = Vector2(1500, 2640)
		var at := Vector2(1610, 2640)
		var e: Enemy = scene.spawn_enemy(id, 1, at, Rect2(at - Vector2(10, 10), Vector2(20, 20)))
		e.respawns = false
		await wait.call(3.4 if id != "goblin_lord" else 5.0)
		e.take_hit(99999, false, p.position)
		await wait.call(1.5)
	print("SOLDIERS ", Engine.get_process_frames())
	_go(scene, Vector2(1600, 1690))
	var c: TaxParty = scene.collectors
	c.arrive()
	c.settled = true
	c._path.assign(scene.route(Vector2(1600, 1640), TaxParty.HALL))
	for i in 3:
		c.men[i].position = Vector2(1600, 1560 - i * 38)
	c._trail.assign([Vector2(1600, 1400), Vector2(1600, 1560)])
	p.position = Vector2(1540, 1700)
	for i in 70:
		await wait.call(0.1)
		scene.camera.position = c.men[0].position
		p.position = c.men[0].position + Vector2(-90, 50)
	c.answer(false)
	await wait.call(4.5)
	for s in c.men.duplicate():
		if is_instance_valid(s):
			s.take_hit(99999, false, p.position)
			await wait.call(0.5)
	await wait.call(1.5)
	print("END ", Engine.get_process_frames())


## The way into the goblins' stockade.
func before_world_campgate() -> void:
	_teen()


func world_campgate(scene: Node) -> void:
	_go(scene, Vector2(189, 56.6) * 32.0)
	scene.player.set_process(false)


## Inside the goblin camp, among the huts.
func before_world_campfires() -> void:
	_teen()


func world_campfires(scene: Node) -> void:
	_go(scene, Vector2(186, 44.6) * 32.0)
	scene.player.set_process(false)


## The camp gate after dark.
func before_world_campnight() -> void:
	_teen()
	TimeManager.minute_of_day = 22 * 60

func world_campnight(scene: Node) -> void:
	_go(scene, Vector2(189, 54.6) * 32.0)
	scene.player.set_process(false)


## Hale mill and its sunflowers.
func before_world_mill() -> void:
	_teen()


func world_mill(scene: Node) -> void:
	_go(scene, Vector2(87, 121) * 32.0)
	scene.player.set_process(false)


## The standing stones.
func before_world_stones() -> void:
	_teen()


func world_stones(scene: Node) -> void:
	_go(scene, Vector2(190, 83.6) * 32.0)
	scene.player.set_process(false)


## The fallen watch.
func before_world_watch() -> void:
	_teen()


func world_watch(scene: Node) -> void:
	_go(scene, Vector2(198.4, 112.6) * 32.0)
	scene.player.set_process(false)


## The hollow of the great mushrooms.
func before_world_hollow() -> void:
	_teen()


func world_hollow(scene: Node) -> void:
	_go(scene, Vector2(150.6, 121.6) * 32.0)
	scene.player.set_process(false)


## The old graveyard.
func before_world_graves() -> void:
	_teen()


func world_graves(scene: Node) -> void:
	_go(scene, Vector2(51, 121.6) * 32.0)
	scene.player.set_process(false)


## The fishers' hut on the Wend.
func before_world_fishers() -> void:
	_teen()


func world_fishers(scene: Node) -> void:
	_go(scene, Vector2(29, 122.6) * 32.0)
	scene.player.set_process(false)


## The autumn wood.
func before_world_autumn() -> void:
	_teen()


func world_autumn(scene: Node) -> void:
	_go(scene, Vector2(185.6, 14) * 32.0)
	scene.player.set_process(false)


## The goblins' outpost.
func before_world_outpost() -> void:
	_teen()


func world_outpost(scene: Node) -> void:
	_go(scene, Vector2(136, 31.6) * 32.0)
	scene.player.set_process(false)


## The Ancient Beast in its den.
func before_world_bear() -> void:
	_teen()


func world_bear(scene: Node) -> void:
	_go(scene, Vector2(150.6, 14.6) * 32.0)
	scene.player.set_process(false)


## The pause menu.
func before_world_pause() -> void:
	_teen()


func world_pause(scene: Node) -> void:
	scene.hud.close_dialogue()
	scene.hud.toggle_menu()


## Both heroes in both of their clothes, walking and casting.
func before_world_clothes() -> void:
	_teen()


func world_clothes(scene: Node) -> void:
	_go(scene, Vector2(1820, 1960))
	scene.player.visible = false
	scene.hud.visible = false
	var n := 0
	for art in ["village_boy", "village_girl", "teen_boy", "teen_girl"]:
		for col in 6:
			var rig := CharacterRig.new()
			rig.position = scene.player.position + Vector2(-240 + col * 90, -130 + n * 92)
			scene.player.get_parent().add_child(rig)
			rig.paint_hero("res://assets/hero/" + art, "magic", "")
			rig.face([Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.RIGHT, Vector2.UP][col])
			if col >= 3:
				rig.skill(["ice_shard", "firebolt", "mana_shield"][col - 3])
		n += 1
	await scene.get_tree().create_timer(0.42).timeout
	scene.get_tree().paused = true


## The Character screen of a level 5 girl.
func before_world_closet() -> void:
	_teen()
	GameManager.character.appearance = GameData.hero_look("girl")
	GameManager.character.level = 5


func world_closet(scene: Node) -> void:
	world_character(scene)


## A new girl's first bag: bare hands and nothing worn.
func before_world_firstbag() -> void:
	_teen()
	GameManager.character.appearance = GameData.hero_look("girl")


func world_firstbag(scene: Node) -> void:
	scene.hud.toggle_bag()


## The girl reaching level 5: the blue robe.
func before_world_level5() -> void:
	before_world_firstbag()


func world_level5(scene: Node) -> void:
	_go(scene, Vector2(1820, 2010))
	GameManager.character.level = 5
	scene.hud._on_level_up(5)


## The gates in the evening, from outside and from inside.
func before_world_shutgate() -> void:
	_teen()
	TimeManager.from_dict({"day": 2, "minute": 18 * 60 + 40})


func world_shutgate(scene: Node) -> void:
	_go(scene, Vector2(1950, 2456))


func before_world_shutwest() -> void:
	before_world_shutgate()


func world_shutwest(scene: Node) -> void:
	_go(scene, Vector2(1060, 1975))


func before_world_shuteast() -> void:
	before_world_shutgate()


func world_shuteast(scene: Node) -> void:
	_go(scene, Vector2(2300, 1900))


func before_world_openwest() -> void:
	_teen()


func world_openwest(scene: Node) -> void:
	_go(scene, Vector2(1070, 1975))


func before_world_openeast() -> void:
	_teen()


func world_openeast(scene: Node) -> void:
	_go(scene, Vector2(2300, 1870))


func before_world_knock() -> void:
	before_world_shutgate()


func world_knock(scene: Node) -> void:
	_go(scene, Vector2(1950, 2448))
	scene.gates.knock()


## Both heroes in both clothes: the walk towards us, then casting on the move.
func before_world_stride() -> void:
	_teen()


func world_stride(scene: Node) -> void:
	_go(scene, Vector2(1820, 1960))
	scene.player.visible = false
	scene.hud.visible = false
	var n := 0
	for art in ["village_boy", "village_girl", "teen_boy", "teen_girl"]:
		for col in 8:
			var rig := CharacterRig.new()
			rig.position = scene.player.position + Vector2(-270 + col * 76, -120 + n * 80)
			scene.player.get_parent().add_child(rig)
			rig.paint_hero("res://assets/hero/" + art, "magic", "")
			rig.moving = true
			rig.set_process(false)
			rig.face(Vector2.DOWN if col < 4 else [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN][col - 4])
			if col >= 4:
				rig.attack(0.8)
				rig._swing = 0.1 if n % 2 == 1 else 0.42
			rig._frame = 8 + (col * 2) % 8
			rig._apply()
		n += 1


## The hero far enough into the story for the quests that come later.
func _story(level: int, active: Array, minute := 11 * 60) -> void:
	_teen()
	GameManager.character.level = level
	TimeManager.from_dict({"day": 9, "minute": minute})
	for id: String in GameData.quests():
		if not id in active and id < "q030" and QuestManager.level_of(id) <= level:
			QuestManager._states[StringName(id)] = QuestManager.State.COMPLETED
	for id: String in active:
		QuestManager.start(StringName(id))


func before_world_upcoming() -> void:
	_story(12, ["q018_teeth_in_the_dark"])


func world_upcoming(scene: Node) -> void:
	scene.hud.toggle_journal()
	scene.hud._journal.tab = 1
	scene.hud._journal._rebuild()


func before_world_soon() -> void:
	_story(12, ["q018_teeth_in_the_dark"])


func world_soon(scene: Node) -> void:
	scene.hud.toggle_journal()
	scene.hud._journal.tab = 1
	scene.hud._journal.selected = &"k06_the_unwritten_name"
	scene.hud._journal._rebuild()


func before_world_direwolves() -> void:
	_story(12, ["q018_teeth_in_the_dark"])


func world_direwolves(scene: Node) -> void:
	_go(scene, Vector2(2860, 420))


func before_world_moonpetals() -> void:
	_story(5, ["n02_moonpetals"], 21 * 60)


func world_moonpetals(scene: Node) -> void:
	_go(scene, Vector2(1480, 1200))


func before_world_goalmap() -> void:
	_story(17, ["q023_the_fallen_watch", "q020_the_ploughbreaker"])


func world_goalmap(scene: Node) -> void:
	scene.hud.toggle_map()


func before_world_logbook() -> void:
	_story(17, ["q023_the_fallen_watch"])


func world_logbook(scene: Node) -> void:
	_go(scene, Vector2(6410, 3530))
	scene.hud.open_find(QuestManager.definition(&"q023_the_fallen_watch").objectives[1])


func before_world_palebeast() -> void:
	_story(26, ["q028_the_pale_beast"])
	EventManager.set_flag(&"boss_beast_defeated")


func world_palebeast(scene: Node) -> void:
	_go(scene, Vector2(4830, 520))


func before_world_qoffer() -> void:
	_story(5, [])
	QuestManager._states[&"n02_moonpetals"] = QuestManager.State.INACTIVE


func world_qoffer(scene: Node) -> void:
	_talk_to(scene, "villager_1", 2)


func before_world_qcard() -> void:
	before_world_qoffer()


func world_qcard(scene: Node) -> void:
	_talk_to(scene, "villager_1", 4)


func before_world_handin() -> void:
	_story(12, ["q019_questions_at_the_door"])
	for who in ["shopkeeper", "farmer", "mother"]:
		QuestManager.record("talk", who)


func world_handin(scene: Node) -> void:
	_talk_to(scene, "villager_2", 0)
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "villager_2":
			scene.hud._turn_in(&"q019_questions_at_the_door", n)


func _talk_to(scene: Node, who: String, page: int) -> void:
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == who:
			scene.hud.open_npc(n)
	for i in page:
		scene.hud._next_page()
	scene.hud._dialogue.finish_words()


func before_world_activelog() -> void:
	_story(17, ["q023_the_fallen_watch"])


func world_activelog(scene: Node) -> void:
	scene.hud.toggle_journal()


func world_longtext(scene: Node) -> void:
	scene.hud.open_find({"title": "The Captain's Log", "text": GameData.quests()["q023_the_fallen_watch"].objectives[1].text})
	scene.hud._dialogue.finish_words()


func world_longtalk(scene: Node) -> void:
	for n in scene.get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == "elder":
			scene.hud._show_dialogue("Osric", "Village elder", [GameData.quests()["q028_the_pale_beast"].complete[1]], [["Hand in quest", scene.hud.close_dialogue], ["Farewell", scene.hud.close_dialogue]], {"id": "elder", "appearance": n.rig_appearance(), "class": ""})
	scene.hud._dialogue.finish_words()


func world_taxone(scene: Node) -> void:
	scene.hud.open_tax("The Tax Collector", 15, func(_paid: bool) -> void: pass)
	scene.hud._dialogue.finish_words()


func world_taxtwo(scene: Node) -> void:
	world_taxone(scene)
	for i in 2:
		scene.hud._next_page()
	scene.hud._dialogue.finish_words()


func before_world_lordspeaks() -> void:
	before_world_lord()


func world_lordspeaks(scene: Node) -> void:
	world_lord(scene)
	for b in scene.get_tree().get_nodes_in_group("boss"):
		if b.id == "goblin_lord":
			b._physics_process(0.01)
			b.speak("sight", true)


func before_world_leave() -> void:
	before_world_pause()


func world_leave(scene: Node) -> void:
	scene.hud.close_dialogue()
	scene.hud.toggle_menu()
	scene.hud._show_leave_page(func() -> void: pass)


func before_world_manyquests() -> void:
	before_world_pause()


func world_manyquests(scene: Node) -> void:
	scene.hud.close_dialogue()
	GameManager.character.level = 9
	for q in ["q001_poor_villagers_task", "q002_first_blood", "q003_tusks_in_the_turnips", "q005_trouble_in_the_east", "q009_ore_for_the_forge", "q010_slime_for_the_quench", "q011_wool_and_wolves", "q012_bitter_medicine", "q013_the_missing_cart"]:
		QuestManager.start(StringName(q))


# --- items and gear in five tiers --------------------------------------------------
func _kitted(level: int, path: String) -> void:
	_equip_all()
	GameManager.character.level = level
	GameManager.character.specialization = path
	Looks.wear(path)
	for id in ["moonstone", "soul_ember", "guardian_fragment", "star_shard"]:
		InventoryManager.add_item(StringName(id), 3)
	InventoryManager.add_gold(3000)


func before_world_gearbag() -> void:
	_teen()


func world_gearbag(scene: Node) -> void:
	_kitted(24, "archmage")
	for id in ["codex_of_storms", "starwoven_robe", "moonstone_ring", "seers_hood", "astral_codex", "oathkeeper", "pale_hide_mantle"]:
		InventoryManager.add_item(StringName(id))
	for id in ["codex_of_storms", "seers_hood"]:
		Equipment.equip(id)
	_go(scene, scene.player.position)
	scene.hud.toggle_bag()
	scene.hud._bag._pick("starwoven_robe", "")


func before_world_gearlock() -> void:
	_teen()


func world_gearlock(scene: Node) -> void:
	world_gearbag(scene)
	scene.hud._bag._pick("astral_codex", "")


func before_world_gearbuy() -> void:
	_teen()


func world_gearbuy(scene: Node) -> void:
	_kitted(15, "archmage")
	_go(scene, Vector2(2250, 1850))
	scene.hud.open_shop("smith", "Brannoc")
	scene.hud._shop._pick("steel_book")


func before_world_gearmake() -> void:
	_teen()


func world_gearmake(scene: Node) -> void:
	_kitted(24, "necromancer")
	_go(scene, Vector2(2250, 1850))
	scene.hud.open_shop("smith", "Brannoc")
	scene.hud._shop._show_tab(1)
	scene.hud._shop._pick("moonstone_ring")


func before_world_gearsell() -> void:
	_teen()


func world_gearsell(scene: Node) -> void:
	_kitted(24, "necromancer")
	_go(scene, Vector2(2250, 1850))
	scene.hud.open_shop("smith", "Brannoc")
	scene.hud._shop._show_tab(3)
	scene.hud._shop._pick("windstep_boots")


func before_world_gearshop() -> void:
	_teen()


func world_gearshop(scene: Node) -> void:
	_kitted(24, "archmage")
	_go(scene, Vector2(1650, 2290))
	scene.hud.open_shop("shop", "Tansy")
	scene.hud._shop._pick("elixir_of_power")


func before_world_paths() -> void:
	_teen()


## The four level 10 outfits: standing and casting, seen from the front, the side and behind.
func world_paths(scene: Node) -> void:
	_go(scene, Vector2(1820, 1960))
	scene.player.visible = false
	scene.hud.visible = false
	var n := 0
	for art in ["archmage_boy", "archmage_girl", "necromancer_boy", "necromancer_girl"]:
		for col in 6:
			var rig := CharacterRig.new()
			rig.position = scene.player.position + Vector2(-240 + col * 90, -130 + n * 92)
			scene.player.get_parent().add_child(rig)
			rig.paint_hero("res://assets/hero/" + art, "magic", "")
			rig.face([Vector2.DOWN, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2.RIGHT, Vector2.UP][col])
			if col >= 3:
				rig.skill(["ice_shard", "firebolt", "mana_shield"][col - 3])
		n += 1
	await scene.get_tree().create_timer(0.42).timeout
	scene.get_tree().paused = true


func before_world_lordrush() -> void:
	_teen()


## The Goblin Lord's charge from start to end, for a film (--write-movie).
func world_lordrush(scene: Node) -> void:
	GameManager.character.level = 9
	var lord: Boss
	for e in scene.get_tree().get_nodes_in_group("enemies"):
		if e.id == "goblin_lord":
			lord = e
		else:
			e.position += Vector2(0, 6000)
	_go(scene, lord.position + Vector2(190, 6))
	scene.hud.visible = false
	scene.player.use_test_input = true
	scene.player._set_hp(scene.player.max_hp())
	lord.engaged = true
	lord.start_move("charge", Vector2.RIGHT)


func before_world_gearup() -> void:
	_teen()


func world_gearup(scene: Node) -> void:
	_kitted(24, "archmage")
	_go(scene, Vector2(2250, 1850))
	scene.hud.open_shop("smith", "Brannoc")
	scene.hud._shop._show_tab(2)


func before_world_pathlook() -> void:
	_teen()
	GameManager.character.appearance = GameData.hero_look("girl")


func world_pathlook(scene: Node) -> void:
	_kitted(12, "necromancer")
	_go(scene, scene.player.position)
	scene.hud.toggle_character()


func before_world_pathtreeb() -> void:
	_teen()


func world_pathtreeb(scene: Node) -> void:
	world_pathtree(scene)
	GameManager.character.level = 12
	Progression.choose_specialization("necromancer")
	Progression.learn("blink")
	scene.hud._character.tree._press("raise_skeleton")


func before_world_pathtree() -> void:
	_teen()


func world_pathtree(scene: Node) -> void:
	GameManager.character.level = 12
	scene.hud.toggle_character(1)
	scene.hud._character.tree._press("path:necromancer")


func before_world_firstwalk() -> void:
	before_world_village()
	GameManager.character = CharacterFactory.create("Rowan", GameData.hero_look("boy"), "mage", ["intelligent", "brave"])
	TimeManager.minute_of_day = 11 * 60


## The level 1 hero walks towards us, for a film (--write-movie).
func world_firstwalk(scene: Node) -> void:
	_go(scene, Vector2(1500, 2600))
	scene.hud.visible = false
	scene.player.use_test_input = true
	scene.player.test_input = Vector2.DOWN


func before_world_wolfaround() -> void:
	before_world_firstwalk()


## A wolf on the far side of a rock comes for the hero, for a film.
func world_wolfaround(scene: Node) -> void:
	for e in scene.get_tree().get_nodes_in_group("enemies"):
		e.position += Vector2(0, 9000)
	var at := Vector2.ZERO
	for prop in scene.map.props:
		if prop.s in ["boulders", "giant_log", "fallen_log", "ruin_wall"] and prop.has("c") and scene.is_walkable(Vector2(prop.x, prop.y + 60)) and scene.is_walkable(Vector2(prop.x, prop.y - 100)):
			at = Vector2(prop.x, prop.y)
			break
	_go(scene, at + Vector2(0, 62))
	scene.hud.visible = false
	scene.player.use_test_input = true
	var wolf: Enemy = scene.spawn_enemy("forest_wolf", 3, at + Vector2(0, -110), Rect2(at - Vector2(400, 400), Vector2(800, 800)))
	wolf._set_state(Enemy.State.CHASE)


func before_world_thumbs() -> void:
	before_world_teenbar()


## Two thumbs at work: walking, a skill pulled to aim it, and a villager close by.
func world_thumbs(scene: Node) -> void:
	world_teenbar(scene)
	await scene.get_tree().create_timer(0.8).timeout
	var pad: TouchControls = scene.hud._touch
	pad._down(0, Vector2(210, pad.size.y - 170))
	pad._move(0, Vector2(246, pad.size.y - 196))
	pad._down(1, pad.middle("skill_1"))
	pad._move(1, pad.middle("skill_1") + Vector2(-60, -34))


# --- the skills of level 10 --------------------------------------------------------
func _level_ten(scene: Node, path: String, look: String) -> void:
	GameManager.character = CharacterFactory.create("Rowan", GameData.hero_look(look), "mage", ["agile", "brave"])
	while Progression.level() < 12:
		Progression.grant_exp(Progression.exp_to_next(Progression.level()))
	scene.hud._news.clear()
	Progression.choose_specialization(path)
	Looks.wear(path)
	for id in ["blink", "meteor", "raise_skeleton"]:
		Progression.learn(id)
	TimeManager.minute_of_day = 13 * 60
	var p: Player = scene.player
	for e in scene.get_tree().get_nodes_in_group("enemies"):
		e.position += Vector2(0, 9000)
	_go(scene, Vector2(3190, 2150))
	scene.hud.visible = false
	p.use_test_input = true
	p.aim = Vector2.RIGHT
	p._set_mp(p.max_mp())
	p.set_meta("foes", [])
	for i in 3:
		var at := p.position + Vector2(100 + (i % 2) * 24, (i - 1) * 34)
		var e: Enemy = scene.spawn_enemy("goblin_warrior", 10, at, Rect2(at, Vector2(20, 20)))
		p.get_meta("foes").append(e)


func _first(scene: Node, id: String) -> void:
	Progression.set_slot(0, id)
	await scene.get_tree().create_timer(0.4).timeout
	scene.player.use_ability(0, Vector2.RIGHT)


func before_world_newmeteor() -> void:
	before_world_firstwalk()


func world_newmeteor(scene: Node) -> void:
	_level_ten(scene, "archmage", "girl")
	await _first(scene, "meteor")


func before_world_newraise() -> void:
	before_world_firstwalk()


func world_newraise(scene: Node) -> void:
	_level_ten(scene, "necromancer", "boy")
	await _first(scene, "raise_skeleton")


func before_world_newskill() -> void:
	before_world_firstwalk()


func before_world_wardrobe() -> void:
	before_world_firstwalk()


## The Character screen of a grown hero: what is open, and what is still ahead.
func world_wardrobe(scene: Node) -> void:
	_level_ten(scene, "necromancer", "girl")
	GameManager.character.level = 32
	Looks.wear("necromancer20")
	scene.player.refresh_gear()
	scene.hud.visible = true
	scene.hud.toggle_character()


func before_world_grownbag() -> void:
	before_world_firstwalk()


func world_grownbag(scene: Node) -> void:
	_level_ten(scene, "archmage", "boy")
	GameManager.character.level = 25
	Looks.wear("archmage20")
	scene.player.refresh_gear()
	scene.hud.visible = true
	scene.hud.toggle_bag()


func before_world_parade() -> void:
	before_world_firstwalk()


## One look shown off: it walks, attacks, casts two real spells and rolls.
##   LOOK=sage WHO=girl MOVES=chain_lightning,meteor
func world_parade(scene: Node) -> void:
	var look := OS.get_environment("LOOK")
	_level_ten(scene, "necromancer" if look[0] == "n" or "sov" in look else "archmage", OS.get_environment("WHO"))
	while Progression.level() < 50:
		Progression.grant_exp(Progression.exp_to_next(Progression.level()))
	for a: Dictionary in Progression.skills().skills.mage:
		Progression.learn(a.id)
	Looks.wear(look)
	var p: Player = scene.player
	for e in p.get_meta("foes"):
		e.queue_free()
	p.refresh_gear()
	scene.hud._news.clear()
	scene.camera.zoom = Vector2(3.2, 3.2)
	for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
		p.test_input = way
		await scene.get_tree().create_timer(0.75).timeout
	p.test_input = Vector2.ZERO
	for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT]:
		p.cooldowns.clear()
		p.basic_attack(way)
		await scene.get_tree().create_timer(0.8).timeout
	var foes := []
	for at: Vector2 in [Vector2(72, -16), Vector2(84, 18)]:
		var e: Enemy = scene.spawn_enemy("goblin_warrior", 10, p.position + at, Rect2(p.position + at, Vector2(8, 8)))
		e.max_hp = 9000
		e.hp = 9000
		e.attack = 0.0
		e.set_physics_process(false)
		foes.append(e)
	for id in OS.get_environment("MOVES").split(","):
		p.cooldowns.clear()
		p._set_mp(p.max_mp())
		if id in ["starfall", "army_of_the_dead"]:
			p.use_ability(Player.ULTIMATE, Vector2.RIGHT)
			await scene.get_tree().create_timer(4.2).timeout
		else:
			Progression.set_slot(0, id)
			p.use_ability(0, Vector2.RIGHT)
			await scene.get_tree().create_timer(3.7 if id in ["life_drain", "arcane_beam"] else 2.3).timeout
	p.roll(Vector2.LEFT)
	await scene.get_tree().create_timer(0.7).timeout


func before_world_palms() -> void:
	before_world_firstwalk()


## A look casting its basic attack and three skills to every side, from close up:
##   LOOK=sage WHO=girl MOVES=basic,firebolt,meteor
func world_palms(scene: Node) -> void:
	_level_ten(scene, "necromancer" if OS.get_environment("LOOK")[0] == "n" or "sov" in OS.get_environment("LOOK") else "archmage", OS.get_environment("WHO"))
	GameManager.character.level = 50
	Looks.wear(OS.get_environment("LOOK"))
	var p: Player = scene.player
	for e in p.get_meta("foes"):
		e.queue_free()
	p.refresh_gear()
	scene.camera.zoom = Vector2(4, 4)
	for id in OS.get_environment("MOVES").split(","):
		for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
			p.cooldowns.clear()
			p._set_mp(p.max_mp())
			p.aim = way
			p.rig.face(way)
			await scene.get_tree().create_timer(0.1).timeout
			if id == "walk":
				p.test_input = way
				await scene.get_tree().create_timer(0.8).timeout
				p.test_input = Vector2.ZERO
			elif id == "stride":  # attacks on the move
				p.test_input = way
				await scene.get_tree().create_timer(0.15).timeout
				p.basic_attack(way)
				await scene.get_tree().create_timer(0.55).timeout
				p.test_input = Vector2.ZERO
			elif id == "roll":
				p.roll(way)
			elif id == "basic":
				p.basic_attack(way)
			else:
				p.rig.skill(id)
				SkillFx.casting(p, p.rig, Color(0.6, 0.8, 1.0))
			await scene.get_tree().create_timer(0.8).timeout


## Any skill of the two paths, from the variables SKILL and WHO:
##   SKILL=starfall WHO=girl
func world_newskill(scene: Node) -> void:
	var id := OS.get_environment("SKILL")
	var n: Dictionary = {}
	for a: Dictionary in Progression.skills().skills.mage:
		if a.id == id:
			n = a
	var who := OS.get_environment("WHO")
	_level_ten(scene, n.path, who if who != "" else "girl")
	while Progression.level() < (int(OS.get_environment("LV")) if OS.get_environment("LV") != "" else 50):
		Progression.grant_exp(Progression.exp_to_next(Progression.level()))
	for a: Dictionary in Progression.skills().skills.mage:
		Progression.learn(a.id)
	if OS.get_environment("LOOK") != "":
		Looks.wear(OS.get_environment("LOOK"))
	var p: Player = scene.player
	p.refresh_gear()
	p._set_mp(p.max_mp())
	p._set_hp(int(p.max_hp() * 0.6))
	scene.hud._news.clear()
	var foes: Array = p.get_meta("foes")
	for at: Vector2 in [Vector2(150, -58), Vector2(165, 52), Vector2(-120, 30), Vector2(60, 78)]:
		foes.append(scene.spawn_enemy("goblin_warrior", 40, p.position + at, Rect2(p.position + at, Vector2(20, 20))))
	for i in foes.size():
		var e: Enemy = foes[i]
		e.max_hp = 2600 if n.level < 50 else 5200
		e.hp = e.max_hp
		e.attack = 20.0
	await scene.get_tree().create_timer(0.4).timeout
	if id == "corpse_explosion":
		for i in [0, 2, 4]:
			foes[i].take_hit(99999, false, p.position)
		await scene.get_tree().create_timer(0.8).timeout
	if n.get("kind", "") == "passive":
		for i in 5:
			p.basic_attack((foes[i % 3].position - p.position).normalized())
			await scene.get_tree().create_timer(0.95).timeout
		return
	if n.get("kind", "") == "ultimate":
		p.use_ability(Player.ULTIMATE, Vector2.RIGHT)
		return
	Progression.set_slot(0, id)
	p.use_ability(0, Vector2.RIGHT)
	if id == "wraith_form":
		await scene.get_tree().create_timer(0.7).timeout
		for way: Vector2 in [Vector2(1, 0), Vector2(0.6, 0.8), Vector2(1, -0.6), Vector2(-1, -0.4), Vector2(-1, 0.3)]:
			p.test_input = way
			await scene.get_tree().create_timer(0.8).timeout
		p.test_input = Vector2.ZERO
	elif id == "arcane_surge":
		for i in 6:
			await scene.get_tree().create_timer(0.75).timeout
			p.basic_attack((foes[i % 3].position - p.position).normalized())


## The word at the end of the king's road.
func before_world_roadend() -> void:
	_teen()


func world_roadend(scene: Node) -> void:
	_go(scene, Vector2(6850, 2080))
	scene.hud.visible = true
	scene.hud.ask_to_travel("kingdom")


## The end of the king's road, with the tax collectors on it.
func before_world_border() -> void:
	_teen()


func world_border(scene: Node) -> void:
	_go(scene, Vector2(6660, 2110))
	scene.hud.visible = true
	var c: TaxParty = scene.collectors
	c.arrive()
	for i in 3:
		c.men[i].position = Vector2(6560 + i * 38, 2080)


## The first lesson, and the quest on screen with its "Walk there".
func before_world_lesson() -> void:
	_teen()


func world_lesson(scene: Node) -> void:
	_go(scene, Vector2(1700, 1900))
	scene.hud.visible = true
	scene.hud.start_tutorial()


func before_world_lessonquest() -> void:
	_teen()


func world_lessonquest(scene: Node) -> void:
	world_lesson(scene)
	for id in QuestManager.upcoming():
		if QuestManager.is_available(id):
			QuestManager.start(id)
			break
	scene.hud._news.clear()
	while scene.hud.tutorial._title.text != "Let your feet find the way":
		scene.hud.tutorial._go_on()


func before_world_firsttime() -> void:
	_teen()


func world_firsttime(scene: Node) -> void:
	_go(scene, Vector2(1700, 1900))
	scene.hud.visible = true
	var pages: Array = scene._intro_pages()
	scene.hud.narrate("Prologue", [pages[-1]], [["Teach me", scene.hud.start_tutorial], ["I know how to play", scene.hud.close_dialogue]])


func before_world_journalwalk() -> void:
	_teen()


func world_journalwalk(scene: Node) -> void:
	world_lessonquest(scene)
	scene.hud.tutorial._close()
	scene.hud.toggle_journal()


func before_world_wardrobe_king() -> void:
	_teen()


## The Archmage girl at the end of her road, in the Look row.
func world_wardrobe_king(scene: Node) -> void:
	_level_ten(scene, "archmage", "girl")
	GameManager.character.level = 50
	Looks.wear("sage50")
	scene.player.refresh_gear()
	scene.hud.visible = true
	scene.hud.toggle_character()


## The Archmage's whole tree at the highest level, one skill awakened.
func before_world_magetree() -> void:
	before_world_tree()


func world_magetree(scene: Node) -> void:
	_level_ten(scene, "archmage", "girl")
	GameManager.character.level = 74
	for n: Dictionary in Progression.nodes().values():
		if n.kind == "skill" and n.get("path", "archmage") == "archmage":
			for i in 4 if n.id in ["firebolt", "blink", "ice_shard"] else 2:
				Progression.learn(n.id)
	scene.player.refresh_gear()
	scene.hud.visible = true
	scene.hud.toggle_character(1)
	scene.hud._character.tree._press("blink")


## The end of the story among the quests to come.
func before_world_last() -> void:
	_story(30, ["q030_a_letter_with_a_crown"])


func world_last(scene: Node) -> void:
	scene.hud.toggle_journal()
	scene.hud._journal.tab = 1
	scene.hud._journal.selected = &"k09_the_unwritten_crown"
	scene.hud._journal._rebuild()


## The kingdom of Valedorn at eight places.
func _kingdom(scene: Node, at: Vector2) -> void:
	EventManager.set_flag(&"seen_valedorn")
	scene.hud.close_dialogue()
	scene._place_player(at)
	scene.hud.visible = true


func before_world_k_west() -> void:
	_teen()
	GameManager.character["map"] = "kingdom"


func before_world_k_market() -> void:
	before_world_k_west()


func before_world_k_castle() -> void:
	before_world_k_west()


func before_world_k_lava() -> void:
	before_world_k_west()


func before_world_k_ridge() -> void:
	before_world_k_west()


func before_world_k_fen() -> void:
	before_world_k_west()


func before_world_k_crown() -> void:
	before_world_k_west()


func before_world_k_night() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 22 * 60


func before_world_k_map() -> void:
	before_world_k_west()


func before_world_k_gate() -> void:
	before_world_k_west()


func world_k_west(scene: Node) -> void:
	_kingdom(scene, scene._road_end())


func world_k_gate(scene: Node) -> void:
	_kingdom(scene, Vector2(4330, 4800))


func world_k_market(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4900))


func world_k_castle(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4330))


func world_k_night(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4800))


func world_k_lava(scene: Node) -> void:
	_kingdom(scene, Vector2(4460, 700))


func world_k_ridge(scene: Node) -> void:
	_kingdom(scene, Vector2(5650, 2250))


func world_k_fen(scene: Node) -> void:
	_kingdom(scene, Vector2(5650, 7520))


func world_k_crown(scene: Node) -> void:
	_kingdom(scene, Vector2(9820, 7220))


func world_k_map(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4800))
	scene.hud.toggle_map()


func before_world_k_fall() -> void:
	before_world_k_west()


func world_k_fall(scene: Node) -> void:
	_kingdom(scene, Vector2(11600, 1640))
	scene.hud.visible = false


func before_world_k_stairs() -> void:
	before_world_k_west()


func world_k_stairs(scene: Node) -> void:
	_kingdom(scene, Vector2(8400, 4400))


func before_world_k_bridge() -> void:
	before_world_k_west()


func world_k_bridge(scene: Node) -> void:
	_kingdom(scene, Vector2(3480, 4741))
	scene.hud.visible = false


func before_world_k_thicket() -> void:
	before_world_k_west()


func world_k_thicket(scene: Node) -> void:
	_kingdom(scene, Vector2(2500, 3000))


func before_world_k_camp() -> void:
	before_world_k_west()


func world_k_camp(scene: Node) -> void:
	_kingdom(scene, Vector2(11000, 4500))


func before_world_k_ruin() -> void:
	before_world_k_west()


func world_k_ruin(scene: Node) -> void:
	_kingdom(scene, Vector2(11050, 8480))


func before_world_k_h1() -> void:
	before_world_k_west()


func world_k_h1(scene: Node) -> void:
	_kingdom(scene, Vector2(4900, 4900))
	scene.hud.visible = false


func before_world_k_h2() -> void:
	before_world_k_west()


func world_k_h2(scene: Node) -> void:
	_kingdom(scene, Vector2(6150, 4900))
	scene.hud.visible = false


func before_world_k_h3() -> void:
	before_world_k_west()


func world_k_h3(scene: Node) -> void:
	_kingdom(scene, Vector2(5150, 5330))
	scene.hud.visible = false


func before_world_k_h4() -> void:
	before_world_k_west()


func world_k_h4(scene: Node) -> void:
	_kingdom(scene, Vector2(6500, 5250))
	scene.hud.visible = false


func before_world_k_h5() -> void:
	before_world_k_west()


func world_k_h5(scene: Node) -> void:
	_kingdom(scene, Vector2(5000, 4600))
	scene.hud.visible = false


func before_world_k_h6() -> void:
	before_world_k_west()


func world_k_h6(scene: Node) -> void:
	_kingdom(scene, Vector2(4000, 4750))
	scene.hud.visible = false


func before_world_k_fall2() -> void:
	before_world_k_west()


func world_k_fall2(scene: Node) -> void:
	_kingdom(scene, Vector2(11640, 2820))
	scene.hud.visible = false


func before_world_k_g1() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_g1(scene: Node) -> void:
	_kingdom(scene, Vector2(6480, 3700))


func before_world_k_g2() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1200


func world_k_g2(scene: Node) -> void:
	_kingdom(scene, Vector2(6480, 3700))


func before_world_k_g3() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_g3(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 5640))


func before_world_k_g4() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1200


func world_k_g4(scene: Node) -> void:
	_kingdom(scene, Vector2(4290, 4800))


func before_world_k_g5() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_g5(scene: Node) -> void:
	_kingdom(scene, Vector2(6700, 4800))


func before_world_k_g6() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_g6(scene: Node) -> void:
	_kingdom(scene, Vector2(4470, 4830))


func before_world_k_p1() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_p1(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4870))


func before_world_k_p2() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_p2(scene: Node) -> void:
	_kingdom(scene, Vector2(4300, 4800))


func before_world_k_p3() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_p3(scene: Node) -> void:
	_kingdom(scene, Vector2(6480, 3640))


func before_world_k_p4() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_p4(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 5660))


func before_world_k_p5() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_p5(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4660))


func before_world_k_p6() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1120


func world_k_p6(scene: Node) -> void:
	_kingdom(scene, Vector2(4540, 4800))


func before_world_k_q3() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1380


func world_k_q3(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4720))


func before_world_k_q4() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_q4(scene: Node) -> void:
	_kingdom(scene, Vector2(3230, 4860))


func before_world_k_q5() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_q5(scene: Node) -> void:
	_kingdom(scene, Vector2(8960, 4150))


func before_world_k_q6() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_q6(scene: Node) -> void:
	_kingdom(scene, Vector2(6300, 7010))


func before_world_k_q1() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_q1(scene: Node) -> void:
	_kingdom(scene, Vector2(5320, 4950))
	scene.hud.open_npc(scene.citizen("market_baker"))


func before_world_k_q2() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 600


## The king on his walk, and one word with him.
func world_k_q2(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4870))
	var king: Citizen = scene.citizen("king")
	king._at = 1
	king._goal = king.def.walk.stops[1]
	king.position = Vector2(5600, 4800)
	king.room = ""
	king._path.clear()
	king._nap = 99.0
	king._wait = 0.0
	for id in ["royal_guard_c", "royal_guard_d"]:
		scene.citizen(id)._drift()


func before_world_k_r1() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_r1(scene: Node) -> void:
	_kingdom(scene, Vector2(5540, 4960))


func before_world_k_r2() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_r2(scene: Node) -> void:
	_kingdom(scene, Vector2(1200, 1190))


func before_world_k_r3() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_r3(scene: Node) -> void:
	_kingdom(scene, Vector2(9100, 2130))


func before_world_k_r4() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_r4(scene: Node) -> void:
	_kingdom(scene, Vector2(4720, 7600))


func before_world_k_r5() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_r5(scene: Node) -> void:
	_kingdom(scene, Vector2(540, 3880))


func before_world_k_r6() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_r6(scene: Node) -> void:
	_kingdom(scene, Vector2(11070, 7430))


## The kingdom's monsters where they live.
const LAIRS := {"hounds": Vector2(1200, 4470), "camp": Vector2(1450, 8480), "ridge": Vector2(11100, 4560), "troll": Vector2(11180, 480), "wraith": Vector2(6420, 8800),
	"lava": Vector2(5460, 520), "crown": Vector2(11060, 8600), "straw": Vector2(1300, 1800), "slimes": Vector2(5850, 2420)}


func _lair(scene: Node, at: String) -> void:
	_kingdom(scene, LAIRS[at])
	GameManager.character.level = 80
	scene.player.revive()
	scene.player.ch().hp = 90000
	for i in 60:
		scene.foes._look = 0.0
		scene.foes.look()
	for z in scene.foes.zones:
		if z.great and z.rect.grow(260.0).has_point(LAIRS[at]):
			scene.spawn_enemy(z.enemy, int(z.level[1]), LAIRS[at] + Vector2(130, -10), z.rect)
	for e: Enemy in scene.get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(scene.player.global_position) > 230.0:
			e.global_position = scene.player.global_position + (e.global_position - scene.player.global_position).limit_length(230.0)
		if e is Boss:
			e.global_position = scene.player.global_position + Vector2(120, -10)
			e.engaged = true


func before_world_k_l_hounds() -> void:
	before_world_k_west()


func world_k_l_hounds(scene: Node) -> void:
	_lair(scene, "hounds")


func before_world_k_l_camp() -> void:
	before_world_k_west()


func world_k_l_camp(scene: Node) -> void:
	_lair(scene, "camp")


func before_world_k_l_ridge() -> void:
	before_world_k_west()


func world_k_l_ridge(scene: Node) -> void:
	_lair(scene, "ridge")


func before_world_k_l_troll() -> void:
	before_world_k_west()


func world_k_l_troll(scene: Node) -> void:
	_lair(scene, "troll")


func before_world_k_l_wraith() -> void:
	before_world_k_west()


func world_k_l_wraith(scene: Node) -> void:
	_lair(scene, "wraith")


func before_world_k_l_lava() -> void:
	before_world_k_west()


func world_k_l_lava(scene: Node) -> void:
	_lair(scene, "lava")


func before_world_k_l_crown() -> void:
	before_world_k_west()


func world_k_l_crown(scene: Node) -> void:
	_lair(scene, "crown")


func before_world_k_l_straw() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 22 * 60


func world_k_l_straw(scene: Node) -> void:
	_lair(scene, "straw")


func before_world_k_l_slimes() -> void:
	before_world_k_west()


func world_k_l_slimes(scene: Node) -> void:
	_lair(scene, "slimes")


func before_world_k_forge() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_forge(scene: Node) -> void:
	_kingdom(scene, Vector2(6400, 4975))


func before_world_k_forge_night() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1330


func world_k_forge_night(scene: Node) -> void:
	_kingdom(scene, Vector2(6400, 4975))


func before_world_k_street() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 720


func world_k_street(scene: Node) -> void:
	_kingdom(scene, Vector2(6240, 5180))


func before_world_k_r_forge() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_forge(scene: Node) -> void:
	await _in_the_city(scene, "forge", Vector2(6312, 4928))


func before_world_k_r_potions() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_potions(scene: Node) -> void:
	await _in_the_city(scene, "potions", Vector2(5320, 4704))


func before_world_k_r_robes() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_robes(scene: Node) -> void:
	await _in_the_city(scene, "robes", Vector2(5464, 4704))


func before_world_k_r_jewels() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_jewels(scene: Node) -> void:
	await _in_the_city(scene, "jewels", Vector2(5736, 4704))


func before_world_k_r_books() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_books(scene: Node) -> void:
	await _in_the_city(scene, "books", Vector2(5944, 4704))


func before_world_k_r_tavern() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_tavern(scene: Node) -> void:
	await _in_the_city(scene, "tavern", Vector2(6072, 4704))


func before_world_k_r_guild() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_guild(scene: Node) -> void:
	await _in_the_city(scene, "guild", Vector2(5112, 4704))


func before_world_k_r_castle() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_castle(scene: Node) -> void:
	await _in_the_city(scene, "castle", Vector2(5592, 4224))


func before_world_k_r_upstairs() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_upstairs(scene: Node) -> void:
	await _in_the_city(scene, "upstairs", Vector2(5592, 4224))


func before_world_k_r_throne() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_throne(scene: Node) -> void:
	await _in_the_city(scene, "throne", Vector2(5592, 4224))


func before_world_k_r_war() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_war(scene: Node) -> void:
	await _in_the_city(scene, "war", Vector2(5592, 4224))


func before_world_k_r_barracks() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_barracks(scene: Node) -> void:
	await _in_the_city(scene, "barracks", Vector2(5592, 4224))


func before_world_k_r_chapel() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_chapel(scene: Node) -> void:
	await _in_the_city(scene, "chapel", Vector2(5592, 4224))


func before_world_k_r_treasury() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_treasury(scene: Node) -> void:
	await _in_the_city(scene, "treasury", Vector2(5592, 4224))


func before_world_k_r_dining() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_dining(scene: Node) -> void:
	await _in_the_city(scene, "dining", Vector2(5592, 4224))


func before_world_k_r_gallery() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_gallery(scene: Node) -> void:
	await _in_the_city(scene, "gallery", Vector2(5592, 4224))


func before_world_k_r_royal_bed() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_royal_bed(scene: Node) -> void:
	await _in_the_city(scene, "royal_bed", Vector2(5592, 4224))


func before_world_k_r_library() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_library(scene: Node) -> void:
	await _in_the_city(scene, "library", Vector2(5592, 4224))


func before_world_k_r_council() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_council(scene: Node) -> void:
	await _in_the_city(scene, "council", Vector2(5592, 4224))


func before_world_k_r_cells() -> void:
	before_world_k_west()
	TimeManager.minute_of_day = 1140


func world_k_r_cells(scene: Node) -> void:
	await _in_the_city(scene, "cells", Vector2(5592, 4224))


func _in_the_city(scene: Node, key: String, door: Vector2) -> void:
	_kingdom(scene, door + Vector2(0, 10))
	await scene.enter(key, door, false)


func before_world_k_s_forge() -> void:
	before_world_k_west()
	GameManager.character.level = 45
	InventoryManager.gold = 9000


func world_k_s_forge(scene: Node) -> void:
	await _in_the_city(scene, "forge", Vector2(6072, 4704))
	scene.hud.open_shop("forge", scene.citizen(Shop.CITY["forge"].keeper).display_name())


func before_world_k_s_potions() -> void:
	before_world_k_west()
	GameManager.character.level = 45
	InventoryManager.gold = 9000


func world_k_s_potions(scene: Node) -> void:
	await _in_the_city(scene, "potions", Vector2(6072, 4704))
	scene.hud.open_shop("potions", scene.citizen(Shop.CITY["potions"].keeper).display_name())


func before_world_k_s_robes() -> void:
	before_world_k_west()
	GameManager.character.level = 45
	InventoryManager.gold = 9000


func world_k_s_robes(scene: Node) -> void:
	await _in_the_city(scene, "robes", Vector2(6072, 4704))
	scene.hud.open_shop("robes", scene.citizen(Shop.CITY["robes"].keeper).display_name())


func before_world_k_s_jewels() -> void:
	before_world_k_west()
	GameManager.character.level = 45
	InventoryManager.gold = 9000


func world_k_s_jewels(scene: Node) -> void:
	await _in_the_city(scene, "jewels", Vector2(6072, 4704))
	scene.hud.open_shop("jewels", scene.citizen(Shop.CITY["jewels"].keeper).display_name())


func before_world_k_s_books() -> void:
	before_world_k_west()
	GameManager.character.level = 45
	InventoryManager.gold = 9000


func world_k_s_books(scene: Node) -> void:
	await _in_the_city(scene, "books", Vector2(6072, 4704))
	scene.hud.open_shop("books", scene.citizen(Shop.CITY["books"].keeper).display_name())


func before_world_k_s_tavern() -> void:
	before_world_k_west()
	GameManager.character.level = 45
	InventoryManager.gold = 9000


func world_k_s_tavern(scene: Node) -> void:
	await _in_the_city(scene, "tavern", Vector2(6072, 4704))
	scene.hud.open_shop("tavern", scene.citizen(Shop.CITY["tavern"].keeper).display_name())


func before_world_k_hall() -> void:
	before_world_k_r_castle()


## The far end of the hallway.
func world_k_hall(scene: Node) -> void:
	await _in_the_city(scene, "castle", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("castle").position + Vector2(160, 200))


func before_world_k_hall2() -> void:
	before_world_k_r_castle()


func world_k_hall2(scene: Node) -> void:
	await _in_the_city(scene, "castle", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("castle").position + Vector2(160, 300))


func before_world_k_hall3() -> void:
	before_world_k_r_castle()


func world_k_hall3(scene: Node) -> void:
	await _in_the_city(scene, "castle", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("castle").position + Vector2(160, 470))


func before_world_k_door() -> void:
	before_world_k_r_castle()


func world_k_door(scene: Node) -> void:
	await _in_the_city(scene, "castle", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("castle").position + Vector2(60, 150))


func before_world_k_war2() -> void:
	before_world_k_r_castle()


func world_k_war2(scene: Node) -> void:
	await _in_the_city(scene, "war", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("war").position + Vector2(380, 250))


func before_world_k_treasury2() -> void:
	before_world_k_r_castle()


func world_k_treasury2(scene: Node) -> void:
	await _in_the_city(scene, "treasury", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("treasury").position + Vector2(70, 170))


func before_world_k_hall4() -> void:
	before_world_k_r_castle()


func world_k_hall4(scene: Node) -> void:
	await _in_the_city(scene, "upstairs", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("upstairs").position + Vector2(160, 300))


func before_world_k_hall5() -> void:
	before_world_k_r_castle()


func world_k_hall5(scene: Node) -> void:
	await _in_the_city(scene, "upstairs", Vector2(5592, 4224))
	scene._place_player(scene.rooms.room("upstairs").position + Vector2(160, 150))


# --- every skill of level 80, on the buttons and in the tree ------------------------
func _all_skills(path: String) -> void:
	_teen()
	GameManager.character.level = 80
	TestHero.take_path(path)


func before_world_full() -> void:
	_all_skills("archmage")


func world_full(scene: Node) -> void:
	_go(scene, Vector2(1560, 1800))
	for npc in scene.get_tree().get_nodes_in_group("npcs"):
		if str(npc.get("npc_id")) == "elder" or npc == scene.get_tree().get_nodes_in_group("npcs")[0]:
			_go(scene, npc.position + Vector2(18, 10))


func before_world_full2() -> void:
	_all_skills("necromancer")
	GameManager.character.skill_set = 1


func world_full2(scene: Node) -> void:
	_go(scene, Vector2(1700, 1900))
	scene.player.cooldowns["dodge"] = 0.3
	scene.player._set_mp(20)


func before_world_place() -> void:
	_all_skills("archmage")


func world_place(scene: Node) -> void:
	scene.hud.toggle_character(1)
	scene.hud._character.tree._pick("wall_of_fire")


func before_world_sign() -> void:
	_all_skills("necromancer")


func world_sign(scene: Node) -> void:
	scene.hud.toggle_character(1)
	scene.hud._character.tree._pick("signature")


# --- the quests of the kingdom ------------------------------------------------------
func _kingdom_story(level: int, active: Array, done: Array, minute := 11 * 60) -> void:
	_teen()
	GameManager.character.level = level
	GameManager.character["map"] = "kingdom"
	EventManager.set_flag(&"seen_valedorn")
	TimeManager.from_dict({"day": 40, "minute": minute})
	for id: String in GameData.quests():
		if not id in active and (not GameData.quest(id).has("land") or id in done):
			QuestManager._states[StringName(id)] = QuestManager.State.COMPLETED
	for id: String in active:
		QuestManager.start(StringName(id))


func _stand_at(scene: Node, at: Vector2) -> void:
	scene.player.position = at
	scene.camera.position = at
	scene.camera.reset_smoothing()


func before_world_k_wagon() -> void:
	_kingdom_story(36, ["k10_the_kings_harvest"], [])
	QuestManager.record("kill", "toll_master")


func world_k_wagon(scene: Node) -> void:
	var e: Escort = scene.get_tree().get_first_node_in_group("escorts")
	if e == null:
		scene.quests._refresh_spots()
		e = scene.get_tree().get_first_node_in_group("escorts")
	_stand_at(scene, e.position + Vector2(10, 40))
	e.interact(scene)


func before_world_k_maren() -> void:
	_kingdom_story(38, ["f06_sister_marens_road"], [])


func world_k_maren(scene: Node) -> void:
	world_k_wagon(scene)


func before_world_k_cells() -> void:
	_kingdom_story(50, [], ["k12_the_chief_under_the_ridge"])


func world_k_cells(scene: Node) -> void:
	scene.hud._accept(&"k05_the_cell_below")
	await scene.get_tree().process_frame
	scene.hud.close_dialogue()


func world_k_wine(scene: Node) -> void:
	scene.hud._accept(&"k05_the_cell_below")


func before_world_k_wine() -> void:
	before_world_k_cells()


func before_world_k_gallery() -> void:
	_kingdom_story(45, ["k04_the_long_gallery"], [], 21 * 60)


func world_k_gallery(scene: Node) -> void:
	await scene.enter("castle", scene.door_at("castle"), false)
	await scene.pass_to("upstairs", false)
	scene.indoors = "gallery"
	scene.rooms.show_room("gallery")
	scene._place_player(scene.rooms.room("gallery").position + Vector2(260, 160))
	scene.quests._refresh_spots()


func before_world_k_choice() -> void:
	_kingdom_story(80, [], GameData.quests().keys().filter(func(q: String) -> bool: return q != "k09_the_unwritten_crown"))
	QuestManager.start(&"k09_the_unwritten_crown")
	QuestManager.record("talk", "guard_captain")
	QuestManager.record("talk", "advisor")


func world_k_choice(scene: Node) -> void:
	scene.hud.open_npc(scene.citizen("king"))
	while not scene.hud._dlg_pages.is_empty():
		scene.hud._next_page()


func before_world_k_ending() -> void:
	before_world_k_choice()


func world_k_ending(scene: Node) -> void:
	var c: Dictionary = GameData.quest("k09_the_unwritten_crown").choices[1]
	scene.hud.narrate(c.title, c.scene, [["Go on playing", scene.hud.close_dialogue]])


func before_world_k_goose() -> void:
	_kingdom_story(58, [], ["k01_the_gates_of_valedorn", "k05_the_cell_below", "k06_the_unwritten_name"], 21 * 60)


func world_k_goose(scene: Node) -> void:
	await scene.enter("tavern", scene.door_at("tavern"), false)


func before_world_k_pick() -> void:
	_kingdom_story(51, ["s01_black_water"], ["k05_the_cell_below"])


func world_k_pick(scene: Node) -> void:
	_kingdom(scene, Vector2(6000, 6940))
	scene.quests._refresh_spots()


func before_world_k_log() -> void:
	_kingdom_story(42, ["i02_the_closed_mine"], ["k03_the_kings_table"])


func world_k_log(scene: Node) -> void:
	scene.hud.toggle_journal()


func world_market_place(scene: Node) -> void:
	var c: Camera2D = scene.camera
	scene.player.position = Vector2(1840, 1960)
	c.position = scene.player.position
	c.zoom = Vector2.ONE * 1.1
	c.reset_smoothing()
	scene.hud.visible = false


func before_world_trader() -> void:
	_teen()
	TimeManager.from_dict({"day": 5, "minute": 10 * 60})


func world_trader(scene: Node) -> void:
	_stand_at(scene, Vector2(2050, 1985))


func before_world_trader_road() -> void:
	_teen()
	TimeManager.from_dict({"day": 5, "minute": 7 * 60})


func world_trader_road(scene: Node) -> void:
	var t: TradeWagon = scene.trader
	t._day = 5
	t._come(false)
	t._gone = 1500.0
	t._place(0.0)
	_stand_at(scene, t.wagon.position + Vector2(-30, 60))


func before_world_trader_shop() -> void:
	before_world_trader()


func world_trader_shop(scene: Node) -> void:
	_stand_at(scene, Vector2(2050, 1985))
	await scene.get_tree().create_timer(0.3).timeout
	scene.hud.open_shop("wagon", "Jory Pennywhistle")


func before_world_visitor() -> void:
	before_world_trader()


func world_visitor(scene: Node) -> void:
	await scene.get_tree().create_timer(0.3).timeout
	var g: Guest = scene.visitors.here[0]
	_stand_at(scene, g.position + Vector2(24, 16))
	scene.hud.open_npc(g)


func _gate(scene: Node, side: String, seconds: float) -> void:
	var a: GateAttack = scene.attack
	for e: Node in scene.get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	GateAttack.book().held[side] = 4
	a.warn(side)
	_kingdom(scene, a.ground() - a.outward() * 30.0)
	scene.hud._news.clear()
	for id in a._kinds:
		a._sheets.append(load(GameData.enemy(id).sheet))
	a._time = GateAttack.READY
	scene.player._invuln = 99.0
	await scene.get_tree().create_timer(seconds).timeout


func before_world_k_gate_w() -> void:
	_kingdom_story(36, [], ["k01_the_gates_of_valedorn"])


func world_k_gate_w(scene: Node) -> void:
	await _gate(scene, "west", 7.0)


func before_world_k_gate_n() -> void:
	_kingdom_story(66, [], ["k01_the_gates_of_valedorn"])


func world_k_gate_n(scene: Node) -> void:
	await _gate(scene, "north", 7.5)


func before_world_k_gate_e() -> void:
	_kingdom_story(48, [], ["k01_the_gates_of_valedorn"])


func world_k_gate_e(scene: Node) -> void:
	await _gate(scene, "east", 8.5)


func before_world_k_gate_s() -> void:
	_kingdom_story(57, [], ["k01_the_gates_of_valedorn"])


func world_k_gate_s(scene: Node) -> void:
	await _gate(scene, "south", 7.0)


func before_world_k_gate_won() -> void:
	_kingdom_story(57, [], ["k01_the_gates_of_valedorn"])


func world_k_gate_won(scene: Node) -> void:
	await _gate(scene, "south", 7.0)
	scene.attack.guards[1].take_damage(9999999.0, Vector2.ZERO)
	await scene.get_tree().create_timer(1.4).timeout
	scene.attack._won()


func before_world_k_gate_map() -> void:
	_kingdom_story(57, ["k01_the_gates_of_valedorn"], [])


func world_k_gate_map(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4760))
	scene.attack.warn("south")
	scene.hud.toggle_map()


func before_world_k_gate_horn() -> void:
	_kingdom_story(57, ["k01_the_gates_of_valedorn"], [])


func world_k_gate_horn(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4760))
	scene.hud._news.clear()
	scene.attack.warn("south")


func before_world_k_board() -> void:
	_kingdom_story(47, [], ["k01_the_gates_of_valedorn", "k02_a_name_in_the_guild_book"])


func world_k_board(scene: Node) -> void:
	await scene.enter("guild", scene.door_at("guild"), false)
	scene.hud.open_board()


func before_world_k_board_f() -> void:
	before_world_k_board()


func world_k_board_f(scene: Node) -> void:
	await scene.enter("guild", scene.door_at("guild"), false)
	Contracts.renew()
	Contracts.take(Contracts.today("F")[1], "halla")
	QuestManager._states[StringName(Contracts.today("F")[2])] = QuestManager.State.COMPLETED
	scene.hud.open_board()
	scene.hud._guild.rank = "F"
	scene.hud._guild.rebuild()


func before_world_k_guild() -> void:
	before_world_k_board()


func world_k_guild(scene: Node) -> void:
	await scene.enter("guild", scene.door_at("guild"), false)


func before_world_k_contracts() -> void:
	before_world_k_board()


func world_k_contracts(scene: Node) -> void:
	Contracts.renew()
	scene.hud.toggle_journal()
	scene.hud._journal.tab = 1
	scene.hud._journal._rebuild()


func before_world_k_name() -> void:
	_kingdom_story(57, [], GameData.quests().keys().filter(func(q: String) -> bool: return GameData.quest(q).has("land") and int(GameData.quest(q).level) < 57))


func world_k_name(scene: Node) -> void:
	scene.hud._news.clear()
	scene.hud.toggle_character()


func _feats(level: int, group: String, scene: Node) -> void:
	GameManager.character.level = level
	for a: Dictionary in AchievementManager.all():
		if a.has("count"):
			AchievementManager.note(a.count, int(int(a.need) * [1.0, 0.4, 0.15][hash(a.id) % 3]))
		for k: String in a.get("of", []):
			if hash(k) % 5 < 2:
				AchievementManager.note(k)
	AchievementManager.look()
	for c in scene.hud._toasts.get_children():
		c.queue_free()
	scene.hud._news.clear()
	BookPage._chosen["Achievements"] = group
	scene.hud.toggle_character(2)


func before_world_k_feats() -> void:
	before_world_k_name()


func world_k_feats(scene: Node) -> void:
	_feats(57, "hunt", scene)


func before_world_k_feats_secret() -> void:
	before_world_k_name()


func world_k_feats_secret(scene: Node) -> void:
	_feats(57, "secret", scene)


func before_world_k_said() -> void:
	AchievementManager.enabled = false
	before_world_k_name()


## Every banner at once, with words short and long.
func world_k_said(scene: Node) -> void:
	scene.hud.visible = false
	var page := CanvasLayer.new()
	scene.add_child(page)
	var rows := [["The King's Border", "", "greenfield", ""], ["The Golden Wheat", "", "fields", "kingdom/crest_fields"], ["The Whispering Pass of the Old Kings", "", "ironridge", "kingdom/crest_ironridge"], ["Shadowfen", "", "shadowfen", "kingdom/crest_shadowfen"],
		["The Scorchlands", "", "scorchlands", "kingdom/crest_scorchlands"], ["Forgotten Crownlands", "", "crownlands", "kingdom/crest_crownlands"],
		["Valedorn calls you: Friend of the Crown", "A gift from the city is in your bag  ·  +4500 gold  ·  the city's shops ask 10% less", "valedorn", "kingdom/rep_4_friend"],
		["The Mountain Is Quieter", "Achievement  ·  Defeat the Ironhide Troll Chief  ·  +1,000 gold", "achievement", "item:troll_treads"],
		["Level 57", "", "level", ""], ["Knives without Hands", "New quest  ·  press J for details", "quest", ""], ["Quest complete", "A Poor Villager's Son", "done", ""],
		["The north gate is under attack!", "The guards need help. It is marked on the map.", "alarm", ""]]
	for i in rows.size():
		var a := Announcement.create(rows[i][0], rows[i][1], rows[i][2], BookPage.picture(rows[i][3]) if rows[i][3] != "" else null, 620.0)
		a.position = Vector2(320 + 640 * (i % 2) - a.size.x / 2.0, 2 + 112 * (i / 2))
		page.add_child(a)


func before_world_k_wheat() -> void:
	AchievementManager.enabled = false
	before_world_k_name()


## The wheat of Golden Acres.
func world_k_wheat(scene: Node) -> void:
	scene.hud.visible = false
	scene.player.position = Vector2(350, 3130)
	scene.camera.position = scene.player.position


func before_world_wheat() -> void:
	before_world_village()
	AchievementManager.enabled = false


## The wheat beside Ashbrook, with the hero in it.
func world_wheat(scene: Node) -> void:
	scene.hud.visible = false
	scene.player.position = Vector2(2770, 2110)
	scene.camera.position = scene.player.position


func before_world_k_notes() -> void:
	AchievementManager.enabled = false
	before_world_k_name()


## The small notes at the side, a boss's words and the banner of the hour.
func world_k_notes(scene: Node) -> void:
	scene.hud._news.clear()
	scene.hud.show_area("The first wave is coming!", "Gorrak the Splitter leads it.", "alarm")
	scene.hud.toast("+2 Golden Wheat  (Resourceful)")
	scene.hud.toast("Bandit Captain defeated  ·  +1240 gold  ·  Supreme Health Potion, Royal Seal, Bandit Coin, Wolf Fang")
	scene.hud.toast("Found: Crownless Hood (Legendary)", Color("e2a33a"))
	scene.hud.toast("The door is locked. Somebody here may know a way.")
	scene.hud.caption("You carry his face. I buried that face twenty years ago, and I will bury it again tonight.", 9.0)


func before_world_k_feat_card() -> void:
	AchievementManager.enabled = false
	before_world_k_name()


func world_k_feat_card(scene: Node) -> void:
	scene.hud._news.clear()
	scene.hud._on_achievements(["boss_troll_chief"], 1000)


func before_world_k_book() -> void:
	before_world_k_name()


func world_k_book(scene: Node) -> void:
	_feats(57, "hunt", scene)
	scene.hud.toggle_character()
	for id: String in ["old_greyfang", "goblin_scout", "goblin_warrior", "pale_beast", "mushroom_mother"]:
		AchievementManager.note("kill:" + id, 14)
	scene.hud.toggle_character(3)


func before_world_k_book_gifts() -> void:
	before_world_k_name()


func world_k_book_gifts(scene: Node) -> void:
	for id: String in ["ashwood_grip", "royal_letter", "guild_badge", "moonstone", "lucky_coin"]:
		AchievementManager.note("own:" + id)
	BookPage._chosen["Collection"] = "treasures"
	scene.hud.toggle_character(3)
	scene.hud.show_saved()


func before_world_k_rank() -> void:
	before_world_k_name()


func world_k_rank(scene: Node) -> void:
	AchievementManager.note("contract", 22)
	AchievementManager.note("gate", 3)
	GuildRank.look(scene.hud)
	scene.hud._news.clear()
	scene.hud.toggle_character(0)


func before_world_k_trial() -> void:
	before_world_k_name()


func world_k_trial(scene: Node) -> void:
	AchievementManager.note("contract", 32)
	GuildRank.look(scene.hud)
	Contracts.renew()
	scene.hud.open_board()


func before_world_k_saved() -> void:
	before_world_k_name()


func world_k_saved(scene: Node) -> void:
	scene.hud._news.clear()
	scene.hud.show_saved()


## In front of one of the travel portals.
func _at_portal(scene: Node, id: String, off := Vector2(0, 60)) -> void:
	scene.player.position = Portal.front(id) + off
	scene.camera.position = scene.player.position + Vector2(0, -50)
	scene.camera.reset_smoothing()
	scene.hud.visible = false


func before_world_p_ashbrook() -> void:
	before_world_village()
	EventManager.set_flag(&"portal_ashbrook")


func world_p_ashbrook(scene: Node) -> void:
	_at_portal(scene, "ashbrook")


func _before_portal(id: String) -> void:
	AchievementManager.enabled = false
	before_world_k_name()
	EventManager.set_flag(StringName("portal_" + id))


func before_world_p_valedorn() -> void:
	_before_portal("valedorn")


func world_p_valedorn(scene: Node) -> void:
	_at_portal(scene, "valedorn")


func before_world_p_fields() -> void:
	_before_portal("fields")


func world_p_fields(scene: Node) -> void:
	_at_portal(scene, "fields")


func before_world_p_ironridge() -> void:
	_before_portal("ironridge")


func world_p_ironridge(scene: Node) -> void:
	_at_portal(scene, "ironridge")


func before_world_p_shadowfen() -> void:
	_before_portal("shadowfen")


func world_p_shadowfen(scene: Node) -> void:
	_at_portal(scene, "shadowfen")


func before_world_p_scorchlands() -> void:
	_before_portal("scorchlands")


func world_p_scorchlands(scene: Node) -> void:
	_at_portal(scene, "scorchlands")


func before_world_p_crownlands() -> void:
	_before_portal("crownlands")


func world_p_crownlands(scene: Node) -> void:
	_at_portal(scene, "crownlands")


func before_world_portals() -> void:
	before_world_village()
	for id in ["ashbrook", "valedorn", "fields", "ironridge", "crownlands"]:
		EventManager.set_flag(StringName("portal_" + id))
	InventoryManager.gold = 260


## The window of the portals.
func world_portals(scene: Node) -> void:
	_at_portal(scene, "ashbrook", Vector2.ZERO)
	scene.hud.visible = true
	scene.hud.open_portal("ashbrook")


func before_world_birds() -> void:
	before_world_village()


## The square with birds about, as they come and go.
func world_birds(scene: Node) -> void:
	scene.hud.visible = false
	scene.hud._news.clear()
	scene.player.position = Vector2(1830, 2050)
	scene.camera.position = scene.player.position
	scene.camera.reset_smoothing()
	var birds: Birds = scene.get_node("Birds")
	for s: Array in [["finch", 1985, 2085], ["finch", 2003, 2093], ["dove", 1700, 1960], ["dove", 1722, 1952], ["raven", 1990, 1985], ["heron", 1690, 2120]]:
		birds.settle(s[0], {"at": Vector2(s[1], s[2]), "high": 0.0}, true)
	birds.pass_over("swallow", 5)
	for next: Array in [["hawk", 1.5], ["dove", 3.0], ["ember", 5.5]]:
		scene.get_tree().create_timer(next[1]).timeout.connect(func() -> void: birds.pass_over(next[0], 4 if next[0] == "dove" else 1))
	scene.get_tree().create_timer(5.0).timeout.connect(func() -> void:
		scene.create_tween().tween_property(scene.player, "position", Vector2(1945, 2075), 1.2))


func before_world_waking() -> void:
	before_world_village()


## The portal of Ashbrook wakes.
func world_waking(scene: Node) -> void:
	scene.hud.visible = false
	scene.player.position = Portal.front("ashbrook") + Vector2(20, 95)
	scene.camera.position = Portal.front("ashbrook")
	scene.camera.reset_smoothing()
	scene.create_tween().tween_property(scene.player, "position", Portal.front("ashbrook") + Vector2(0, 6), 1.6).set_delay(1.0).finished.connect(func() -> void: scene.portal("ashbrook").interact(scene))


func before_world_asleep() -> void:
	before_world_village()


## Before a portal that has not been activated.
func world_asleep(scene: Node) -> void:
	_at_portal(scene, "ashbrook", Vector2.ZERO)
	scene.hud._news.clear()
	scene.hud.visible = true


## The festivals. `minute` is when the picture is taken; everybody walks there by themselves.
func _before_festival(minute: int) -> void:
	before_world_village()
	Visitors.enabled = false
	AchievementManager.enabled = false
	TimeManager.minute_of_day = minute


func _festival(scene: Node, id: String, zoom := 1.0) -> void:
	seed(5)
	var feast := Festival.dress(scene, id)
	var at := feast.middle + (Vector2(8, -104) if feast.spec.place == "greenfield" else Vector2(66, 62))
	_stand_at(scene, at)
	scene.camera.zoom *= zoom
	scene.camera.position = at
	scene.camera.reset_smoothing()
	scene.hud.visible = false
	Engine.time_scale = float(OS.get_environment("FAST")) if OS.get_environment("FAST") != "" else 1.0
	if OS.get_environment("FAST") != "":
		scene.get_tree().create_timer(float(OS.get_environment("UNTIL"))).timeout.connect(func() -> void: Engine.time_scale = 1.0)


func before_world_f_flower() -> void:
	_before_festival(780)


func world_f_flower(scene: Node) -> void:
	_festival(scene, "flower")


func before_world_f_harvest() -> void:
	_before_festival(990)


func world_f_harvest(scene: Node) -> void:
	_festival(scene, "harvest")


func before_world_f_ball() -> void:
	_kingdom_story(36, ["k10_the_kings_harvest"], [])
	AchievementManager.enabled = false
	TimeManager.minute_of_day = 750


func world_f_ball(scene: Node) -> void:
	_festival(scene, "ball", 0.8)


func before_world_f_crown() -> void:
	_kingdom_story(36, ["k10_the_kings_harvest"], [])
	AchievementManager.enabled = false
	TimeManager.minute_of_day = 1240


func world_f_crown(scene: Node) -> void:
	_festival(scene, "crown", 0.8)


func before_world_f_apple() -> void:
	_kingdom_story(36, ["k10_the_kings_harvest"], [])
	AchievementManager.enabled = false
	TimeManager.minute_of_day = 840


func world_f_apple(scene: Node) -> void:
	_festival(scene, "apple", 0.8)


func before_world_f_lantern() -> void:
	_kingdom_story(36, ["k10_the_kings_harvest"], [])
	AchievementManager.enabled = false
	TimeManager.minute_of_day = 1200


func world_f_lantern(scene: Node) -> void:
	_festival(scene, "lantern", 0.8)


## The middle of the city from high up.
func before_world_k_square() -> void:
	_kingdom_story(36, ["k10_the_kings_harvest"], [])


func world_k_square(scene: Node) -> void:
	_stand_at(scene, Vector2(5600, 5130))
	scene.camera.zoom = Vector2(0.86, 0.86)
	scene.camera.position = Vector2(5600, 5050)
	scene.camera.reset_smoothing()
	scene.hud.visible = false


## The nine people of Ashbrook in a row on their square, the hero in front of them.
func before_world_neighbours() -> void:
	_before_festival(660)


func world_neighbours(scene: Node) -> void:
	_stand_at(scene, Vector2(1786, 2010))
	var x := 1646.0
	for n: Npc in scene.get_tree().get_nodes_in_group("npcs"):
		n.room = ""
		n.visible = true
		n.position = Vector2(x, 1938)
		n._path.clear()
		n._wait = 99.0
		n._marker.modulate.a = 0.0
		n._name_label.modulate.a = 0.0
		x += 34.0
	scene.camera.zoom *= 1.6
	scene.camera.position = Vector2(1782, 1935)
	scene.camera.reset_smoothing()
	scene.hud.visible = false


# --- the hero's own house --------------------------------------------------------
func _before_house(stage: int) -> void:
	before_world_k_west()
	GameManager.character.level = 60
	InventoryManager.gold = 9000
	GameManager.character.house = {"stage": stage, "trunk": {}}
	for who: String in ["goblin_lord", "ancient_beast", "bandit_captain", "troll_chief", "swamp_wraith", "flame_tyrant", "forgotten_king"]:
		AchievementManager.note("kill:" + who)


func before_world_k_sale() -> void:
	_before_house(0)


func world_k_sale(scene: Node) -> void:
	_kingdom(scene, scene.door_at("own") + Vector2(0, 26))


func before_world_k_house_2() -> void:
	_before_house(2)


func world_k_house_2(scene: Node) -> void:
	_kingdom(scene, scene.door_at("own") + Vector2(0, 26))


func before_world_k_house_3() -> void:
	_before_house(3)


func world_k_house_3(scene: Node) -> void:
	_kingdom(scene, scene.door_at("own") + Vector2(0, 26))


func before_world_k_own_1() -> void:
	_before_house(1)


func world_k_own_1(scene: Node) -> void:
	await _in_the_city(scene, "own_1", scene.door_at("own"))


func before_world_k_own_2() -> void:
	_before_house(2)


func world_k_own_2(scene: Node) -> void:
	await _in_the_city(scene, "own_2", scene.door_at("own"))


func before_world_k_own_3() -> void:
	_before_house(3)


func world_k_own_3(scene: Node) -> void:
	await _in_the_city(scene, "own_3", scene.door_at("own"))


func before_world_k_trunk() -> void:
	_before_house(2)


func world_k_trunk(scene: Node) -> void:
	await world_k_own_2(scene)
	scene.hud.open_shop("trunk", "")


func before_world_k_desk() -> void:
	_before_house(1)


func world_k_desk(scene: Node) -> void:
	await world_k_own_1(scene)
	scene.hud.open_desk()


# --- pages with a painting, the food of a festival, the folded buttons -----------
func before_world_k_ending_art() -> void:
	before_world_k_west()


func world_k_ending_art(scene: Node) -> void:
	var choices: Array = QuestManager.definition(&"k09_the_unwritten_crown").choices
	var c: Dictionary = choices[1]
	scene.hud.narrate(c.scene[0].get("title", ""), c.scene.map(func(p: Dictionary) -> Dictionary: return {"painting": "story/ending_" + str(c.id)}.merged(p)))


func before_world_feast_page() -> void:
	before_world_village()


func world_feast_page(scene: Node) -> void:
	var spec: Dictionary = GameData.load_json("res://data/festivals.json").festivals[0]
	scene.hud.narrate("Ashbrook", [{"title": spec.name, "text": spec.about, "painting": "festivals/" + spec.id}], [["To the square", scene.hud.close_dialogue]])


func before_world_unfolded() -> void:
	before_world_village()
	SettingsManager.set_value("game", "buttons_folded", false)


func world_unfolded(scene: Node) -> void:
	world_village(scene)


func before_world_folded() -> void:
	before_world_village()
	SettingsManager.set_value("game", "buttons_folded", true)


func world_folded(scene: Node) -> void:
	world_village(scene)


func before_world_f_table() -> void:
	before_world_f_harvest()


## What the festival's table has to taste.
func world_f_table(scene: Node) -> void:
	world_f_harvest(scene)
	await scene.get_tree().create_timer(1.0).timeout
	scene.hud.visible = true
	scene.hud.open_shop("feast", "The Harvest Feast")


## A painted portrait, and the loading picture of the kingdom.
func before_world_k_painted() -> void:
	before_world_k_west()


func world_k_painted(scene: Node) -> void:
	_kingdom(scene, Vector2(5600, 4760))
	scene.hud.open_npc(scene.citizen("fen_witch"))


func before_world_k_loading() -> void:
	before_world_k_west()
	GameManager.character.map = "kingdom"


func world_k_loading(scene: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	scene.add_child(layer)
	var screen: Node = load("res://scripts/ui/loading_screen.gd").new()
	layer.add_child(screen)
	screen._say(0.6, "Making the world ready  ·  60%")


func before_world_k_tavern_room() -> void:
	before_world_k_west()


func world_k_tavern_room(scene: Node) -> void:
	await scene.enter("tavern", scene.door_at("tavern"), false)


func before_world_in_forge() -> void:
	before_world_dialogue()


func world_in_forge(scene: Node) -> void:
	await scene.enter("forge", Vector2(1000, 1000), false)


# --- the contests of the festivals --------------------------------------------------
func _contest_day(day: int, minute: int) -> void:
	before_world_village()
	TimeManager.from_dict({"day": day, "minute": minute})
	GameManager.character.level = 20


func _contest_at(scene: Node, id: String, page := "") -> void:
	var city: bool = scene.map_id() == "kingdom"
	var at := Festival.square_of(scene.map_id())
	scene.hud.close_dialogue()
	scene.player.position = at + Vector2(0, 1000)
	for i in 30:
		await scene.get_tree().physics_frame
	scene.player.position = at + Vector2(0, 100 if city else 70)
	scene.camera.reset_smoothing()
	for i in 20:
		await scene.get_tree().physics_frame
	scene.hud.close_dialogue()
	Engine.time_scale = 12.0
	for i in 420:
		await scene.get_tree().physics_frame
	Engine.time_scale = 1.0
	scene.hud.close_dialogue()
	if page == "rules":
		scene.hud.open_contest(id)
	elif page == "host":
		scene.player.position = scene.festival.host_place() + Vector2(0, 34)
	elif page == "result":
		scene.hud.show_contest_result(id, 99)
	elif page == "play":
		scene.hud.open_contest(id)
		scene.hud._contest.begin()
	else:
		Contests.begin(scene, id)


func before_world_c_rules() -> void:
	_contest_day(20, 13 * 60)


func world_c_rules(scene: Node) -> void:
	await _contest_at(scene, "flower", "rules")


func before_world_c_result() -> void:
	_contest_day(20, 13 * 60)


func world_c_result(scene: Node) -> void:
	await _contest_at(scene, "flower", "result")


func before_world_c_flower() -> void:
	_contest_day(20, 13 * 60)


func world_c_flower(scene: Node) -> void:
	await _contest_at(scene, "flower")
	var c: Contest = scene.contest
	c.wait = 0.1
	scene.player.position = c.lying[0].position + Vector2(-60, 20)
	scene.camera.reset_smoothing()


func before_world_c_harvest() -> void:
	_contest_day(80, 19 * 60 + 10)


func world_c_harvest(scene: Node) -> void:
	await _contest_at(scene, "harvest")
	scene.player.position = Festival.square_of("greenfield") + Vector2(-90, 60)


func before_world_k_c_ball() -> void:
	_contest_day(35, 13 * 60)


func world_k_c_ball(scene: Node) -> void:
	await _contest_at(scene, "ball", "play")


func before_world_k_c_crown() -> void:
	_contest_day(65, 20 * 60)


func world_k_c_crown(scene: Node) -> void:
	await _contest_at(scene, "crown", "play")


func before_world_k_c_apple() -> void:
	_contest_day(95, 13 * 60)


func world_k_c_apple(scene: Node) -> void:
	await _contest_at(scene, "apple", "play")


func before_world_k_c_lantern() -> void:
	_contest_day(125, 20 * 60)


func world_k_c_lantern(scene: Node) -> void:
	await _contest_at(scene, "lantern")
	scene.contest.wait = 0.1
	await scene.get_tree().create_timer(0.4).timeout
	for i in 3:
		scene.contest.poles[i].interact(scene)
	scene.contest.wind = 9.0


func before_world_c_book() -> void:
	_contest_day(20, 13 * 60)
	GameManager.character.contests = {"flower": {"best": 3}}
	AchievementManager.note("own:flower_wreath")


func world_c_book(scene: Node) -> void:
	scene.hud.toggle_character()


func before_world_c_host() -> void:
	_contest_day(20, 13 * 60)


func world_c_host(scene: Node) -> void:
	await _contest_at(scene, "flower", "host")


func before_world_k_c_play() -> void:
	_contest_day(95, 13 * 60)


## The apples in full swing.
func world_k_c_play(scene: Node) -> void:
	await _contest_at(scene, "apple", "play")
	var w: ContestWindow = scene.hud._contest
	w._wait = 0.05
	for i in 90:
		await scene.get_tree().process_frame
	for i in 5:
		w.stage.up[i] = {"red": i % 2 == 0, "age": 0.0, "stays": 9.0, "taken": false}


func before_world_k_c_rocket() -> void:
	_contest_day(65, 20 * 60)


func world_k_c_rocket(scene: Node) -> void:
	await _contest_at(scene, "crown", "play")
	var w: ContestWindow = scene.hud._contest
	w._wait = 0.05
	while not w.stage._flying or w.stage.at.distance_to(w.stage.ring) > 30.0:
		await scene.get_tree().process_frame
	w.stage.press()
	while not w.stage._flying or w.stage.at.distance_to(w.stage.ring) > 40.0:
		await scene.get_tree().process_frame
	w.stage.running = false


func before_world_c_king() -> void:
	_contest_day(80, 19 * 60 + 10)


func world_c_king(scene: Node) -> void:
	await _contest_at(scene, "harvest")
	scene.contest.wait = 1.0
	scene.player.position = Festival.square_of("greenfield") + Vector2(-90, 60)
	await scene.get_tree().create_timer(2.6).timeout


func before_world_c_none() -> void:
	_contest_day(20, 13 * 60)


func world_c_none(scene: Node) -> void:
	await _contest_at(scene, "flower")
	scene.contest.stop()
	scene.hud.show_contest_result("flower", 3)


func before_world_k_c_rules() -> void:
	_contest_day(125, 20 * 60)
	GameManager.character.contests = {"lantern": {"best": 2}}


func world_k_c_rules(scene: Node) -> void:
	await _contest_at(scene, "lantern", "rules")


func before_world_k_hired() -> void:
	before_world_k_board()
	GameManager.character.guild = {"with": {"garrick": 1.0, "liora": 0.7}, "rest": {}}


## The hero and two hired adventurers among monsters.
func world_k_hired(scene: Node) -> void:
	_kingdom(scene, Vector2(2500, 4215))
	await scene.get_tree().create_timer(3.5).timeout


func before_world_k_party() -> void:
	before_world_k_board()


## A party of the guild on its way through the city.
func world_k_party(scene: Node) -> void:
	_kingdom(scene, scene.door_at("guild") + Vector2(0, 60))
	var g: GuildLife = scene.guild
	g.parties.clear()
	g._party_of(["halla", "corvin", "torren"], "go", [scene.door_at("guild") + Vector2(-90, 40), scene.door_at("guild") + Vector2(400, 40)])
	await scene.get_tree().create_timer(1.5).timeout


func before_world_k_hiring() -> void:
	before_world_k_hired()


func world_k_hiring(scene: Node) -> void:
	await scene.enter("guild", scene.door_at("guild"), false)
	InventoryManager.gold = 3700
	scene.hud.open_hiring()
	scene.hud._hiring.selected = "torren"
	scene.hud._hiring.rebuild()


func before_world_k_elspeth() -> void:
	before_world_k_board()


## Elspeth at her table, talking.
func world_k_elspeth(scene: Node) -> void:
	await scene.enter("guild", scene.door_at("guild"), false)
	scene.player.position = scene.rooms.room("guild").position + Vector2(100, 256)
	await scene.get_tree().create_timer(1.0).timeout
	var elspeth: Npc = scene.get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.npc_id == "guild_quests")[0]
	elspeth.interact(scene)


func before_world_k_story() -> void:
	before_world_k_hired()


## A page of the story while two are hired: their portraits are put away.
func world_k_story(scene: Node) -> void:
	_kingdom(scene, Vector2(2500, 4215))
	await scene.get_tree().create_timer(2.0).timeout
	scene.hud.narrate("The Kingdom of Valedorn", [{"title": "Beyond the Watchtowers", "text": "The hills open, and there is more land than you have ever seen."}])
	await scene.get_tree().create_timer(1.0).timeout


func before_world_k_hiring_marks() -> void:
	before_world_k_board()
	GameManager.character.guild = {"with": {"liora": 0.8}, "rest": {"garrick": TimeManager.day * 1440 + 3000}}


## The recruiting page with somebody who rests and somebody who is out.
func world_k_hiring_marks(scene: Node) -> void:
	await scene.enter("guild", scene.door_at("guild"), false)
	scene.guild._party_of(["halla", "corvin"], "hunt", [scene.door_at("guild") + Vector2(400, 40)])
	scene.hud.open_hiring()


func before_world_k_faces() -> void:
	before_world_k_board()


## Everybody whom Codex's batch 10 gave a face, as the conversation window shows them.
func world_k_faces(scene: Node) -> void:
	scene.hud._root.visible = false
	var grid := GridContainer.new()
	grid.columns = 8
	scene.hud.add_child(grid)
	for id: String in ["guild_quests", "guild_hiring", "castle_cook", "home_noble", "market_baker", "market_fish", "market_flowers", "market_butcher", "market_toys", "city_scribe", "city_midwife", "fields_wife", "fields_miller_wife", "fields_watermiller", "fields_trader_woman", "ore_miner"]:
		var who: Citizen = scene.folk.filter(func(c: Citizen) -> bool: return c.npc_id == id)[0]
		var box := VBoxContainer.new()
		var found: Texture2D = Art.codex("portraits/%s.png" % who.portrait().id)
		box.add_child(GuildBoard._picture(found, 150))
		box.add_child(UIBuild.label(who.display_name()))
		grid.add_child(box)


func before_world_k_longest() -> void:
	_kingdom_story(80, [], ["k01_the_gates_of_valedorn", "k02_a_name_in_the_guild_book"])


## The board with the quest that has the most words.
func world_k_longest(scene: Node) -> void:
	await scene.enter("guild", scene.door_at("guild"), false)
	Contracts.renew()
	scene.hud.open_board()
	var most := ""
	for id: String in QuestManager.contracts:
		if most == "" or str(QuestManager.definition(StringName(id)).get("summary", "")).length() > str(QuestManager.definition(StringName(most)).get("summary", "")).length():
			most = id
	scene.hud._guild.rank = most.get_slice("_", 1).to_upper()
	scene.hud._guild.selected = StringName(most)
	scene.hud._guild.rebuild()


func before_world_locked_bag() -> void:
	before_world_bag()


func world_locked_bag(scene: Node) -> void:
	world_bag(scene)
	scene.hud._bag._pick(BagWindow.LOCK, "")


func before_world_pausemenu() -> void:
	before_world_village()


func world_pausemenu(scene: Node) -> void:
	scene.hud.toggle_menu()


func before_world_storypage() -> void:
	before_world_village()


func world_storypage(scene: Node) -> void:
	scene.hud.narrate("Prologue", [{"title": "Dawn over Ashbrook", "text": "Smoke curls from the chimney of the small cottage your family calls home."}, {"title": "x", "text": "x"}])


func before_world_talkpage() -> void:
	before_world_village()


func world_talkpage(scene: Node) -> void:
	for n: Node in scene.get_tree().get_nodes_in_group("interactable"):
		if n is Npc and n.npc_id == "elder":
			scene.hud.open_npc(n)
			return


func creation_words(scene: Node) -> void:
	var cell: Control = scene.find_children("*", "PanelContainer", true, false).filter(func(c: Control) -> bool: return c.tooltip_text.begins_with("Ward"))[0]
	for i in 3:
		var e := InputEventMouseMotion.new()
		e.position = cell.get_global_rect().get_center() + Vector2(i, 0)
		e.global_position = e.position
		Input.parse_input_event(e)
		if InputManager.touch:
			var c := InputEventMouseButton.new()
			c.button_index = MOUSE_BUTTON_LEFT
			c.pressed = i == 0
			c.position = e.position
			c.global_position = e.position
			Input.parse_input_event(c)


## What moves (StillLife), one place after the other.
func _still(scene: Node, at: Vector2, hour := 12) -> void:
	TimeManager.minute_of_day = hour * 60
	scene._light_up()
	_stand_at(scene, at)
	scene.camera.position = at
	scene.camera.reset_smoothing()
	scene.hud.visible = false


func before_world_l_mill() -> void:
	before_world_village()


func world_l_mill(scene: Node) -> void:
	_still(scene, Vector2(85.0, 120.5) * 32.0)


func before_world_l_camp() -> void:
	before_world_village()


func world_l_camp(scene: Node) -> void:
	_still(scene, Vector2(6048, 1080), 21)


func before_world_k_l_mill() -> void:
	before_world_k_west()


func world_k_l_mill(scene: Node) -> void:
	_still(scene, Vector2(3196, 2470))


func before_world_k_l_throne() -> void:
	before_world_k_west()


func world_k_l_throne(scene: Node) -> void:
	_still(scene, Vector2(5500, 380))


func before_world_k_l_crystals() -> void:
	before_world_k_west()


func world_k_l_crystals(scene: Node) -> void:
	_still(scene, Vector2(10985, 300))


func before_world_k_l_runes() -> void:
	before_world_k_west()


func world_k_l_runes(scene: Node) -> void:
	_still(scene, Vector2(6500, 8700), 21)


func before_world_k_l_totems() -> void:
	before_world_k_west()


func world_k_l_totems(scene: Node) -> void:
	_still(scene, Vector2(11070, 4960), 21)


func before_world_k_l_fire() -> void:
	before_world_k_west()


func world_k_l_fire(scene: Node) -> void:
	_still(scene, Vector2(10630, 4340), 21)


func before_world_k_l_stall() -> void:
	before_world_f_ball()


func world_k_l_stall(scene: Node) -> void:
	Festival.dress(scene, "ball")
	_still(scene, Vector2(5480, 4850))


func before_world_l_stall() -> void:
	_before_festival(780)


func world_l_stall(scene: Node) -> void:
	Festival.dress(scene, "harvest")
	_still(scene, Vector2(1980, 1960))
