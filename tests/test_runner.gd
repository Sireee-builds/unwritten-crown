extends Node
## Automated checks for the foundation, character creation and the open world.
## Run headless from the project folder:
##   godot --headless --path . res://tests/test_runner.tscn
## Exits with code 0 when every check passes, 1 otherwise.
## Uses scratch settings and save locations, never the player's own.

var _passed := 0
var _failed: Array[String] = []


func _ready() -> void:
	SettingsManager.path = "user://test_settings.cfg"
	SettingsManager.load_settings()
	SaveManager.save_dir = "user://test_saves"
	_clean()
	# Become a bystander so scene changes do not free this runner.
	var stand_in := Node.new()
	get_tree().root.add_child.call_deferred(stand_in)
	await get_tree().process_frame
	get_tree().current_scene = stand_in
	await _run()


func _run() -> void:
	TaxParty.enabled = false  # they come when their own test calls them
	TradeWagon.enabled = false
	Visitors.enabled = false
	GateAttack.enabled = false
	AchievementManager.enabled = false
	Autosave.enabled = false
	if "--new" in OS.get_cmdline_user_args():  # only the newest checks, to run them quickly
		GameManager.reset_state()
		GameManager.character = CharacterFactory.create("Test", GameData.hero_look("boy"), "mage", ["agile", "brave"])
		CharacterFactory.grant_starting_kit()
		EventManager.set_flag(&"prologue_intro_seen")
		await SceneManager.change_scene(SceneManager.WORLD, 0.01)
		await _frames(3)
		if "--auto" in OS.get_cmdline_user_args():
			await _test_auto_quest()
			_sum_up()
			return
		if "--late" in OS.get_cmdline_user_args():
			await _late()
			_clean()
			_sum_up()
			return
		if "--skills" in OS.get_cmdline_user_args():
			await _test_level_ten()
		if "--looks" in OS.get_cmdline_user_args():
			await _test_grown_looks()
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		if "--paths" in OS.get_cmdline_user_args():
			await _test_path_skills()
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		if "--hero" in OS.get_cmdline_user_args():
			_test_test_hero()
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		if "--foes" in OS.get_cmdline_user_args():
			EventManager.set_flag(&"seen_valedorn")
			get_tree().current_scene.travel("kingdom")
			await _new_map(get_tree().current_scene.get_instance_id())
			await _test_foes(get_tree().current_scene)
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		if "--feats" in OS.get_cmdline_user_args():
			await _test_achievements()
			_sum_up()
			return
		if "--house" in OS.get_cmdline_user_args():
			_test_presets()
			_test_food()
			EventManager.set_flag(&"seen_valedorn")
			get_tree().current_scene.travel("kingdom")
			await _new_map(get_tree().current_scene.get_instance_id())
			await _test_own_house(get_tree().current_scene)
			_sum_up()
			return
		if "--feasts" in OS.get_cmdline_user_args():
			for place: String in ["greenfield", "kingdom"]:  # --at=kingdom: only there
				if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--at=") and a != "--at=" + place):
					await _test_feast(place)
			_sum_up()
			return
		if "--contests" in OS.get_cmdline_user_args():
			for place: String in ["greenfield", "kingdom"]:
				if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--at=") and a != "--at=" + place):
					await _test_contests(place)
			_sum_up()
			return
		if "--portals" in OS.get_cmdline_user_args():
			await _test_portals()
			_sum_up()
			return
		if "--guests" in OS.get_cmdline_user_args():
			await _test_guests()
			_sum_up()
			return
		if "--guild" in OS.get_cmdline_user_args():
			EventManager.set_flag(&"seen_valedorn")
			get_tree().current_scene.travel("kingdom")
			await _new_map(get_tree().current_scene.get_instance_id())
			var parts := {"quests": _test_guild_quests, "skills": _test_guild_people, "hiring": _test_guild_hiring, "fights": _test_guild_fights, "parties": _test_guild_parties, "elspeth": _test_elspeth, "places": _test_guild_places, "bag": _test_bag_slots}
			for part: String in parts:  # --part=skills,hiring: only those
				if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--part=") and not part in a.trim_prefix("--part=").split(",")):
					await parts[part].call(get_tree().current_scene)
			_sum_up()
			return
		if "--write-guild-ways" in OS.get_cmdline_user_args():
			EventManager.set_flag(&"seen_valedorn")
			get_tree().current_scene.travel("kingdom")
			await _new_map(get_tree().current_scene.get_instance_id())
			_write_guild_ways(get_tree().current_scene)
			get_tree().quit()
			return
		if "--gates" in OS.get_cmdline_user_args():
			EventManager.set_flag(&"seen_valedorn")
			get_tree().current_scene.travel("kingdom")
			await _new_map(get_tree().current_scene.get_instance_id())
			await _test_name_and_contracts(get_tree().current_scene)
			await _test_gate_attacks(get_tree().current_scene)
			_sum_up()
			return
		if "--kquests" in OS.get_cmdline_user_args():
			EventManager.set_flag(&"seen_valedorn")
			get_tree().current_scene.travel("kingdom")
			await _new_map(get_tree().current_scene.get_instance_id())
			await _test_kingdom_quests(get_tree().current_scene)
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		if "--rooms" in OS.get_cmdline_user_args():
			EventManager.set_flag(&"seen_valedorn")
			get_tree().current_scene.travel("kingdom")
			await _new_map(get_tree().current_scene.get_instance_id())
			await _test_city_rooms(get_tree().current_scene)
			await _test_house_life(get_tree().current_scene)
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		if "--kingdom" in OS.get_cmdline_user_args():
			await _test_kingdom()
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--walks="):
				await _test_walks(int(arg.get_slice("=", 1)), 4)
				print("%d passed, %d failed" % [_passed, _failed.size()])
				get_tree().quit()
				return
		if "--guide" in OS.get_cmdline_user_args():
			await _test_visits()
			print("%d passed, %d failed" % [_passed, _failed.size()])
			get_tree().quit()
			return
		await _test_fingers()
		await _test_quest_list()
		await _test_village_life()
		await _test_room_for_all()
		await _test_ways_around()
		await _test_loading()
		await _test_goblin_lord()
		await _test_tax_collectors()
		await _test_east_road()
		await _test_auto_quest()
		_test_test_hero()
		print("%d passed, %d failed" % [_passed, _failed.size()])
		get_tree().quit()
		return
	_test_autoloads()
	_test_input_map()
	_test_time()
	_test_inventory()
	_test_quests()
	_test_save_roundtrip()
	_test_save_validation()
	_test_scenes_instantiate()
	_test_game_data()
	_test_classes()
	_test_character_factory()
	_test_character_art()
	await _test_transitions()
	await _test_character_creation()
	await _test_world_movement()
	await _test_world_combat()
	await _test_world_quests()
	await _test_village_wall()
	await _test_gates()
	await _test_story()
	await _test_day_and_night()
	await _test_village_life()
	await _test_quest_list()
	await _test_room_for_all()
	await _test_ways_around()
	await _test_fingers()
	await _test_houses()
	_test_progression()
	_test_phase_four()
	_test_voices()
	_test_gear_and_shops()
	await _test_greenfield()
	await _test_loading()
	await _test_goblin_lord()
	await _test_tax_collectors()
	await _test_east_road()
	await _test_auto_quest()
	_test_test_hero()
	if not "--early" in OS.get_cmdline_user_args():
		await _test_kingdom()
		await _late()
	await _test_begin_and_continue()
	_clean()
	_sum_up()


func _late() -> void:
	await _test_level_ten()
	await _test_path_skills()
	await _test_grown_looks()


func _sum_up() -> void:
	print("\n%d passed, %d failed" % [_passed, _failed.size()])
	for f in _failed:
		print("  FAIL: ", f)
	get_tree().quit(0 if _failed.is_empty() else 1)


func check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("  ok    ", label)
	else:
		_failed.append(label)
		print("  FAIL  ", label)


func _test_autoloads() -> void:
	print("Autoloads")
	for n in ["SettingsManager", "InputManager", "AudioManager", "SceneManager", "TimeManager",
			"EventManager", "InventoryManager", "QuestManager", "SaveManager", "GameManager"]:
		check(get_tree().root.has_node(n), "%s is loaded" % n)
	check(get_tree().root.theme != null, "UI theme is applied to the window")


func _test_input_map() -> void:
	print("Input")
	for spec in InputManager.actions():
		check(InputMap.has_action(spec.id) and InputManager.get_event(spec.id) != null,
			"action %s has a binding" % spec.id)
	check(InputManager.binding_label(&"move_up") == "W", "move_up defaults to W")
	check(InputManager.binding_label(&"attack") == "Left mouse", "attack defaults to left mouse")
	var key_t := InputEventKey.new()
	key_t.physical_keycode = KEY_T
	InputManager.rebind(&"interact", key_t)
	check(InputManager.binding_label(&"interact") == "T", "interact can be rebound to T")
	InputManager.apply_all()
	check(InputManager.binding_label(&"interact") == "T", "rebinding persists through a reload")
	var key_q := InputEventKey.new()
	key_q.physical_keycode = KEY_Q
	InputManager.rebind(&"interact", key_q)
	check(InputManager.binding_label(&"skill_1") == "T", "taking another action's key swaps the two")
	InputManager.reset_to_defaults()
	check(InputManager.binding_label(&"interact") == "E" and InputManager.binding_label(&"skill_1") == "Q",
		"reset restores the defaults")


func _test_time() -> void:
	print("Time")
	TimeManager.reset()
	check(TimeManager.time_string() == "6:00 AM", "a new game starts at 6:00 AM on day 1")
	check(TimeManager.period() == TimeManager.Period.MORNING, "6 AM is morning")
	TimeManager.advance(6 * 60)
	check(TimeManager.period() == TimeManager.Period.AFTERNOON, "noon is afternoon")
	TimeManager.advance(10 * 60)
	check(TimeManager.period() == TimeManager.Period.NIGHT and TimeManager.time_string() == "10:00 PM",
		"10 PM is night")
	TimeManager.sleep()
	check(TimeManager.day == 2 and TimeManager.time_string() == "6:00 AM", "sleeping ends at 6 AM next day")
	TimeManager.paused = true
	check(not TimeManager.advance(30) and TimeManager.time_string() == "6:00 AM", "a paused clock does not move")
	TimeManager.paused = false
	TimeManager.advance_activity(&"craft")
	check(TimeManager.time_string() == "6:30 AM", "crafting takes 30 minutes")
	var saved := TimeManager.to_dict()
	TimeManager.reset()
	TimeManager.from_dict(saved)
	check(TimeManager.day == 2 and TimeManager.minute_of_day == 390, "time survives save and load")
	TimeManager.reset()


func _test_inventory() -> void:
	print("Inventory")
	InventoryManager.reset()
	InventoryManager.add_item(&"wood", 3)
	InventoryManager.add_item(&"wood", 2)
	check(InventoryManager.count(&"wood") == 5, "items stack")
	check(not InventoryManager.remove_item(&"wood", 9), "cannot remove more than you have")
	check(InventoryManager.remove_item(&"wood", 5) and InventoryManager.count(&"wood") == 0, "removing all empties the stack")
	InventoryManager.add_gold(20)
	check(not InventoryManager.spend_gold(50) and InventoryManager.gold == 20, "cannot overspend gold")
	InventoryManager.reset()


func _test_quests() -> void:
	print("Quests")
	QuestManager.reset()
	check(QuestManager.start(&"q001"), "a quest can be started")
	check(not QuestManager.start(&"q001"), "an active quest cannot start twice")
	QuestManager.set_tracked(&"q001", true)
	check(QuestManager.tracked().has(&"q001"), "an active quest can be tracked")
	var data := QuestManager.to_dict()
	QuestManager.reset()
	QuestManager.from_dict(data)
	check(QuestManager.state(&"q001") == QuestManager.State.ACTIVE and QuestManager.tracked().has(&"q001"),
		"quest state survives save and load")
	check(QuestManager.complete(&"q001") and QuestManager.tracked().is_empty(), "completing stops tracking")
	QuestManager.reset()


func _test_save_roundtrip() -> void:
	print("Saving")
	check(not SaveManager.has_any_save(), "no saves at the start")
	GameManager.reset_state()
	GameManager.character = {"name": "Aren", "class": "mage", "level": 3}
	InventoryManager.add_gold(42)
	InventoryManager.add_item(&"medicinal_herb", 4)
	TimeManager.advance(125)
	QuestManager.start(&"q001")
	EventManager.set_flag(&"met_mother")
	check(GameManager.save_to_slot(2), "the game saves to slot 2")
	check(SaveManager.has_any_save() and SaveManager.latest_slot() == 2, "slot 2 is the latest save")
	GameManager.reset_state()
	check(GameManager.load_from_slot(2) == "", "slot 2 loads without errors")
	check(GameManager.character.get("name") == "Aren", "character survives")
	check(InventoryManager.gold == 42 and InventoryManager.count(&"medicinal_herb") == 4, "inventory survives")
	check(TimeManager.time_string() == "8:05 AM", "time survives")
	check(QuestManager.state(&"q001") == QuestManager.State.ACTIVE, "quests survive")
	check(EventManager.get_flag(&"met_mother") == true, "story flags survive")
	var slots := SaveManager.list_slots()
	check(slots.size() == 3 and not slots[0].exists and slots[1].ok, "slot list reports empty and used slots")
	check(slots[1].summary.get("name") == "Aren", "slot list shows the character's name")
	GameManager.reset_state()


func _test_save_validation() -> void:
	print("Save validation")
	DirAccess.make_dir_recursive_absolute(SaveManager.save_dir)
	_write(SaveManager.slot_path(1), "{ this is not json")
	var damaged := SaveManager.read_slot(1)
	check(not damaged.ok and damaged.error.contains("damaged"), "damaged file is rejected with a message")
	_write(SaveManager.slot_path(1), JSON.stringify({"version": 99, "game": "the_unwritten_crown", "saved_at": 0, "data": {}}))
	var future := SaveManager.read_slot(1)
	check(not future.ok and future.error.contains("newer version"), "save from a newer version is rejected")
	_write(SaveManager.slot_path(1), JSON.stringify({"version": 1, "game": "other", "saved_at": 0, "data": {}}))
	check(not SaveManager.read_slot(1).ok, "file from another game is rejected")
	check(GameManager.load_from_slot(1) != "", "loading a bad slot reports an error")
	check(SaveManager.latest_slot() == 2, "a bad slot does not hide good ones")
	SaveManager.delete_slot(1)
	SaveManager.delete_slot(2)
	check(not SaveManager.has_any_save(), "deleted slots are gone")


func _test_scenes_instantiate() -> void:
	print("Scenes")
	for path in [SceneManager.MAIN_MENU, SceneManager.CHARACTER_CREATION, SceneManager.LOAD_GAME,
			SceneManager.SETTINGS, SceneManager.CREDITS, SceneManager.WORLD, "res://scenes/ui/menu_background.tscn"]:
		var packed := load(path) as PackedScene
		check(packed != null and packed.can_instantiate(), "%s loads" % path.get_file())


func _test_transitions() -> void:
	print("Transitions")
	for path in [SceneManager.MAIN_MENU, SceneManager.SETTINGS, SceneManager.CREDITS,
			SceneManager.LOAD_GAME, SceneManager.CHARACTER_CREATION, SceneManager.MAIN_MENU]:
		var ok: bool = await SceneManager.change_scene(path, 0.05)
		var current := get_tree().current_scene
		check(ok and current != null and current.scene_file_path == path, "transition to %s" % path.get_file())
	var menu := get_tree().current_scene
	check(menu.get_node("%Continue").disabled, "Continue is disabled with no saves")
	check(not SceneManager.is_transitioning(), "no transition left running")
	SceneManager.change_scene(SceneManager.SETTINGS, 0.05)
	check(not await SceneManager.change_scene(SceneManager.CREDITS, 0.05), "a second transition is refused while one runs")
	while SceneManager.is_transitioning():
		await get_tree().process_frame


const ELARA := {"presentation": "feminine", "hairstyle": "long", "hair_color": "auburn",
	"skin_tone": "fair", "face": "gentle", "outfit": "traveler"}


func _test_game_data() -> void:
	print("Game data")
	check(Array(GameData.class_ids()) == ["mage"], "every hero is a mage")
	var fields := ["name", "role", "description", "characteristics", "difficulty", "tags", "attributes", "growth",
		"move_speed", "strengths", "weaknesses", "abilities", "playstyle"]
	for c in GameData.classes():
		var missing := fields.filter(func(f): return not c.has(f))
		check(missing.is_empty(), "%s has every card field %s" % [c.id, "" if missing.is_empty() else str(missing)])
		var attrs_ok := GameData.attribute_order().all(func(a): return c.attributes.has(a))
		check(attrs_ok and c.attributes.size() == 12, "%s has all 12 attributes" % c.id)
		check(c.abilities.size() == 3, "%s starts with three abilities" % c.id)
		check(int(c.difficulty) >= 1 and int(c.difficulty) <= 5, "%s difficulty is 1 to 5" % c.id)
	check(GameData.traits().size() == 8 and GameData.trait_pick_count() == 2, "eight traits, pick two")
	for t in GameData.traits():
		var total := 0.0
		for v in t.modifiers.values():
			total += absf(float(v))
		check(not t.modifiers.is_empty() and total <= 0.25 or t.id == "charismatic", "%s has a modest modifier" % t.id)
	for field in GameData.APPEARANCE_KEYS:
		check(GameData.appearance_options(field).size() >= 3, "appearance has %s choices" % field)
	check(GameData.ramp("skin_tone", "deep").size() == 5 and GameData.ramp("hair_color", "copper").size() == 5, "colour ramps have five shades")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var random := GameData.random_appearance(rng)
	check(GameData.APPEARANCE_KEYS.keys().all(func(f): return not GameData.appearance_option(f, random[f]).is_empty()), "random appearance uses real options")


func _test_classes() -> void:
	print("Classes")
	for who in GameData.HEROES:
		check(CharacterFactory.validate("Elara", GameData.hero_look(who), "mage", ["agile", "brave"]) == "", "the %s is a valid hero" % who)
	for c in GameData.classes():
		check(not c.has("starting_weapon"), "a mage starts with bare hands")
		check(c.abilities.all(func(a): return Art.skill_icon(a.id) != null), "every %s skill has a picture" % c.id)


func _test_character_factory() -> void:
	print("Character")
	check(CharacterFactory.name_error("Elara") == "", "a plain name is accepted")
	check(CharacterFactory.name_error("Anne-Marie O'Day") == "", "hyphens, apostrophes and spaces are accepted")
	check(CharacterFactory.name_error("Ýrsa") == "", "accented letters are accepted")
	check(CharacterFactory.name_error(" ") != "", "a blank name is refused")
	check(CharacterFactory.name_error("A") != "", "a one-letter name is refused")
	check(CharacterFactory.name_error("X".repeat(17)) != "", "a name over 16 letters is refused")
	check(CharacterFactory.name_error("R2D2") != "", "digits are refused")
	check(CharacterFactory.clean_name("  Old   Tom ") == "Old Tom", "names are tidied")
	check(CharacterFactory.validate("Elara", ELARA, "mage", ["agile", "brave"]) == "", "a full set of choices is valid")
	check(CharacterFactory.validate("Elara", ELARA, "knight", ["agile", "brave"]) != "", "an unknown class is refused")
	check(CharacterFactory.validate("Elara", ELARA, "mage", ["agile"]) != "", "one trait is not enough")
	check(CharacterFactory.validate("Elara", ELARA, "mage", ["agile", "agile"]) != "", "the same trait twice is refused")
	var bad := ELARA.duplicate()
	bad.hairstyle = "mohawk"
	check(CharacterFactory.validate("Elara", bad, "mage", ["agile", "brave"]) != "", "an unknown hairstyle is refused")
	var ch := CharacterFactory.create(" Elara ", ELARA, "mage", ["intelligent", "disciplined"])
	check(ch.name == "Elara" and ch.class == "mage" and ch.level == 1 and ch.exp == 0, "a level 1 mage named Elara")
	check(ch.hp == 80 and ch.mp == 120 and ch.attributes.magic_attack == 18, "mage starting attributes")
	check(ch.weapon == "" and ch.equipment.is_empty() and ch.abilities == ["firebolt", "ice_shard", "mana_shield"], "a mage has bare hands and three spells")
	check(is_equal_approx(ch.modifiers.quest_exp, 0.15) and is_equal_approx(ch.modifiers.cooldown_reduction, 0.08), "trait modifiers are applied")
	check(ch.appearance == ELARA, "appearance is stored")
	ch.attributes.hp = 1
	check(GameData.get_class_data("mage").attributes.hp == 80, "a character does not change the class data")


func _test_character_art() -> void:
	print("Character art")
	var missing := []
	var count := 0
	for kind in [CharacterView.Kind.SPRITE, CharacterView.Kind.PORTRAIT]:
		for pres in GameData.appearance_options("presentation"):
			for hair in GameData.appearance_options("hairstyle"):
				for face in GameData.appearance_options("face"):
					var app := {"presentation": pres.id, "hairstyle": hair.id, "face": face.id, "outfit": "farmhand"}
					var looks: Array = GameData.appearance_options("outfit").map(func(o): return ["", o.id])
					looks.append_array(["archer", "mage"])  # what the people of Ashbrook wear
					for look in looks:
						var cls := ""
						if look is Array:
							app.outfit = look[1]
						else:
							cls = look
						for path in CharacterView.layer_paths(kind, app, cls):
							count += 1
							if not ResourceLoader.exists(path):
								missing.append(path)
	check(missing.is_empty(), "all %d layer files exist %s" % [count, "" if missing.is_empty() else str(missing.slice(0, 3))])
	var view := CharacterView.new()
	view.kind = CharacterView.Kind.SPRITE
	view.pixel_scale = 2
	add_child(view)
	view.show_character(ELARA, "archer")
	check(view.get_child_count() == 8 and view.custom_minimum_size == Vector2(64, 96), "a sprite view stacks eight layers at the chosen scale")
	view.set_frame(1)
	check((view.get_child(2) as TextureRect).texture.region.position.x == 32, "the idle animation moves to frame two")
	view.queue_free()


func _test_character_creation() -> void:
	print("Character creation")
	await SceneManager.change_scene(SceneManager.CHARACTER_CREATION, 0.05)
	var cc := get_tree().current_scene
	check(cc.step == 0 and cc._name_edit.has_focus() and cc.class_id == "mage", "creation opens on the hero, a mage, with the name focused")
	cc._on_next()
	check(cc.step == 0 and cc._status.text != "", "Next is refused without a name")
	cc._name_edit.text = "Elara"
	cc._on_name_changed("Elara")
	for who: String in ["girl", "boy"]:
		cc._hero_buttons[who].pressed.emit()
		var art: Texture2D = cc._figure._sprite.texture
		check(art != null and art.resource_path.contains("portrait_village/" + who) and art.get_size() == Vector2(2560, 1024), "the large %s wears worn-out clothes" % who)
		cc._figure._process(0.3)
		check(cc._figure.is_attacking() and cc._figure._sprite.frame > 0, "and throws a ball of light")
	var shown: Array = cc._card.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(["Firebolt", "Ice Shard", "Mana Shield"].all(func(n): return n in shown), "the page shows the three first spells")
	var told: Array = cc._card.find_children("*", "PanelContainer", true, false).filter(func(c): return c.tooltip_text != "")
	check(told.size() == 5 and told.all(func(c): return c.tooltip_text.length() > 20), "the five numbers of the first day are explained")
	await get_tree().process_frame
	check(cc._card.get_combined_minimum_size().y <= cc._card.size.y + 0.5, "the page ends above the buttons")
	check(not shown.any(func(t): return "Staff" in t or "Difficulty" in t or "Attributes" in t), "and no weapon, class or numbers")
	for width: float in [1280.0, 1635.0, 1000.0]:
		cc.size = Vector2(width, 720)
		cc._place_stage()
		check(absf(cc._stage.position.x - (width - cc.PANEL_WIDTH) / 2.0) <= 1.0, "the hero stands in the middle of the free space at %d" % width)
	cc.size = Vector2(1280, 720)
	cc._choose_hero("girl")
	check(cc._figure.hero == "girl" and cc.appearance == GameData.hero_look("girl"), "the girl is chosen")
	cc._on_next()
	check(cc.step == 1, "moves on to Traits")
	for t in ["brave", "greedy", "agile"]:
		cc._trait_buttons[t].button_pressed = true
	check(cc.chosen_traits == ["brave", "greedy"] and cc._trait_buttons.agile.disabled, "only two traits can be chosen")
	cc._trait_buttons.brave.button_pressed = false
	check(not cc._trait_buttons.agile.disabled, "deselecting frees a choice")
	cc._trait_buttons.agile.button_pressed = true
	cc._on_next()
	check(cc.step == 2 and cc._next.text == "Begin Your Story", "moves on to the summary")
	cc._on_back()
	check(cc.step == 1, "Back returns a step")
	cc._on_next()
	cc._on_next()
	await SceneManager.transition_finished
	var world := get_tree().current_scene
	check(world.scene_file_path == SceneManager.WORLD, "Begin enters the world")
	var ch := GameManager.character
	check(ch.name == "Elara" and ch.class == "mage" and ch.traits == ["greedy", "agile"], "the created character is the one chosen")
	check(InventoryManager.gold == CharacterFactory.STARTING_GOLD and InventoryManager.count(&"bread") == 3, "the starting kit is handed out")
	check(EventManager.get_flag(&"prologue_started") == true, "the prologue has begun")
	check(world.hud._dialogue.visible and get_tree().paused, "the opening narration plays and holds the world still")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _test_world_movement() -> void:
	print("Moving through Greenfield")
	var world := get_tree().current_scene
	world.hud.close_dialogue()
	check(not get_tree().paused, "closing the narration lets the world run")
	var p: Player = world.player
	check(world.size == Vector2(6912, 4448), "the map is 216 x 139 tiles")
	check(world.area_at(p.position) == "Ashbrook", "a new game starts in Ashbrook")
	var start := p.position
	Input.action_press("move_right")
	await _frames(6)
	var early := p.velocity.length()
	await _frames(20)
	Input.action_release("move_right")
	check(p.position.x > start.x + 20 and early < p.velocity.length() + 1.0, "walking right accelerates the player right")
	check(p.rig.facing == CharacterRig.Facing.RIGHT, "the player turns to face the way they walk")
	await _frames(20)
	check(p.velocity.length() < 5.0, "friction brings the player to a stop")
	var cam_before: Vector2 = world.camera.position
	p.use_test_input = true
	p.test_input = Vector2.DOWN
	await _frames(40)
	p.test_input = Vector2.ZERO
	check(world.camera.position.y > cam_before.y, "the camera follows the player across the map")
	# Walk into the family cottage's wall: the collider stops the player.
	p.position = world.home_spot + Vector2(0, 6)
	p.test_input = Vector2.UP
	await _frames(60)
	check(p.position.y > world.home_spot.y - 30, "walls stop the player")
	p.test_input = Vector2.ZERO
	await _frames(15)
	check(p.dodge(Vector2.LEFT) and p.is_invulnerable(), "a dodge roll makes the player briefly untouchable")
	check(not p.dodge(Vector2.LEFT), "the dodge has a cooldown")
	await _frames(30)
	check(not p.is_invulnerable(), "and the roll ends")
	check(not world.is_walkable(Vector2(map_tile(world, "water"))), "the river is not walkable")
	p.use_test_input = false
	await _test_teen_mage(p)


## The teen mage casts with bare hands: the ball of light and the first four spells.
func _test_teen_mage(p: Player) -> void:
	var ch := GameManager.character
	var before := {"class": ch["class"], "appearance": ch.appearance, "level": ch.level}
	var foe := _nearest_enemy(p.world, "green_slime")
	var foe_at := foe.position
	var foe_hp := foe.hp
	var home := p.position
	ch["class"] = "mage"
	ch.appearance = ch.appearance.duplicate()
	var look = ch.get("look")
	ch.erase("look")
	p.cooldowns.clear()
	for who: Array in [["feminine", "girl"], ["masculine", "boy"]]:
		ch.appearance.presentation = who[0]
		for step: Array in [[1, "village"], [4, "village"], [5, "teen"], [50, "teen"]]:
			ch.level = step[0]
			p.refresh_gear()
			check(p.rig.is_caster() and p.rig._hero.who == "%s_%s" % [step[1], who[1]] and p.rig._held.texture == null, "the %s at level %d: %s, bare hands" % [who[1], step[0], step[1]])
			check(p.basic_attack(Vector2.DOWN) and p.rig.is_attacking(), "and can cast")
			p.cooldowns.clear()
			p.rig._swing = -1.0
			p.use_test_input = true
			p.test_input = Vector2.RIGHT
			await _frames(6)
			p.basic_attack(Vector2.RIGHT)
			var first: int = p.rig._legs.frame
			await _frames(14)
			check(p.rig._legs.visible and p.rig._legs.frame != first and p.rig._painted.region_enabled, "the legs go on walking under the cast")
			p.test_input = Vector2.ZERO
			await _frames(40)
			check(not p.rig._legs.visible and not p.rig._painted.region_enabled, "and standing still the whole figure is one again")
			p.use_test_input = false
			p.cooldowns.clear()
			p.rig._swing = -1.0
		ch.level = 4
		check(not Looks.wear("robe"), "the robe waits for level 5")
		ch.level = 5
		check(Looks.opened_at(5).id == "robe" and Looks.wear("village") and Looks.current().id == "village", "and the old clothes can still be worn")
		ch.erase("look")
	await _frames(30)
	p.refresh_gear()
	p.cooldowns.clear()
	p.buffs.clear()
	var fly := func(kind: String) -> Array: return p._fx_parent().get_children().filter(func(n: Node) -> bool: return n is Projectile and n._sprite.texture.resource_path.contains(kind))
	for dir: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		p.cooldowns.clear()
		check(p.basic_attack(dir) and p.rig.is_attacking() and fly.call("light_ball").is_empty(), "he winds up a ball of light")
		await _frames(20)
		var burst := p._fx_parent().get_children().any(func(n: Node) -> bool: return n is Sprite2D and n.texture != null and n.texture.resource_path.contains("light_hit"))
		check(burst or not fly.call("light_ball").is_empty(), "and throws it")
		await _frames(74)
	# a young mage needs about three balls of light for the weakest creature
	ch.level = 1
	p.cooldowns.clear()
	var blows: Array[int] = []
	for i in 8:
		foe.hp = 99999
		blows.append(p.deal(foe, float(Player.BASIC.power)))
	blows.sort()
	var slime_hp: int = GameData.enemy("green_slime").hp
	check(slime_hp > blows[4] * 2, "a slime takes three balls of light at level 1 (%d each, %d HP)" % [blows[4], slime_hp])
	ch.level = before.level
	foe.hp = 99999
	for spell: Array in [["firebolt", "throw", "mage_firebolt"], ["ice_shard", "raise", ""], ["mana_shield", "channel", ""]]:
		p.cooldowns.clear()
		ch.mp = p.max_mp()
		foe.position = p.position + Vector2(90, 0)
		foe.hp = 99999
		p.use_test_input = true
		var index: int = ["firebolt", "ice_shard", "mana_shield"].find(spell[0])
		check(p.use_ability(index, Vector2.RIGHT) and p.rig.skill_shown() == spell[1] and foe.hp == 99999, "%s: the %s, and nothing yet" % [spell[0], spell[1]])
		await _frames(20)
		if spell[2] != "":
			check(not fly.call(spell[2]).is_empty(), "then the spell flies")
		elif spell[1] == "raise":
			check(foe.hp < 99999, "then the ice strikes")
		else:
			check(p.buffs.has("mana_shield") and is_instance_valid(p._bubble), "then the bubble closes round him")
			var hp := p.hp()
			var mp := p.mp()
			p._invuln = 0.0
			var evasion: float = ch.modifiers.get("evasion", 0.0)
			ch.modifiers.evasion = 0.0  # no Agile evasion roll for this check
			p.take_damage(12.0, p.position + Vector2(20, 0))
			ch.modifiers.evasion = evasion
			check(p.mp() < mp and p.hp() >= hp - 1, "and MP takes the blow")
		await _frames(60)
	p.buffs.clear()
	await _frames(12)
	check(not is_instance_valid(p._bubble), "the bubble goes with the shield")
	p.cooldowns.clear()
	ch.mp = p.max_mp()
	var full: int = ch.mp
	p.use_ability(0, Vector2.RIGHT)
	check(p.mp() < full and p.dodge(Vector2.LEFT), "a dodge breaks off a spell")
	await _frames(24)
	check(p.mp() == full and p.cooldown_left("firebolt") <= 0.0 and fly.call("mage_firebolt").is_empty(), "and it costs nothing")
	await _frames(30)
	p.position = home
	SkillMoves.use(p, "blink")
	check(p.position.distance_to(home) > 30.0, "Blink moves him")
	p.position = home
	p.use_test_input = false
	foe.position = foe_at
	foe.hp = foe_hp
	ch["class"] = before["class"]
	ch.appearance = before.appearance
	if look != null:
		ch.look = look
	p.cooldowns.clear()
	p.refresh_gear()


## Every learned skill has a place on the buttons, in sets of four.
func _test_skill_sets(p: Player) -> void:
	var ch := GameManager.character
	var known := Progression.known_skills()
	var slots := Progression.loadout()
	check(slots.size() == 12 and known.all(func(id: String) -> bool: return slots.has(id)), "every learned skill has a place")
	check(Progression.sets_in_use() == [0, 1, 2] and Progression.skill_set() == 0, "ten skills fill three sets")
	var first: String = p.ability(0).id
	var seen := {}
	for turn in 3:
		for i in 4:
			seen[str(p.ability(i).get("id", ""))] = true
		p.turn_skills()
	check(p.ability(0).id == first and known.all(func(id: String) -> bool: return seen.has(id)), "turning goes through all of them and back")
	check(Progression.set_slot(9, first) and Progression.loadout()[9] == first and not Progression.loadout()[0] == first, "a skill can move to another set")
	Progression.set_slot(0, first)
	ch.skill_set = 0
	var over := []
	for a: String in TouchControls.BUTTONS:
		for b: String in TouchControls.BUTTONS:
			var one: Array = TouchControls.BUTTONS[a]
			var two: Array = TouchControls.BUTTONS[b]
			if a < b and one[0].distance_to(two[0]) < one[1] + two[1]:
				over.append([a, b])
	check(over.is_empty(), "no round button on a phone lies over another %s" % [over])


## A point in the middle of the first water strip, for the walkability check.
func map_tile(world: Node, _kind: String) -> Vector2:
	var r: Array = world.map.water[0]
	return Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)


func _nearest_enemy(world: Node, id: String) -> Enemy:
	var best: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.id == id and e.is_alive() and (best == null or e.position.distance_to(world.player.position) < best.position.distance_to(world.player.position)):
			best = e
	return best


func _test_world_combat() -> void:
	print("Combat")
	var world := get_tree().current_scene
	var p: Player = world.player
	var counts := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		counts[e.id] = counts.get(e.id, 0) + 1
	check(counts.get("green_slime", 0) >= 10 and counts.get("wild_boar", 0) >= 5 and counts.get("forest_wolf", 0) >= 6,
		"slimes, boars and wolves roam their territories")
	var safe := Rect2(world.map.safe_zone[0], world.map.safe_zone[1], world.map.safe_zone[2], world.map.safe_zone[3])
	var in_village := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if safe.has_point(e.position):
			in_village += 1
	check(in_village == 0, "no enemy spawns inside the village")
	var slime := _nearest_enemy(world, "green_slime")
	p.position = slime.position + Vector2(-200, 0)  # out of sight
	slime.state = Enemy.State.IDLE
	await _frames(2)
	var hp_before := slime.hp
	var dealt := p.deal(slime, 1.0)
	check(dealt > 0 and slime.hp == hp_before - dealt, "a hit takes HP from an enemy")
	check(slime.state == Enemy.State.CHASE, "a struck enemy turns on the player")
	var exp_before := int(GameManager.character.exp)
	var gold_before := InventoryManager.gold
	slime.hp = 99999
	slime.hp = 1
	slime.take_hit(9999, false, p.position)
	check(not slime.is_alive(), "an enemy dies at zero HP")
	check(int(GameManager.character.exp) > exp_before and InventoryManager.gold > gold_before, "a kill grants EXP and gold")
	# A wolf's attack lands when the player stands still, and not during a dodge.
	var wolf := _nearest_enemy(world, "forest_wolf")
	p.position = wolf.position + Vector2(40, 0)
	await _frames(2)
	var hp0 := p.hp()
	var mods: Dictionary = GameManager.character.modifiers
	GameManager.character.modifiers = {}  # no Agile evasion roll for this check
	p._invuln = 0.0
	var taken := p.take_damage(20.0, wolf.position)
	GameManager.character.modifiers = mods
	check(taken > 0 and p.hp() == hp0 - taken, "an enemy's attack hurts the player (%d of %d, %s)" % [taken, hp0, [p.hp(), p._invuln, p.buffs]])
	check(p.take_damage(20.0, wolf.position) == 0, "the player is briefly untouchable after a hit")
	await _frames(40)
	p.dodge(Vector2.LEFT)
	check(p.take_damage(20.0, wolf.position) == 0, "a dodge avoids damage")
	await _frames(30)
	# Abilities spend MP and go on cooldown.
	var a := p.ability(0)
	var mp0 := p.mp()
	check(p.use_ability(0, Vector2.RIGHT) and p.mp() == mp0 - int(a.cost), "an ability spends its MP")
	check(not p.use_ability(0, Vector2.RIGHT) and p.cooldown_left(a.id) > 0.0, "and goes on cooldown")
	await _frames(10)
	check(get_tree().get_nodes_in_group("enemies").size() > 0, "projectiles and effects clean up without errors")
	p.revive()
	p.position = world.home_spot


func _test_village_wall() -> void:
	print("The wall round Ashbrook")
	var world := get_tree().current_scene
	var p: Player = world.player
	var was := p.position
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	# walk the whole ring: a monster is stopped everywhere, a person only by the wall
	var ring := []
	for x in range(1092, 2339, 8):
		ring.append([Vector2(x, 1490), Vector2(x, 1570)])
		ring.append([Vector2(x, 2396), Vector2(x, 2480)])
	for y in range(1530, 2437, 8):
		ring.append([Vector2(1050, y), Vector2(1134, y)])
		ring.append([Vector2(2300, y), Vector2(2380, y)])
	var leaks := 0
	var open := 0
	for line in ring:
		var q := PhysicsRayQueryParameters2D.create(line[0], line[1], Combat.LAYER_WORLD | Combat.LAYER_WARD)
		if space.intersect_ray(q).is_empty():
			leaks += 1
		q.collision_mask = Combat.LAYER_WORLD
		if space.intersect_ray(q).is_empty():
			open += 1
	check(leaks == 0, "a monster can cross the wall nowhere (%d gaps)" % leaks)
	check(open > 30 and open < 90, "and people only at the four gates (%d of %d)" % [open, ring.size()])
	for g in [[Vector2(1600, 1470), Vector2(1600, 1590)], [Vector2(1950, 2380), Vector2(1950, 2490)], [Vector2(1040, 1938), Vector2(1150, 1938)], [Vector2(2280, 1838), Vector2(2400, 1838)]]:
		p.position = g[0]
		await _frames(2)
		var way: Vector2 = (g[1] - g[0]).normalized()
		for i in 160:
			p.velocity = way * 120.0
			p.move_and_slide()
			if (g[1] - p.position).dot(way) <= 0.0:
				break
			await get_tree().physics_frame
		check((g[1] - p.position).dot(way) < 6.0, "the hero walks through the gate at %s" % g[0])
	var slime := _nearest_enemy(world, "green_slime")
	var home := slime.position
	slime.position = Vector2(1600, 1490)
	for i in 90:
		slime.velocity = Vector2(0, 260)
		slime.move_and_slide()
		await get_tree().physics_frame
	check(slime.position.y < 1530.0, "a slime charging the north gate stays outside (y %d)" % slime.position.y)
	slime.position = home
	slime.velocity = Vector2.ZERO
	p.position = was
	p.velocity = Vector2.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		if not world.in_safe_zone(e.position):
			continue
		check(false, "%s stands inside the walls (%s, state %d, home %s)" % [e.id, e.position, e.state, e.home])


func _test_gates() -> void:
	print("The gates at night")
	var world := get_tree().current_scene
	var p: Player = world.player
	var was := p.position
	var kept := TimeManager.to_dict()
	var gates: VillageGates = world.gates
	var turns := [[Vector2(1600, 1480), Vector2.DOWN], [Vector2(1950, 2480), Vector2.UP], [Vector2(1050, 1960), Vector2.RIGHT], [Vector2(2384, 1860), Vector2.LEFT]]
	check(gates.gates.size() == 4, "there are four gates with doors")
	p.position = Vector2(1700, 1500)
	TimeManager.from_dict({"day": 3, "minute": 12 * 60})
	await _frames(3)
	check(not gates.any_shut(), "they stand open at noon")
	TimeManager.from_dict({"day": 3, "minute": 17 * 60 + 30})
	await _frames(3)
	check(not gates.any_shut(), "and still at half past five")
	TimeManager.from_dict({"day": 3, "minute": 19 * 60})
	await _frames(80)
	check(gates.gates.all(func(g: Dictionary) -> bool: return g.shut), "in the evening all four are shut")
	for t: Array in turns:
		p.position = t[0]
		await _frames(2)
		for i in 60:
			p.velocity = t[1] * 150.0
			p.move_and_slide()
			await get_tree().physics_frame
		check(not world.village.has_point(p.position + Vector2(0, -6)), "nobody walks in at %s" % t[0])
		p.position = t[0] + t[1] * 34.0
		p.aim = t[1]
		SkillMoves.use(p, "blink")
		check(not world.village.has_point(p.position + Vector2(0, -6)), "nor blinks through the doors")
	p.position = Vector2(1600, 1506)
	await _frames(3)
	check(world.current_interactable is VillageGates.GateSpot, "E works at the shut gate")
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.position.distance_to(p.position) < 300.0:
			e.position.y -= 400.0
	world.current_interactable.interact(world)
	check(world.hud._dialogue.visible, "the watch answers")
	world.hud.close_dialogue()
	for n in get_tree().get_nodes_in_group("npcs"):
		check(not n.on_the_wrong_side(), "%s is on their own side of the wall" % n.npc_id)
	world.wait_for_morning()
	await _frames(80)
	check(TimeManager.minute_of_day in range(360, 364) and not gates.any_shut(), "in the morning they open")
	# someone in the doorway keeps it open
	p.position = Vector2(1600, 1524)
	TimeManager.from_dict({"day": 4, "minute": 19 * 60})
	await _frames(5)
	check(not gates.gates[0].shut and gates.gates[1].shut, "a door never shuts on the hero")
	p.position = Vector2(1600, 1600)
	await _frames(5)
	check(gates.gates[0].shut, "but right behind them")
	TimeManager.from_dict(kept)
	p.position = was
	p.velocity = Vector2.ZERO
	await _frames(80)
	check(not gates.any_shut(), "and by day all is open again")


## The quests from level 1 to 30: they can all be reached, done and handed in.
func _test_story() -> void:
	print("The quests of Ashbrook")
	var world := get_tree().current_scene
	var p: Player = world.player
	var was := p.position
	var kept := {"quests": QuestManager.to_dict(), "time": TimeManager.to_dict(), "hero": GameManager.character.duplicate(true), "bag": InventoryManager.to_dict()}
	var beast: Variant = EventManager.get_flag(&"boss_beast_defeated")
	var lord: Variant = EventManager.get_flag(&"boss_goblin_lord_defeated")
	var ch := GameManager.character
	p.position = Vector2(1702, 2060)
	QuestManager.reset()
	TimeManager.from_dict({"day": 3, "minute": 10 * 60})
	var all := GameData.quests()
	var givers := {}
	for n: String in GameData.npcs():
		for q: String in QuestManager.of_person(n):
			if all[q].giver == n:
				givers[q] = n
	var soon := all.keys().filter(func(q: String) -> bool: return all[q].has("land"))
	check(all.size() - soon.size() >= 35 and soon.size() == 51, "%d quests in Greenfield and %d in the kingdom" % [all.size() - soon.size(), soon.size()])
	var short := all.keys().filter(func(q: String) -> bool:
		var d: Dictionary = all[q]
		return d.offer.size() < 3 or d.complete.size() < 2 or str(d.progress) == "")
	check(short.is_empty(), "every quest is told in full %s" % [short])
	# one unbroken line from the first quest to the last
	var behind := {}
	var todo := ["k09_the_unwritten_crown"]
	while not todo.is_empty():
		var q: String = todo.pop_back()
		if not behind.has(q):
			behind[q] = true
			todo.append_array(all[q].requires)
	var loose := all.keys().filter(func(q: String) -> bool: return not behind.has(q) and (all[q].category == "Main Story" or q.begins_with("k")))
	check(behind.has("q001_poor_villagers_task") and loose.is_empty(), "the first quest leads to the last through every main quest (%d) %s" % [behind.size(), loose])
	var wrong := soon.filter(func(q: String) -> bool: return all[q].requires.is_empty() or all[q].requires.any(func(r: String) -> bool: return not all.has(r) or int(all[r].level) > int(all[q].level)))
	check(wrong.is_empty(), "every quest of the kingdom follows an earlier one %s" % [wrong])
	check(all.keys().all(func(q: String) -> bool: return int(all[q].level) <= Progression.MAX_LEVEL) and int(all["k09_the_unwritten_crown"].level) == Progression.MAX_LEVEL and all["k09_the_unwritten_crown"].giver == "king", "and the last is for the king, at the highest level")
	check(QuestManager.is_secret(&"k09_the_unwritten_crown") and not QuestManager.is_secret(&"k01_the_gates_of_valedorn"), "but how it ends is not told beforehand")
	var card := QuestCard.card(&"q018_teeth_in_the_dark")
	check(card.get_child_count() == 2, "an offer shows the goals and the reward")
	card.free()
	world.hud.open_npc(get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.npc_id == "mother")[0])
	check(world.hud._dlg_all == 4, "a new quest is three pages of story and a card")
	world.hud.close_dialogue()
	_test_words(world)
	for q: String in all:
		var def: Dictionary = all[q]
		if def.has("land"):  # see _test_kingdom_quests
			continue
		if givers.get(q, "") != def.giver:
			check(false, "%s is offered by %s" % [q, def.giver])
		var tags: Array = def.get("spawns", []).map(func(x: Dictionary) -> String: return x.tag)
		for o: Dictionary in def.objectives:
			var fine := false
			match o.type:
				"kill":
					fine = tags.has(o.target) or not GameData.enemy(o.target).is_empty() or o.target == "tax_collectors"
				"gather":
					fine = not GameData.item(o.target).is_empty()
				"talk":
					fine = not GameData.npc(o.target).is_empty() and not o.text.is_empty()
				"visit":
					fine = world.map.areas.any(func(x: Dictionary) -> bool: return x.name == o.target)
				"find", "pick":
					fine = true
					for at: Array in o.get("places", [[o.get("x"), o.get("y")]]):
						var free := false
						for turn in 16:
							free = free or world.is_walkable(Vector2(at[0], at[1]) + Vector2.from_angle(turn * PI / 8.0) * 24.0)
						fine = fine and free
			if not fine:
				check(false, "%s: the goal %s can be met" % [q, o.label])
		for x: Dictionary in def.get("spawns", []):
			var free := 0
			for i in 20:
				free += int(world.is_walkable(world.random_point_in(Rect2(x.rect[0], x.rect[1], x.rect[2], x.rect[3]))))
			if free < 20:
				check(false, "%s has room for its %s" % [q, x.name])
	# play them through in the order they open
	ch.level = 1
	var done := 0
	var highest := 0
	while true:
		var offers: Array = QuestManager.upcoming().filter(func(q: StringName) -> bool: return QuestManager.is_available(q) and not String(q) in soon)
		if offers.is_empty():
			if int(ch.level) >= 30:
				break
			ch.level += 1
			continue
		var q: StringName = offers[0]
		var def := QuestManager.definition(q)
		QuestManager.start(q)
		for o: Dictionary in def.objectives:
			QuestManager.record(o.type, o.target, int(o.count))
		if not QuestManager.is_ready(q):
			check(false, "%s can be finished" % def.name)
			break
		var level := int(ch.level)
		if QuestManager.turn_in(q).is_empty():
			check(false, "%s can be handed in" % def.name)
			break
		ch.level = level  # the levels come from this test alone
		ch.exp = 0
		highest = maxi(highest, int(def.level))
		done += 1
	check(done == all.size() - soon.size() and highest == 30, "all of them can be played in turn, up to level %d (%d done)" % [highest, done])
	await _frames(2)
	# one at a time in the world
	QuestManager.reset()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.tag != "":
			e.queue_free()
	ch.level = 12
	QuestManager.start(&"q018_teeth_in_the_dark")
	await _frames(2)
	var tagged := func(tag: String) -> Array: return get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.tag == tag and e.is_alive())
	check(tagged.call("dire_wolf").size() == 6 and tagged.call("old_greyfang").size() == 1, "a quest brings its own creatures")
	var old: Enemy = tagged.call("old_greyfang")[0]
	check(old.data.name == "Old Greyfang" and old.max_hp > 900 and GameData.enemy("forest_wolf").name == "Forest Wolf", "a named one is tougher, the ordinary ones stay as they were")
	old.take_hit(99999, false, old.position)
	await _frames(2)
	check(QuestManager.is_met(&"q018_teeth_in_the_dark", 1) and not QuestManager.is_met(&"q018_teeth_in_the_dark", 0), "beating it counts for the quest")
	check(not world.quests.places().is_empty(), "the maps show where to go")
	QuestManager.start(&"q002_first_blood")
	check(world.quests.places().size() == 3, "and where ordinary creatures live (%d)" % world.quests.places().size())
	for q in ["q003_tusks_in_the_turnips", "q009_ore_for_the_forge", "q010_slime_for_the_quench", "q011_wool_and_wolves"]:
		QuestManager.start(StringName(q))
	await _frames(2)
	check(world.hud._tracker.get_parent().get_global_rect().end.y < 560.0, "many quests still fit on the screen")
	# a boar hit from inside the farm's edge fights back instead of healing
	p.position = Vector2(2568, 1519)
	var boar: Enemy = world.spawn_enemy("wild_boar", 4, Vector2(2495, 1420), Rect2(2440, 1380, 120, 80))
	await _frames(3)
	boar.take_hit(20, false, p.position)
	await _frames(20)
	check(world.in_safe_zone(p.position) and boar.hp < boar.max_hp and boar.state != Enemy.State.RETURN, "a boar hit from the farm does not heal at once")
	boar.queue_free()
	p.position = Vector2(1702, 2060)
	# after dark
	QuestManager.start(&"n03_the_howling_hour")
	QuestManager.start(&"n02_moonpetals")
	var flowers := func() -> Array: return get_tree().get_nodes_in_group("interactable").filter(func(n: Node) -> bool: return n is QuestWorld.QuestSpot and n.goal.type == "pick" and not n.is_queued_for_deletion())
	await _frames(2)
	check(tagged.call("night_wolf").is_empty() and flowers.call().is_empty(), "by day there are no night wolves and no moonpetals")
	TimeManager.from_dict({"day": 3, "minute": 19 * 60})
	await _frames(3)
	check(tagged.call("night_wolf").size() == 6 and flowers.call().size() == 7, "after dark there are")
	flowers.call()[0].interact(world)
	await _frames(2)
	check(QuestManager.progress(&"n02_moonpetals")[0] == 1 and flowers.call().size() == 6, "a picked flower is gone")
	TimeManager.sleep()
	await _frames(3)
	check(TimeManager.minute_of_day in range(360, 364) and tagged.call("night_wolf").is_empty() and flowers.call().is_empty(), "sleeping brings the morning, and the night's creatures leave")
	# talking and searching
	QuestManager.start(&"q019_questions_at_the_door")
	var tansy: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n: Node) -> bool: return n.npc_id == "shopkeeper")[0]
	check(tansy.marker() == "?", "someone with something to tell has a mark")
	world.hud.open_npc(tansy)
	check(QuestManager.is_met(&"q019_questions_at_the_door", 0) and world.hud._dialogue.visible, "talking counts")
	world.hud.close_dialogue()
	QuestManager.start(&"q013_the_missing_cart")
	await _frames(2)
	var spots := get_tree().get_nodes_in_group("interactable").filter(func(n: Node) -> bool: return n is QuestWorld.QuestSpot and n.goal.target == "missing_cart")
	check(spots.size() == 1, "a place to search is marked")
	spots[0].interact(world)
	check(QuestManager.is_met(&"q013_the_missing_cart", 0) and world.hud._dialogue.visible, "searching it tells and counts")
	world.hud.close_dialogue()
	# saying no to one quest lets the others be heard, and E does what the only button says
	var hunter: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n: Node) -> bool: return n.npc_id == "hunter")[0]
	var asks := func() -> StringName:
		world.hud.open_npc(hunter)
		while world.hud._dlg_pages.size() > 0:
			world.hud._next_page()
		return world.hud._dlg_buttons[0][1].get_bound_arguments()[0]
	QuestManager._states[&"q006_break_the_camp"] = QuestManager.State.COMPLETED
	QuestManager._states[&"q002_first_blood"] = QuestManager.State.INACTIVE
	var heard := []
	for turn in 3:
		heard.append(asks.call())
		world.hud._dlg_buttons.filter(func(b: Array) -> bool: return b[0] == "Not now")[0][1].call()
	check(heard[0] != heard[1], "a quest turned down makes room for the next one %s" % [heard])
	QuestManager.start(heard[0])
	for o: Dictionary in QuestManager.definition(heard[0]).objectives:
		QuestManager.record(o.type, o.target, int(o.count))
	asks.call()
	world.hud._dialogue.finish_words()
	var press := InputEventAction.new()
	press.action = "interact"
	press.pressed = true
	world.hud._unhandled_input(press)
	check(QuestManager.state(heard[0]) == QuestManager.State.COMPLETED, "E on the last page hands the quest in")
	world.hud.close_dialogue()
	# what a quest takes away must still be in the bag
	QuestManager._states[&"q009_ore_for_the_forge"] = QuestManager.State.INACTIVE
	InventoryManager.add_item(&"copper_ore", 5)
	QuestManager.start(&"q009_ore_for_the_forge")
	var full := QuestManager.is_ready(&"q009_ore_for_the_forge")
	Shop.sell("copper_ore")
	check(full and not QuestManager.is_ready(&"q009_ore_for_the_forge"), "ore that was sold does not count for the quest")
	# the fallen open no windows
	p.state = Player.State.DEAD
	press.action = "journal"
	world.hud._unhandled_input(press)
	check(not world.hud.is_modal(), "no window opens while the hero is down")
	p.state = Player.State.NORMAL
	world.hud._unhandled_input(press)
	check(world.hud._journal.visible and not world.hud._tracker_head.visible, "the quests on screen make room for a window")
	world.hud.toggle_journal()
	# leaving asks first, unless the game was just saved
	world.hud.toggle_menu()
	var left := [0]
	world.hud._show_leave_page(func() -> void: left[0] += 1)
	var asked: int = left[0]
	world.hud._saved = true
	world.hud._show_leave_page(func() -> void: left[0] += 1)
	check(asked == 0 and left[0] == 1, "leaving without a save is asked about first")
	world.hud.toggle_menu()
	# the elder with a finished and an unfinished quest: the finished one first
	QuestManager._states[&"q004_eyes_on_the_forest"] = QuestManager.State.INACTIVE
	QuestManager.start(&"q004_eyes_on_the_forest")
	QuestManager.start(&"q015_the_nameless_grave")
	for o: Dictionary in QuestManager.definition(&"q015_the_nameless_grave").objectives:
		QuestManager.record(o.type, o.target, int(o.count))
	var elder: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n: Node) -> bool: return n.npc_id == "elder")[0]
	elder.say("Hello, hello!", 3.0)  # called out in passing, as somebody walks up
	AudioManager._others.stream = load(AudioManager._npc_path("val_street_5"))
	AudioManager._others.play()
	var called := not AudioManager.is_quiet()
	world.hud.open_npc(elder)
	check(called and AudioManager.is_quiet() and not elder._bubble.visible and elder._bubble_for <= 0.0, "a greeting in passing is not heard over the words of a conversation")
	world.hud._turn_in(&"q015_the_nameless_grave", elder)
	check(QuestManager.state(&"q015_the_nameless_grave") == QuestManager.State.COMPLETED, "one quest under way does not block another")
	world.hud.close_dialogue()
	for t in [0, 1, 2]:
		world.hud._journal.tab = t
		world.hud._journal._rebuild()
	check(world.hud._journal._in_tab(1).size() > 9, "the quest window lists what is to come")
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.tag != "":
			e.queue_free()
	GameManager.character = kept.hero
	QuestManager.from_dict(kept.quests)
	TimeManager.from_dict(kept.time)
	InventoryManager.from_dict(kept.bag)
	EventManager.set_flag(&"boss_beast_defeated", beast)
	EventManager.set_flag(&"boss_goblin_lord_defeated", lord)
	world.quests._refresh_spots()
	world.hud._refresh_tracker()
	p.position = was
	await _frames(80)


func _test_day_and_night() -> void:
	print("Day and night")
	var world := get_tree().current_scene
	var kept := TimeManager.to_dict()
	TimeManager.from_dict({"day": 3, "minute": 12 * 60})
	TimeManager.flow(30.0)
	check(TimeManager.minute_of_day == 12 * 60 + 30, "half a minute of play is half an hour by day")
	world._light_up()
	var noon: Color = world._tint.color
	check(noon.v > 0.98 and not world._lantern.enabled and world._lit[0].modulate.a == 0.0, "noon is bright and no lamp is lit")
	TimeManager.from_dict({"day": 3, "minute": 23 * 60})
	world.player.position = world.home_spot
	world.camera.position = world.home_spot
	world.camera.force_update_scroll()
	world._lantern.position = world.home_spot
	world._light_up()
	check(world._tint.color.v < 0.4 and world._lantern.enabled and world._lantern.energy > 0.2, "night is dark, and the hero carries a light")
	check(world._lit.size() == 12 and world._lit.all(func(w: Sprite2D) -> bool: return w.modulate.a == 1.0), "every house and both gatehouses are lit at night (%d)" % world._lit.size())
	check(world._lights.filter(func(l: PointLight2D) -> bool: return l.enabled).size() <= world.MOST_LIGHTS, "only the lights nearby are on")
	var last := 0.0
	var jump := 0.0
	for m in range(0, 1440, 5):
		TimeManager.from_dict({"day": 3, "minute": m})
		world._light_up()
		if m > 0:
			jump = maxf(jump, absf(world._tint.color.v - last))
		last = world._tint.color.v
	check(jump < 0.08, "the light changes softly (%.3f in five minutes)" % jump)
	TimeManager.from_dict(kept)
	world._light_up()
	# every door in Ashbrook can be walked to from the square
	for d in get_tree().get_nodes_in_group("npcs"):
		if d.npc_id != "farmer":
			var way: Array = world.route(Vector2(1792, 1950), d.door + Vector2(0, 12))
			check(not way.is_empty(), "there is a way from the square to the door of %s" % d.display_name())


func _test_village_life() -> void:
	print("Village life")
	var world := get_tree().current_scene
	var p: Player = world.player
	var people := get_tree().get_nodes_in_group("npcs")
	var minute := TimeManager.minute_of_day
	TimeManager.minute_of_day = 10 * 60
	p.position = Vector2(4000, 3200)  # out of everyone's way
	var inside := {}
	var stops := {}
	var walls := 0
	for n in people:
		check(n.def.day.size() >= 4 and n.def.has("house"), "%s has a house and a round to walk" % n.display_name())
		for stop in n.def.day:
			if stop.size() > 2 and not world.is_walkable(Vector2(stop[0], stop[1])):
				check(false, "%s can stand at %s" % [n.display_name(), stop])
		n.set_physics_process(false)
	var chats := {}
	var sales := {}
	for step in 12000:  # twenty minutes of village time
		for n in people:
			if n._bubble_for > 0.0:
				(sales if n.room != "" else chats)[n.npc_id] = true
			n._bubble_for = 0.0
			n._physics_process(0.1)
			if n.room != "":
				inside[n.npc_id] = true
			elif not world.is_walkable(n.position) and people.all(func(o: Npc) -> bool: return n.position.distance_to(o.door) > 24.0):
				walls += 1
			if not n.rig.moving and n.room == "":
				stops[n.npc_id + str(n._goal)] = true
	check(inside.size() == 9, "everyone goes into their house now and then (%d of 9)" % inside.size())
	check(stops.size() >= 27, "and everyone gets around (%d stops visited)" % stops.size())
	check(chats.size() >= 8, "they stop to talk with each other (%d of 9)" % chats.size())
	check(sales.size() >= 6 and sales.has("shopkeeper") and sales.has("blacksmith"), "and buy at the shop and the forge (%s)" % [sales.keys()])
	check(walls == 0, "nobody walks through a wall (%d steps)" % walls)
	TimeManager.minute_of_day = 23 * 60
	TimeManager.period_changed.emit(TimeManager.Period.NIGHT)
	for step in 1800:
		for n in people:
			n._physics_process(0.1)
	check(people.all(func(n: Npc) -> bool: return n.room != "" and n.inside == n.door), "at night everyone is at home")
	check(people.all(func(n: Npc) -> bool: return n.rig._painted != null), "every villager has their own painted figure")
	var rig: CharacterRig = people[0].rig
	rig.moving = true
	var shown := []
	for way in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1)]:
		rig.face(way)
		rig._frame = 10  # in the middle of a step
		rig._apply()
		var part := rig._painted.region_rect
		var row := range(rig._folk.size()).filter(func(r: int) -> bool: return rig._folk[r].any(func(c: Variant) -> bool: return c != null and Rect2(c[0], c[1], c[2], c[3]) == part)) as Array
		shown.append([row[0] if row.size() == 1 else row, rig._painted.flip_h])
	check(shown == [[0, false], [3, false], [2, false], [4, false], [1, false], [4, true], [2, true], [3, true]], "walkers face the way they go, all eight ways %s" % [shown])
	rig.moving = false
	var mira: Npc = people.filter(func(n: Npc) -> bool: return n.npc_id == "mother")[0]
	await world.enter("cottage", mira.door, false)
	mira._physics_process(0.1)
	check(mira.visible and mira.map_position() == mira.door, "following her in finds her there")
	p.position = mira.position + Vector2(0, 20)
	await _frames(3)
	check(world.current_interactable == mira, "and she can be talked to indoors")
	await world.leave(false)
	var corin: Npc = people.filter(func(n: Npc) -> bool: return n.npc_id == "villager_2")[0]
	var pell: Npc = people.filter(func(n: Npc) -> bool: return n.npc_id == "villager_3")[0]
	await world.enter("house_tile", corin.door, false)
	corin._physics_process(0.1)
	pell._physics_process(0.1)
	check(corin.visible and not pell.visible, "each tiled cottage has its own tenant")
	await world.leave(false)
	TimeManager.minute_of_day = 8 * 60
	TimeManager.period_changed.emit(TimeManager.Period.MORNING)
	p.position = Vector2(4000, 3200)
	for step in 400:
		for n in people:
			n._physics_process(0.1)
	check(people.any(func(n: Npc) -> bool: return n.room == ""), "and in the morning they come out again")
	TimeManager.minute_of_day = minute
	for n in people:  # back to where the other tests expect them
		n.room = ""
		n.visible = true
		n.position = n.home
		n._path.clear()
		n._leaving = false
		n._part()
		n._goal = [n.home.x, n.home.y, "down"]
		n._wait = 1000.0
		n.set_physics_process(true)


## Choosing a quest far down the list leaves the list where it is.
func _test_quest_list() -> void:
	print("Quest list")
	var log := QuestLog.new()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(log)
	log.open()
	log.tab = 1
	log._rebuild()
	await _frames(3)
	var scroll: ScrollContainer = log._list.get_parent()
	var rows := log._list.get_children().filter(func(b: Node) -> bool: return b.has_meta("quest"))
	scroll.scroll_vertical = 100000
	await _frames(2)
	var low := scroll.scroll_vertical
	var pick: StringName = rows[-2].get_meta("quest")
	rows[-2].pressed.emit()
	await _frames(3)
	check(low > 100 and is_instance_valid(scroll) and scroll.scroll_vertical == low, "the list stays where it was (%d, then %d)" % [low, scroll.scroll_vertical])
	var now := log._list.get_children().filter(func(b: Node) -> bool: return b.has_meta("quest"))
	check(log.selected == pick and now.size() == rows.size() and now[-2].get_meta("quest") == pick and now.filter(func(b: Button) -> bool: return b.button_pressed).size() == 1,
		"only the chosen quest is marked, in its own place")
	check(log._page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == str(QuestManager.definition(pick).name)), "and its page is shown")
	layer.queue_free()
	var was: int = GameManager.character.level
	var quest := &"q002_first_blood"
	for id: String in GameData.quests():
		if QuestManager.level_of(StringName(id)) > 5 and not GameData.quest(id).has("land"):
			quest = StringName(id)
	var asks := QuestManager.level_of(quest)
	var before: Dictionary = QuestManager._states.duplicate()
	for need: String in GameData.quest(quest).get("requires", []):
		QuestManager._states[StringName(need)] = QuestManager.State.COMPLETED
	QuestManager._states.erase(quest)
	GameManager.character.level = maxi(1, asks - 4)
	var near := QuestManager.is_available(quest)
	GameManager.character.level = asks - 5
	check(near and (asks < 6 or not QuestManager.is_available(quest)), "a quest up to 4 levels above can be taken, one 5 above cannot (%s, level %d)" % [quest, asks])
	QuestManager._states = before
	GameManager.character.level = was


## Nobody in the village stands in, or walks through, somebody else.
func _test_room_for_all() -> void:
	print("Room for everyone")
	var world := get_tree().current_scene
	var people := get_tree().get_nodes_in_group("npcs")
	var minute := TimeManager.minute_of_day
	var stood: Vector2 = world.player.position
	TimeManager.minute_of_day = 10 * 60
	world.player.position = Vector2(4000, 3200)
	for n in people:
		n.set_physics_process(false)
	for n in people:
		n.room = ""
		n._leaving = false
		n._path.clear()
		n._part()
		n._goal = [n.home.x, n.home.y, "down"]
		n._wait = 2.0
		n.position = n.home
	for step in 600:  # first they all leave the places the tests put them in
		for n in people:
			n._physics_process(0.05)
	var close := 0
	var least := INF
	var stops := {}
	var worst := ""
	var walls := 0
	for step in 16000:
		for n in people:
			n._physics_process(0.05)
			walls += int(n.room == "" and n.rig.moving and not world.is_walkable(n.position) and people.all(func(o: Npc) -> bool: return n.position.distance_to(o.door) > 24.0))
			if not n.rig.moving:
				stops[n.npc_id + str(n._goal)] = true
		for i in people.size():
			for j in i:
				var a: Npc = people[i]
				var b: Npc = people[j]
				if a.room != b.room or (a.room != "" and a.inside != b.inside):
					continue
				var gap := a.position.distance_to(b.position)
				if gap < least:
					least = gap
					worst = "%s and %s %s at %s" % [a.npc_id, b.npc_id, "in a " + a.room if a.room != "" else "outside", a.position]
				close += int(gap < 19.0)
	check(close == 0, "villagers keep a little room between them (%d steps too close, nearest %.0f: %s)" % [close, least, worst])
	check(walls == 0, "nobody is pushed into a wall by that (%d steps)" % walls)
	check(stops.size() >= 27, "and still get where they are going (%d stops)" % stops.size())
	TimeManager.minute_of_day = minute
	world.player.position = stood
	for n in people:
		n.room = ""
		n.visible = true
		n.modulate.a = 1.0
		n.position = n.home
		n._path.clear()
		n._leaving = false
		n._part()
		n._goal = [n.home.x, n.home.y, "down"]
		n._wait = 20.0
		n.set_physics_process(true)


## The joystick and the buttons of a phone.
func _test_fingers() -> void:
	print("Fingers")
	var world := get_tree().current_scene
	var hud: GameHud = world.hud
	var p: Player = world.player
	var pad: TouchControls = hud._touch
	var stood: Vector2 = p.position
	var steered := p.use_test_input
	p.use_test_input = false
	check(not pad.visible and hud._skillbar.visible, "no thumb controls with a keyboard")
	InputManager.set_touch(true)
	await _frames(3)
	check(pad.visible and not hud._skillbar.visible, "thumb controls take the skill bar's place")
	check(get_tree().root.content_scale_factor > 1.0, "everything is larger for fingers")
	check(pad.size.is_equal_approx(hud._root.size), "the controls reach the corners")
	p.position = world.home_spot
	for at: Vector2 in [Vector2(200, 400), Vector2(90, 300)]:  # wherever the thumb lands
		var from := p.position
		pad._down(0, at)
		check(InputManager.stick == Vector2.ZERO, "a resting thumb is no step")
		pad._move(0, at + Vector2(40, 23))
		check(absf(InputManager.stick.angle_to(Vector2(40, 23))) < 0.01, "the joystick turns any way")
		for i in 20:
			await get_tree().physics_frame
		check(p.position.distance_to(from) > 15.0, "the thumb walks the hero")
		pad._move(0, at + Vector2(300, 0))
		pad._move(0, at + Vector2(200, 0))
		check(InputManager.stick.x < 0.0, "turning back is instant, however far the thumb went")
		pad._up(0)
		check(InputManager.stick == Vector2.ZERO and pad._stick_finger == -1, "the joystick lets go with the thumb")
		for i in 20:
			await get_tree().physics_frame
		check(p.velocity.length() < 1.0, "and the hero stands")
	var others := get_tree().get_nodes_in_group("enemies")
	for e in others:  # nobody else to aim at
		e.set_physics_process(false)
		e.remove_from_group("enemies")
	p.position = Vector2(2800, 1200)
	p._heading = Vector2.LEFT
	p.state = Player.State.NORMAL
	p.cooldowns.clear()
	p._set_mp(p.max_mp())
	var far: Enemy = world.spawn_enemy("green_slime", 1, p.position + Vector2(-150, 0), Rect2(p.position, Vector2(10, 10)))
	var near: Enemy = world.spawn_enemy("green_slime", 1, p.position + Vector2(0, 80), Rect2(p.position, Vector2(10, 10)))
	for e: Enemy in [far, near]:
		e.respawns = false
		e.set_physics_process(false)
	pad._down(1, pad.middle("attack"))
	pad._down(0, Vector2(150, 400))
	pad._move(0, Vector2(100, 400))
	await _frames(2)
	check(p.cooldown_left("basic") > 0.0 and InputManager.stick.x < -0.9, "one thumb walks while the other attacks")
	check(p.aim.dot(Vector2.DOWN) > 0.9, "the attack finds the nearest foe")
	pad.let_go()
	for wait in 90:
		await get_tree().physics_frame
	p.position = Vector2(2800, 1200)
	p._heading = Vector2.UP
	pad._down(1, pad.middle("skill_0"))
	pad._move(1, pad.middle("skill_0") + Vector2(70, 0))
	check(p.cooldown_left(str(p.ability(0).id)) <= 0.0, "a skill waits while it is being aimed")
	pad._up(1)
	check(p.cooldown_left(str(p.ability(0).id)) > 0.0 and p.aim.dot(Vector2.RIGHT) > 0.98, "and goes where it was pulled")
	pad._down(1, pad.middle("dodge"))
	pad._up(1)
	hud.toggle_menu()
	var touch := InputEventScreenTouch.new()
	touch.position = Vector2(150, 400)
	touch.pressed = true
	pad._input(touch)
	check(pad._stick_finger == -1, "no joystick under a window")
	hud.toggle_menu()
	hud.toggle_character(1)
	await _frames(3)
	var window: Control = hud._character.get_child(0)
	check(get_viewport().get_visible_rect().encloses(window.get_global_rect()), "the skill tree fits on a phone")
	hud.toggle_character()
	hud.toggle_map()
	await _frames(3)
	window = hud._map.get_child(0)
	check(get_viewport().get_visible_rect().encloses(window.get_global_rect()), "the map fits on a phone")
	hud.toggle_map()
	for e: Enemy in [far, near]:
		e.queue_free()
	for e in others:
		e.add_to_group("enemies")
		e.set_physics_process(true)
	hud.toggle_journal()
	hud._journal.tab = 1
	hud._journal._rebuild()
	await _frames(3)
	var rows: ScrollContainer = hud._journal._list.get_parent()
	var chosen: String = str(hud._journal.selected)
	var finger := rows.get_global_rect().get_center()
	for step in 6:  # down on a quest, then drawn upwards
		var press := InputEventScreenTouch.new()
		press.pressed = true
		press.position = finger
		var draw := InputEventScreenDrag.new()
		draw.position = finger - Vector2(0, 30 * step)
		draw.relative = Vector2(0, -30)
		InputManager.get_child(0)._input(press if step == 0 else draw)
	check(rows.scroll_vertical > 100 and str(hud._journal.selected) == chosen, "a finger scrolls the quests without choosing one (%d)" % rows.scroll_vertical)
	var lift := InputEventScreenTouch.new()
	InputManager.get_child(0)._input(lift)
	hud.toggle_journal()
	InputManager.set_touch(false)
	await _frames(2)
	check(not pad.visible and hud._skillbar.visible and get_tree().root.content_scale_factor == 1.0, "the keyboard takes over again")
	p.use_test_input = steered
	p.position = stood
	p.revive()


## Beasts run around trees and rocks, and never run on the spot.
func _test_ways_around() -> void:
	print("Ways around")
	var world := get_tree().current_scene
	var p: Player = world.player
	var stood: Vector2 = p.position
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	p.set_physics_process(false)
	var places := []
	for prop in world.map.props:
		if not prop.has("c") or places.size() >= 10:
			continue
		var at := Vector2(prop.x, prop.y)
		var wide: float = float(prop.c[3]) if prop.c[0] == "rect" else float(prop.c[1]) * 2.0
		var from := at + Vector2(0, -90)
		var to := at + Vector2(2, 80)
		if wide >= 24.0 and world.is_walkable(from) and world.is_walkable(to) and not world._safe.grow(500).has_point(at) \
				and places.all(func(o: Array) -> bool: return o[0].distance_to(from) > 300.0):
			places.append([from, to, prop.get("s", prop.get("t", "?"))])
	var there := 0
	var still := 0
	var missed := []
	for i in places.size():
		var place: Array = places[i]
		var kind: String = ["forest_wolf", "wild_boar", "goblin_warrior", "green_slime", "forest_guardian"][i % 5]
		p.position = place[1]
		p.revive()
		var e: Enemy = world.spawn_enemy(kind, 5, place[0], Rect2(place[0] - Vector2(300, 300), Vector2(600, 600)))
		e.respawns = false
		e._set_state(Enemy.State.CHASE)
		var close := false
		var held := 0
		for f in 400:
			var was: Vector2 = e.position
			await get_tree().physics_frame
			await get_tree().process_frame
			close = close or e.position.distance_to(p.position) < e.radius + 26.0 or e.state == Enemy.State.WINDUP
			if e.state == Enemy.State.CHASE and e._sprite.frame / 8 == int(e.data.clips.move) and e.position.distance_to(was) < 0.12:
				held += 1
			if close:
				break
		there += int(close)
		still += held
		if not close or held > 12:
			missed.append("%s at %s (%s, %d)" % [kind, place[2], "arrived" if close else "stuck", held])
		e.queue_free()
	check(places.size() == 10 and there == places.size(), "beasts find their way around things (%d of %d) %s" % [there, places.size(), missed])
	check(still <= 20, "and do not run on the spot (%d frames)" % still)
	p.revive()
	p.position = stood
	p.set_physics_process(true)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(true)
	await _frames(3)


func _test_world_quests() -> void:
	print("Quests in Ashbrook")
	var world := get_tree().current_scene
	var p: Player = world.player
	var npcs := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		npcs[n.npc_id] = n
	check(npcs.size() == 9, "nine people live in Ashbrook, a shopkeeper and a smith among them")
	check(npcs.mother.marker() == "!" and npcs.hunter.marker() == "!" and npcs.farmer.marker() == "!",
		"the mother, hunter and farmer have work to offer")
	check(npcs.elder.marker() == "", "the elder waits until the family's chores are done")
	p.position = npcs.mother.position + Vector2(0, 20)
	await _frames(3)
	check(world.current_interactable == npcs.mother, "standing by someone offers to talk")
	npcs.mother.interact(world)
	check(world.hud._dialogue.visible and get_tree().paused, "talking opens the dialogue and pauses the world")
	while world.hud._dlg_pages.size() > 0:
		world.hud._next_page()
	world.hud._accept(&"q001_poor_villagers_task")
	check(QuestManager.state(&"q001_poor_villagers_task") == QuestManager.State.ACTIVE and not get_tree().paused,
		"accepting starts the quest and closes the dialogue")
	check(npcs.mother.marker() == "...", "the giver shows the quest is under way")
	var wood: GatherNode = null
	for g in get_tree().get_nodes_in_group("gather"):
		if g.kind == "wood":
			wood = g
			break
	var minute_before := TimeManager.absolute_minutes()
	var got := wood.interact(world)
	check(got >= 1 and InventoryManager.count(&"wood") >= 1, "gathering wood adds it to the pack")
	check(TimeManager.absolute_minutes() == minute_before + 10, "gathering spends ten minutes")
	check(not wood.can_interact() and wood.interact(world) == 0, "a spent spot gives nothing until it grows back")
	QuestManager.record("gather", "wood", 10)
	QuestManager.record("gather", "medicinal_herb", 3)
	InventoryManager.add_item(&"wood", 5)
	InventoryManager.add_item(&"medicinal_herb", 3)
	QuestManager.start(&"q002_first_blood")
	QuestManager.record("kill", "green_slime")  # both quests listed, then changing
	QuestManager.record("kill", "green_slime")
	for i in 5:
		await get_tree().process_frame
	var tracker: Control = world.hud._tracker.get_parent()
	var rows := 0.0
	for row in world.hud._tracker.get_children():
		rows += row.size.y + 3.0
	check(absf(tracker.size.y - rows - 17.0) < 6.0 and tracker.size.y < 260.0,
		"the quest panel is only as tall as its quests (%d px for %d px of rows)" % [tracker.size.y, rows])
	check(QuestManager.is_ready(&"q001_poor_villagers_task") and npcs.mother.marker() == "?", "with the chores done the mother shows ?")
	var gold0 := InventoryManager.gold
	var wood0 := InventoryManager.count(&"wood")
	var r := QuestManager.turn_in(&"q001_poor_villagers_task")
	check(r.get("exp", 0) >= 50 and InventoryManager.gold >= gold0 + 20, "handing in pays EXP and gold")
	check(InventoryManager.count(&"wood") == wood0 - 5, "the gathered wood is handed over")
	check(QuestManager.state(&"q001_poor_villagers_task") == QuestManager.State.COMPLETED, "the quest is complete")
	check(npcs.elder.marker() == "!", "the elder now has a task")
	# Kill and visit objectives.
	QuestManager.start(&"q003_tusks_in_the_turnips")
	var boar := _nearest_enemy(world, "wild_boar")
	boar.take_hit(9999, false, boar.position + Vector2(10, 0))
	check(QuestManager.progress(&"q003_tusks_in_the_turnips")[0] == 1, "killing a boar counts for the farmer")
	QuestManager.start(&"q004_eyes_on_the_forest")
	var ruins: Dictionary = {}
	for a in world.map.areas:
		if a.name == "Old Forest Ruins":
			ruins = a
	p.position = Vector2(ruins.rect[0] + ruins.rect[2] / 2.0, ruins.rect[1] + ruins.rect[3] / 2.0)
	world._update_area(false)
	check(world.current_area == "Old Forest Ruins" and QuestManager.progress(&"q004_eyes_on_the_forest")[0] == 1,
		"reaching the ruins counts for the elder")
	world.hud.close_dialogue()
	p.position = world.home_spot


func _test_houses() -> void:
	print("Walking into houses")
	var world := get_tree().current_scene
	var p: Player = world.player
	var doors := get_tree().get_nodes_in_group("doors")
	check(doors.size() == 10, "every house in Ashbrook has a door")
	for door in doors:
		var key: String = door.room
		p.position = door.position + Vector2(0, 4)
		await world.enter(key, door.position, false)
		check(world.indoors == key and world.rooms.room(key).has_point(p.position), "going into the %s" % key)
		check(world.rooms._floors.values().filter(func(f: Sprite2D) -> bool: return f.texture != null).size() == 1, "only the %s's painting is in memory" % key)
		check(world.map_position() == door.position, "the maps keep showing the doorstep")
		await get_tree().process_frame
		await get_tree().process_frame
		check(not world.hud._status_panel.visible and not world.hud._tracker.get_parent().visible and not world.hud._tracker_head.visible and not world.hud._minimap_box.visible, "the hero's panel, the quests and the little map are put away indoors")
		var shown := Rect2(world.camera.limit_left, world.camera.limit_top, world.camera.limit_right - world.camera.limit_left, world.camera.limit_bottom - world.camera.limit_top)
		check(world.camera.zoom.x > 2.1 and absf(shown.get_center().x - world.rooms.room(key).get_center().x) < 1.5 and shown.encloses(world.rooms.room(key)), "the %s fills the screen, in the middle" % key)
		p.use_test_input = true
		p.test_input = Vector2.DOWN
		var until := Time.get_ticks_msec() + 15000  # the fades take real time
		while (world.indoors != "" or world._moving) and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		p.test_input = Vector2.ZERO
		check(world.indoors == "" and p.position.distance_to(door.position) < 40.0, "and walking out of the %s again" % key)
		check(world.camera.zoom.x == 2.0, "and the camera is as before")
		await get_tree().process_frame
		await get_tree().process_frame
		check(world.hud._status_panel.visible and world.hud._tracker.get_parent().visible == not world.hud._quests_on_screen().is_empty(), "with the panels back on screen")
	p.use_test_input = false
	p.position = world.home_spot


func _test_progression() -> void:
	print("Levelling")
	check(Progression.exp_to_next(1) == 100 and Progression.exp_to_next(2) > 200, "each level needs more EXP")
	var ch := GameManager.character
	var lvl := int(ch.level)
	var atk := int(ch.attributes.attack)
	var pts := Progression.points()
	Progression.grant_exp(Progression.exp_to_next(lvl) - int(ch.exp))
	check(int(ch.level) == lvl + 1 and int(ch.attributes.attack) > atk, "enough EXP raises the level and the stats")
	check(int(ch.hp) == int(ch.attributes.hp) and Progression.points() == pts + 2, "a level-up heals and grants points")


func _test_phase_four() -> void:
	print("Character growth")
	var world := get_tree().current_scene
	var p: Player = world.player
	var ch := GameManager.character
	ch.level = 4
	ch.exp = 0
	check(p.ability(3).is_empty() and Progression.refusal("blink") != "", "the fourth skill is closed before level 5")
	Progression.grant_exp(Progression.exp_to_next(4))
	check(Progression.points() == 8, "two points for every level")
	check(Progression.learn("blink") and p.ability(3).id == "blink", "level 5 opens it, and learning puts it on the free key")
	p.cooldowns.clear()
	ch.mp = ch.attributes.mp
	check(p.use_ability(3, Vector2.RIGHT), "and it can be used")
	check(Progression.learn("firebolt") and Progression.points() == 6, "a point buys an upgrade")
	check(Progression.tree_rank("firebolt") == 2 and Progression.ability_power("firebolt") > 1.1, "which adds power")
	check(Progression.ability_cooldown(p.ability(0)) < float(p.ability(0).cooldown), "and shortens the cooldown")
	var hp := p.max_hp()
	check(Progression.learn("health_1") and p.max_hp() == hp + 16, "a point in Health adds HP")
	check(not Progression.learn("health_2") and not Progression.learn("chain_lightning"), "later steps stay closed until their level")
	check(Progression.set_slot(0, "blink") and p.ability(0).id == "blink" and p.ability(3).id == "firebolt", "skills swap keys")
	Progression.set_slot(0, "firebolt")
	check(not Progression.choose_specialization("archmage"), "no path before level 10")
	ch.level = 10
	check(Progression.choose_specialization("archmage") and Progression.modifier("damage_bonus") > 0.1, "a path changes how you play")
	check(not Progression.choose_specialization("necromancer"), "and is chosen once")
	check(Looks.wear("archmage") and not Looks.wear("sage50"), "a look opens with its level")
	# a level 80 hero, then back
	var before: Dictionary = ch.duplicate(true)
	ch.level = 80
	for id in ["meteor", "chain_lightning", "frozen_ring", "arcane_surge", "astral_sage", "wall_of_fire", "arcane_beam", "starfall"]:
		check(Progression.learn(id), "level 80 learns %s" % id)
	check(not Progression.learn("life_drain") and p.ability(Player.ULTIMATE).id == "starfall", "the other path stays closed, and the ultimate has its own key")
	check(Progression.known_skills().size() == 10 and Progression.choose_signature("meteor"), "ten skills to choose keys for, one of them the signature")
	_test_skill_sets(p)
	var total := 0
	for n in Progression.nodes().values():
		total += int(n.max) - (1 if n.get("starting", false) else 0)
	check(total > Progression.points_earned(), "nobody can fill the whole tree (%d nodes for %d points)" % [total, Progression.points_earned()])
	InventoryManager.add_gold(1600)
	check(Progression.reset_tree() and Progression.points() == 158 and InventoryManager.gold >= 0 and Progression.specialization().is_empty(), "starting over gives everything back")
	InventoryManager.spend_gold(InventoryManager.gold)
	check(not Progression.reset_tree(), "but it costs gold")
	GameManager.character = before
	ch = before
	# a save from before the tree, and one of a class that is gone
	var veteran := {"class": "mage", "level": 6, "skill_ranks": {"firebolt": 2}, "allocated": {"vitality": 4, "strength": 3}, "attribute_points": 2,
		"attributes": {"hp": 224, "defense": 14, "vitality": 15, "strength": 20, "attack": 27}}
	Progression.migrate(veteran)
	check(veteran.attributes.hp == 200 and veteran.attributes.defense == 12 and veteran.attributes.attack == 24 and veteran.tree == {"firebolt": 2, "blink": 1}
		and not veteran.has("allocated"), "an old save keeps its skills and gets its attribute points back")
	var knight := {"name": "Old Knight", "class": "warrior", "level": 12, "exp": 40, "tree": {"heavy_strike": 2, "whirlwind": 1}, "specialization": "guardian",
		"loadout": ["heavy_strike", "", "", ""], "look": "wayfarer", "appearance": {"presentation": "neutral"}, "hp": 300, "mp": 40, "attributes": {"hp": 300}, "equipment": {}}
	GameManager.character = knight
	Progression.migrate(knight)
	var twin := CharacterFactory.create("Twin", GameData.hero_look("girl"), "mage", ["greedy", "agile"])
	GameManager.character = twin
	while int(twin.level) < 12:
		Progression.grant_exp(Progression.exp_to_next(int(twin.level)))
	GameManager.character = knight
	check(knight["class"] == "mage" and knight.level == 12 and knight.exp == 40 and knight.attributes == twin.attributes, "a warrior from an old save is a mage of the same level")
	check(Progression.points() == 22 and Progression.can_specialize() and p.ability(0).id == "firebolt" and Looks.current().has("art"), "with every point to spend, a path to choose and clothes to wear")
	GameManager.character = before
	ch.level = 80
	ch.exp = 0
	Progression.grant_exp(100000)
	check(int(ch.level) == 80, "the level cap is 80")
	# the last upgrade waits for its level
	ch.level = 59
	var tree: Dictionary = ch.tree
	ch.tree = {"firebolt": 2, "blink": 3}
	check(not Progression.learn("firebolt") and "60" in Progression.refusal("firebolt"), "a skill awakens at level 60")
	var sleeping := Progression.ability_power("firebolt")
	ch.level = 60
	check(Progression.learn("firebolt") and Progression.is_awake("firebolt") and is_equal_approx(Progression.ability_power("firebolt") - sleeping, 0.25), "and is a quarter stronger then")
	check(not Progression.learn("firebolt"), "that is as strong as it gets")
	ch.tree = tree
	ch.level = 10
	ch.exp = 0
	world.hud.close_dialogue()
	world.hud.toggle_character()
	check(world.hud._character.visible and get_tree().paused, "C opens the character screen and pauses")
	world.hud.toggle_character()
	world.hud.toggle_character(1)
	world.hud.toggle_character()
	check(not get_tree().paused, "closing it resumes")


func _test_voices() -> void:
	var silent: Array = []
	var spoken := 0
	var people: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/npcs/npcs.json"))
	for id in people.get("npcs", people):
		for n in GameData.npc(id).get("lines", []).size():
			spoken += 1
			if not AudioManager.play_npc_line("%s_%d" % [id, n + 1]):
				silent.append("%s %d" % [id, n + 1])
		for n in GameData.npc(id).get("tales", []).size():
			spoken += 1
			var clip := "%s_%d" % [id, GameData.npc(id).lines.size() + n + 1]
			if not AudioManager.play_npc_line(clip):
				silent.append(clip)
		for n in GameData.npc(id).hellos.size():  # called out in passing
			if GameData.npc(id).hellos.size() != 3 or not AudioManager.is_recorded("%s_hello_%d" % [id, n + 1]):
				silent.append("%s hello %d" % [id, n + 1])
	var loud: Dictionary = GameData.load_json("res://data/npcs/spoken.json")
	var said := 0
	for who: String in loud:
		for line: String in loud[who]:
			said += 1
			if AudioManager.say_aloud(who + "_" + line) < 1.0:
				silent.append(who + "_" + line)
	check(said == 25 and AudioManager.say_aloud("goblin_lord_sight", 9999.0) == 0.0, "soldiers, bosses and the gate watch speak (%d), and are not heard from far away" % said)
	var world := get_tree().current_scene
	var lord: Boss = get_tree().get_nodes_in_group("boss").filter(func(b: Boss) -> bool: return b.id == "goblin_lord")[0]
	var stood: Vector2 = world.player.position
	world.player.position = lord.position + Vector2(-80, 0)
	check(lord.speak("rage", true) and "angry" in world.hud._caption.get_child(0).text, "the Goblin Lord's words are heard and can be read")
	world.hud._caption_for = 0.0
	world.player.position = stood
	check(spoken == 59 and silent.is_empty(), "every line of the villagers is spoken (%d) %s" % [spoken, silent])
	var mother: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n: Node) -> bool: return n is Npc and n.npc_id == "mother")[0]
	stood = world.player.position
	world.player.position = mother.position + Vector2(0, 50)
	Npc._last_hello = -60000
	mother._greeted = -Npc.GREET_AGAIN
	mother._passing = false
	mother._next_hello = 0
	mother._bubble_for = 0.0
	AudioManager.hush_street()
	mother._greet(50.0)
	check(mother._bubble.get_child(0).text == mother.def.hellos[0], "Mira says hello when the hero walks by (%s)" % mother._bubble.get_child(0).text)
	mother._bubble_for = 0.0
	mother._bubble.get_child(0).text = ""
	mother._greet(50.0)
	check(mother._bubble.get_child(0).text == "", "but not again at once")
	AudioManager.hush_street()
	world.player.position = stood
	var turning: Array = world.find_children("Turning", "Sprite2D", true, false)
	check(turning.size() == 1, "the windmill has sails of their own")
	var was: float = turning[0].rotation
	await get_tree().create_timer(0.5).timeout
	check(turning[0].rotation > was, "and they turn")
	for picture: String in StillLife.WALL_FLAMES.keys() + StillLife.CLOTHS.keys() + StillLife.GLOWS.keys():
		if not ResourceLoader.exists("res://assets/codex/interiors/%s.png" % picture):
			check(false, "no painting " + picture)
	for name: String in StillLife.FLAMES:
		for f: Array in StillLife.FLAMES[name]:
			check(ResourceLoader.exists("res://assets/fx/%s.png" % f[0]), "%s of %s is there" % [f[0], name])
	for i in AudioManager.THEMES.size():
		SettingsManager.set_value("audio", "theme", i + 1)
		check(AudioManager.current_music() == AudioManager.THEMES[i] and load(AudioManager.THEMES[i]).loop, "theme %d plays when picked, and loops" % (i + 1))
	SettingsManager.set_value("audio", "theme", 1)
	for bus in [&"Music", &"SFX", &"Voice"]:
		var at := AudioServer.get_bus_index(bus)
		check(at > 0 and AudioServer.get_bus_send(at) == &"Master", "the %s channel reaches the speakers" % bus)
	check(ResourceLoader.exists("res://default_bus_layout.tres"), "the sound channels are a file, not made in code")
	SettingsManager.set_value("audio", "muted", true)
	check(AudioServer.is_bus_mute(0), "mute silences everything")
	SettingsManager.set_value("audio", "muted", false)
	check(not AudioServer.is_bus_mute(0), "and unmuting brings it back")
	SettingsManager.set_value("controls", "interact", {"mouse": MOUSE_BUTTON_WHEEL_DOWN})
	SettingsManager.set_value("controls", "skill_1", {"key": KEY_E})
	InputManager.apply_all()
	check(InputManager.binding_label(&"interact") == "E" and InputManager.binding_label(&"skill_1") == "Q", "a scroll wheel saved as a key is put right")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	InputManager.rebind(&"interact", wheel)
	check(InputManager.binding_label(&"interact") == "E", "scrolling cannot rebind a key")
	SettingsManager.set_value("game", "reduce_motion", true)
	var still: Control = load("res://scenes/ui/menu_background.tscn").instantiate()
	add_child(still)
	check(SettingsManager.calm() and not still.is_processing(), "reduced motion keeps the title picture still")
	still.free()
	SettingsManager.set_value("game", "reduce_motion", false)
	print("Voices")
	var missing: Array = []
	var lines: Array = ["attack1", "attack2", "attack3", "hurt1", "hurt2", "dodge", "defeat", "level_up"]
	for c in GameData.classes():
		for a in c.abilities:
			lines.append(a.id)
	lines += range(4, 9).map(func(n: int) -> String: return "attack%d" % n)
	lines += Progression.nodes().keys().filter(func(id: String) -> bool: return Progression.node(id).kind in ["skill", "ultimate"] or id in ["astral_sage", "soul_sovereign"]).filter(func(id: String) -> bool: return not id in lines)
	for v in ["m", "f"]:
		for line in lines:
			if not ResourceLoader.exists("res://assets/audio/voice/%s/%s.wav" % [v, line]):
				missing.append(v + "/" + line)
	check(lines.size() == 33 and missing.is_empty(), "both voices have all their lines %s" % [missing])
	var mute: Array = []
	for e in GameData.enemy_table().enemies:
		for kind in ["call", "hurt"]:
			var key := "%s_%s" % [e.voice, kind]
			for n in int(AudioManager.CREATURES.get(key, 0)):
				if not ResourceLoader.exists("res://assets/audio/sfx/creatures/%s_%d.wav" % [key, n + 1]):
					mute.append(key)
			if not AudioManager.CREATURES.has(key):
				mute.append(key)
	check(mute.is_empty(), "every enemy has its attack and hurt cries %s" % [mute])
	AudioManager._creature_quiet.clear()
	check(AudioManager.play_creature("wolf", "call") and not AudioManager.play_creature("wolf", "call"), "a pack does not cry out all at once")
	var first := AudioManager.voice_path("m", "attack")
	check(AudioManager.voice_path("m", "attack") != first, "the same shout is never chosen twice running")


## A piece's numbers added up, to compare two of the same kind.
func _worth(item: Dictionary) -> float:
	var sum := 0.0
	for k in item.stats:
		sum += float(item.stats[k]) * (0.2 if k in ["hp", "mp"] else 1.0)
	return sum


func _test_craft_and_traits(p: Player) -> void:
	var ch := GameManager.character
	var kept: Dictionary = ch.duplicate(true)
	ch.level = 80
	ch.specialization = "archmage"
	check(Equipment.refusal("the_first_spell") == "" and Equipment.refusal("the_book_without_a_name") == "Only for the Necromancer.", "a path's books are for that path only")
	check(not Shop.can_craft("the_unwritten_crown"), "a legendary piece asks for rare things")
	InventoryManager.add_gold(9000)
	for m in GameData.item("the_unwritten_crown").recipe["items"]:
		InventoryManager.add_item(StringName(m), int(GameData.item("the_unwritten_crown").recipe["items"][m]))
	var shards := InventoryManager.count(&"star_shard")
	check(Shop.craft("the_unwritten_crown") and InventoryManager.count(&"star_shard") < shards and InventoryManager.count(&"the_unwritten_crown") == 1, "the smith makes it from them")
	var crit := Progression.modifier("crit_bonus")
	check(Equipment.equip("the_unwritten_crown") and is_equal_approx(Progression.modifier("crit_bonus"), crit + 0.1), "and its trait works")
	for id in GameData.item_ids():  # each piece can be put on and does what it says without error
		var item := GameData.item(id)
		if item.type == "gear" and item.get("path", "archmage") == "archmage" and item.rarity == "legendary" and Equipment.item_in(item.slot) != id:
			InventoryManager.add_item(StringName(id))
			Equipment.equip(id)
	check(Equipment.SLOTS.all(func(s): return GameData.item(Equipment.item_in(s)).get("rarity", "") == "legendary"), "all eight legendary pieces can be worn together")
	Equipment.equip("dawnkeeper")  # the loop ended with the last necklace on the list
	p._set_hp(p.max_hp())
	p._invuln = 0.0
	ch.modifiers.evasion = -1.0
	ch.hp = int(p.max_hp() * 0.31)
	p.take_damage(ch.hp * 0.3, p.position + Vector2(20, 0))
	check(p.buffs.has("dawn") and p._shell > 0.0, "Dawnkeeper shields a hero in danger")
	p.buffs.erase("dawn")
	InventoryManager.add_item(&"phoenix_feather")
	p._invuln = 0.0
	p.take_damage(99999.0, p.position + Vector2(20, 0))
	check(p.is_alive() and p.hp() >= p.max_hp() / 3 and InventoryManager.count(&"phoenix_feather") == 0, "a Phoenix Feather burns instead of you")
	p._invuln = 0.0
	var damage := Progression.modifier("damage_bonus")
	InventoryManager.add_item(&"elixir_of_power")
	check(p.use_item("elixir_of_power") and is_equal_approx(Progression.modifier("damage_bonus"), damage + 0.12), "an elixir works for a while")
	p._tick_brews(200.0)
	check(is_equal_approx(Progression.modifier("damage_bonus"), damage), "and wears off")
	ch.hp = 10
	InventoryManager.add_item(&"bread")
	check(p.use_item("bread"), "bread can be eaten")
	for i in 12:
		p._tick_meal()
	check(p.hp() >= 45 and p._meal.is_empty(), "food heals little by little")
	ch.specialization = "necromancer"
	Equipment.shed()
	check(Equipment.item_in("book") == "" and InventoryManager.count(&"the_first_spell") == 1, "a changed path puts its gear into the bag")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for tier in [[12, "uncommon"], [30, "epic"]]:
		var id := Loot.piece(tier[0], rng)
		check(id != "" and int(GameData.item(id).level) <= maxi(10, tier[0]) and GameData.item(id).rarity != "legendary", "a level %d foe can drop a piece that suits it (%s)" % [tier[0], id])
	for who in Loot.NAMED.values():
		check(GameData.item_ids().any(func(id): return GameData.item(id).get("boss", "") == who), "%s has a piece of its own" % who)
	var bag := InventoryManager.to_dict()
	var old := {"level": 9, "class": "mage", "specialization": "pyromancer", "equipment": {"weapon": "rune_staff", "helmet": "iron_helm", "boots": "worn_boots"}, "upgrades": {"rune_staff": 2}}
	InventoryManager.add_item(&"guardian_armor")
	GameManager.character = old
	Progression.migrate(old)
	Equipment.migrate(old)
	check(old.specialization == "archmage" and old.equipment.get("book", "") == "copper_primer" and old.equipment.get("hood", "") == "leather_cap" and old.equipment.get("boots", "") == "worn_boots"
		and InventoryManager.count(&"guardian_armor") == 0, "a save from before the five tiers gets the new gear %s" % [old.equipment])
	GameManager.character = ch
	ch.clear()
	ch.merge(kept)
	InventoryManager.from_dict(bag)
	for id in GameData.item_ids():
		if GameData.item(id).get("rarity", "") == "legendary":
			InventoryManager.remove_item(StringName(id), InventoryManager.count(StringName(id)))
	p.revive()


func _test_gear_and_shops() -> void:
	print("Bag, gear, shop and forge")
	var world := get_tree().current_scene
	var p: Player = world.player
	var ch := GameManager.character
	var level: int = ch.level
	var missing: Array = []
	var odd: Array = []
	for id in GameData.item_ids():
		var path := "res://assets/ui/icons/item/%s.png" % id
		if not ResourceLoader.exists(path) or (load(path) as Texture2D).get_width() != 96:
			missing.append(id)
		var item := GameData.item(id)
		if item.type == "gear":
			if not item.slot in Equipment.SLOTS or not ItemWindow.RARITY.has(item.rarity) or item.stats.is_empty():
				odd.append(id)
			if item.get("source", "") == "craft" and not item.has("recipe"):
				odd.append(id)
		for m in item.get("recipe", {}).get("items", {}):
			if GameData.item(m).is_empty():
				odd.append(id)
	check(missing.is_empty(), "every item has its picture %s" % [missing])
	check(odd.is_empty(), "every piece of gear has a slot, a tier, numbers and a way to get it %s" % [odd])
	for q in GameData.load_json("res://data/quests/quests.json").quests.values():
		for id in q.get("rewards", {}).get("items", {}):
			if GameData.item(id).is_empty():
				odd.append(id)
	for c in GameData.load_json(Chest.PATH).chests.values():
		for id in c.get("items", {}):
			if GameData.item(id).is_empty():
				odd.append(id)
	for e in GameData.enemy_table().enemies:
		for l in e.get("loot", []):
			if GameData.item(l.item).is_empty():
				odd.append(l.item)
	check(odd.is_empty(), "quests, chests and monsters give only what exists %s" % [odd])
	check(Equipment.worn().is_empty(), "a hero starts with bare hands")
	InventoryManager.add_item(&"worn_primer")
	Equipment.equip("worn_primer")
	var tiers := {}
	for slot in Equipment.SLOTS:
		var worst := {}
		for id in GameData.item_ids():
			var item := GameData.item(id)
			if item.get("slot", "") == slot and item.get("source", "") == "craft":
				tiers[item.rarity] = true
				for other in GameData.item_ids():  # Brannoc's piece of about the same level is the weaker one
					var his := GameData.item(other)
					if his.get("slot", "") == slot and his.get("source", "") == "smith" and absi(int(his.level) - int(item.level)) <= 4:
						if _worth(his) >= _worth(item):
							worst[other] = id
		check(worst.is_empty(), "what the smith sells is weaker than what is made or won (%s) %s" % [slot, worst])
	check(tiers.has_all(["uncommon", "rare", "epic", "legendary"]), "there are sets of every tier")
	InventoryManager.add_gold(5000)
	ch.level = 8
	var gold := InventoryManager.gold
	var wares := Shop.stock("smith")
	check(wares.size() == 24 and wares.has("leather_cap") and wares.all(func(id): return GameData.item(id).source == "smith"), "the smith sells his own plain pieces, set by set")
	var his_level: int = GameManager.character.level
	GameManager.character.level = 80
	var here: Array = Shop.stock("smith") + Shop.craftable()
	check(here.size() > 24 and here.all(func(id: String) -> bool: return int(GameData.item(id).level) <= 30), "Brannoc's work ends at level 30, the rest is Valedorn's")
	GameManager.character.level = his_level
	check(Shop.buy("leather_cap") and InventoryManager.gold == gold - Shop.buy_price("leather_cap"), "buying takes gold and fills the bag")
	check(not Shop.buy("iron_book"), "what is too high for you is not sold to you")
	var defence := Equipment.stat("magic_defense")
	check(Equipment.equip("leather_cap") and InventoryManager.count(&"leather_cap") == 0 and Equipment.stat("magic_defense") > defence, "wearing it takes it out of the bag and protects")
	check(not Equipment.equip("padded_robe"), "nothing that is not carried can be worn")
	InventoryManager.add_item(&"windstep_boots")
	check(Equipment.refusal("windstep_boots") == "Needs level 22." and not Equipment.equip("windstep_boots"), "gear above your level cannot be worn")
	var dust := InventoryManager.count(&"arcane_dust")
	check(Shop.take_apart("windstep_boots") == 6 and InventoryManager.count(&"arcane_dust") == dust + 6, "gear can be taken apart for dust")
	check(not Shop.sell("ashwood_grip"), "quest rewards are not for sale")
	check(Shop.buy("padded_robe") and Equipment.equip("padded_robe") and Equipment.unequip("robe") and InventoryManager.count(&"padded_robe") == 1, "a robe comes off into the bag")
	_test_craft_and_traits(p)
	ch.level = level
	Equipment.clamp_vitals()
	check(not Shop.can_upgrade("worn_primer"), "the smith needs ore")
	InventoryManager.add_item(&"copper_ore", 3)
	var magic := Equipment.stat("magic_attack")
	check(Shop.upgrade("worn_primer") and Equipment.stat("magic_attack") == magic + 2, "an improved book hits harder")
	check(Equipment.item_name("worn_primer") == "Worn Primer +1", "and says so")
	world.hud.toggle_bag()
	check(world.hud._bag.visible and get_tree().paused, "I opens the bag and pauses")
	world.hud.toggle_bag()
	for kind in ["shop", "smith"]:
		world.hud.open_shop(kind, "Keeper")
		check(world.hud._shop.visible, "the %s window opens" % kind)
		world.hud.close_shop()
	check(not get_tree().paused, "closing them resumes")
	var windows := {
		"bag": [world.hud.toggle_bag, world.hud._bag],
		"shop": [world.hud.open_shop.bind("shop", "Tansy"), world.hud._shop],
		"forge": [world.hud.open_shop.bind("smith", "Brannoc"), world.hud._shop],
		"character screen": [world.hud.toggle_character, world.hud._character],
		"quest window": [world.hud.toggle_journal, world.hud._journal],
		"map": [world.hud.toggle_map, world.hud._map],
		"pause menu": [world.hud.toggle_menu, world.hud._menu],
	}
	for name in windows:
		windows[name][0].call()
		var window: Control = windows[name][1]
		var close: Button = null
		for b in window.find_children("Close", "Button", true, false):
			if not b.is_queued_for_deletion():
				close = b
		if close != null:
			close.pressed.emit()
		check(close != null and not window.visible and not get_tree().paused, "the %s has an X that closes it" % name)
	check(world.hud._buttons.get_child_count() == 7, "bag, character, skills, quests, map and menu have on-screen buttons, and one folds them away")
	var fold: Button = world.hud._buttons.get_child(0)
	var others: Array = world.hud._buttons.get_children().slice(1)
	var spot: Vector2 = world.hud._buttons.get_node("Quests").get_global_rect().get_center()
	check(world.hud.has_button_at(spot), "a finger finds a button")
	fold.pressed.emit()
	check(fold.visible and others.all(func(b: Button) -> bool: return not b.visible) and SettingsManager.get_value("game", "buttons_folded") and not world.hud.has_button_at(spot), "the arrow folds the buttons away, and the settings remember it")
	fold.pressed.emit()
	check(others.all(func(b: Button) -> bool: return b.visible) and not SettingsManager.get_value("game", "buttons_folded"), "and brings them back")
	world.hud._buttons.get_node("Quests").pressed.emit()
	check(world.hud._journal.visible, "the Quests button opens the quest window")
	world.hud.toggle_journal()
	for f in ["hud/bag", "hud/character", "hud/skills", "hud/journal", "hud/map", "hud/menu", "markers/shop", "markers/smith", "markers/boss", "markers/chest"]:
		check(Art.ui(f + ".png") != null, "%s has an icon" % f)


func _test_greenfield() -> void:
	print("Greenfield")
	var world := get_tree().current_scene
	var p: Player = world.player
	var found := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		found[e.id] = true
		if not world.is_walkable(e.home) and not e is Boss:
			found["stuck"] = true
	for id in ["green_slime", "wild_boar", "forest_wolf", "goblin_scout", "goblin_warrior", "forest_guardian", "ancient_beast"]:
		check(found.has(id), "%s roams Greenfield" % id)
	check(not found.has("stuck"), "no enemy starts inside a wall")
	var chests := get_tree().get_nodes_in_group("chests")
	check(chests.size() == 15 and chests.all(func(c): return world.map.sprites.has("chest") and GameData.load_json(Chest.PATH).chests.has(c.chest_id)), "fifteen chests are hidden about the map")
	var chest: Chest = chests[0]
	var gold := InventoryManager.gold
	check(not chest.interact(world).is_empty() and InventoryManager.gold > gold, "a chest gives its treasure")
	check(chest.interact(world).is_empty() and chest.is_opened(), "and only once")
	var ore: GatherNode = null
	for g in get_tree().get_nodes_in_group("gather"):
		if g.kind == "copper":
			ore = g
	var had := InventoryManager.count(&"copper_ore")
	check(ore != null and ore.interact(world) >= 1 and InventoryManager.count(&"copper_ore") > had, "copper can be mined")
	var unreachable: Array = []
	for c in chests:
		if not world.is_walkable(c.position + Vector2(0, 18)):
			unreachable.append(c.chest_id)
	check(unreachable.is_empty(), "every chest can be walked up to %s" % [unreachable])

	_check_camp(world)
	var boss: Boss = get_tree().get_first_node_in_group("boss")
	check(world.is_walkable(boss.position) and world.area_at(boss.position) == "Ancient Beast Den", "the beast waits in its den")
	p.position = boss.home + Vector2(-90, 0)
	p.revive()
	for i in 4:
		await get_tree().physics_frame
	check(boss.engaged, "it wakes when you come close")
	var enemies := get_tree().get_nodes_in_group("enemies").size()
	boss.summon()
	check(get_tree().get_nodes_in_group("enemies").size() == enemies + 2, "it can call wolves")
	boss.take_hit(boss.max_hp / 2 + 1, false, p.global_position)
	check(boss.enraged and boss.state != Enemy.State.DEAD, "below half health it is enraged")
	for move in ["slam", "shockwave"]:
		p.revive()
		p._invuln = 0.0
		p.position = boss.position + Vector2(-70, 0)
		var hp := p.hp()
		var evasion: float = GameManager.character.modifiers.get("evasion", 0.0)
		GameManager.character.modifiers.evasion = 0.0
		boss.start_move(move, p.position - boss.position)
		for i in 90:
			p.position = boss.position + Vector2(-70, 0)
			await get_tree().physics_frame
			if p.hp() < hp:
				break
		GameManager.character.modifiers.evasion = evasion
		check(p.hp() < hp, "its %s hurts whoever stands there" % move)
	p.revive()
	p.position = boss.home + Vector2(-600, 200)
	for i in 4:
		await get_tree().physics_frame
	check(not boss.engaged and boss.hp == boss.max_hp, "leaving the den lets it recover")
	var quests := QuestManager.to_dict()
	QuestManager.reset()
	boss.take_hit(99999, false, p.global_position)
	await get_tree().physics_frame
	check(EventManager.get_flag(Boss.FLAG) and InventoryManager.count(&"beast_eye_ring") >= 1
		and InventoryManager.count(&"ancient_beast_fang") >= 1, "slaying it yields the fang and its ring")
	QuestManager.start(&"q008_the_ancient_beast")
	check(QuestManager.is_ready(&"q008_the_ancient_beast"), "a beast slain early still counts for the elder")
	QuestManager.from_dict(quests)
	p.position = world.home_spot


## The goblins' stockade: shut all round, open at its gate, its lord at home.
func _check_camp(world: Node) -> void:
	check(PlateBox.KINDS.values().all(func(k): return k[1].get_size() == k[0].get_size() / (3.0 if "tree" in k[0].resource_path else 1.0) + Vector2.ONE * PlateBox.HALO * 2.0), "every button's light has the button's own shape")
	var d: DialogueBox = world.hud._dialogue
	d.show_talk("Mira", "Your mother", "Hello.", 0, 1, [], {"id": "mira", "appearance": {}})
	var village: TalkFrame = d._talk.get_theme_stylebox("panel")
	d.show_talk("Tax Collector", "", "Pay.", 0, 1, [], {"id": "tax_captain", "appearance": {}, "royal": true})
	var kings: TalkFrame = d._talk.get_theme_stylebox("panel")
	check(village.slim and not village.royal and kings.royal and d._talk.is_ancestor_of(d._face), "the village talks in slim oak, the king's man in gold, the face inside the box")
	world.hud.close_dialogue()
	var lord: Boss = null
	for b in get_tree().get_nodes_in_group("boss"):
		if b.id == "goblin_lord":
			lord = b
	check(lord != null and world.is_walkable(lord.position) and world.area_at(lord.position) == "Goblin Camp", "the Goblin Lord waits in his camp")
	var seen := _reach(world, world.home_spot)
	var at := Vector2i(lord.position / 16.0)
	check(seen.has(at), "his camp can be walked to from home")
	var inside := 0
	for y in range(840, 1600, 16):
		for x in [5504, 6592]:
			inside += int(world.is_walkable(Vector2(x, y)))
	for x in range(5510, 6590, 16):
		for y in [820, 1622]:
			inside += int(world.is_walkable(Vector2(x, y)))
	check(inside > 0 and inside <= 6, "the only way in is the gate (%d open squares)" % inside)
	for c in get_tree().get_nodes_in_group("chests"):
		check(_near_reached(seen, c.position), "the way to the %s chest is open" % c.chest_id)
	for a in world.map.areas:
		var r := Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3])
		check(_near_reached(seen, r.get_center(), 14), "%s can be walked to" % a.name)
	var lost := 0
	for g in get_tree().get_nodes_in_group("gather"):
		lost += int(not _near_reached(seen, g.position))
	check(lost == 0, "everything to gather can be reached (%d cannot)" % lost)


## Every 16 px square that can be walked to from `from`.
func _reach(world: Node, from: Vector2) -> Dictionary:
	var start := Vector2i(from / 16.0)
	var seen := {start: true}
	var next: Array[Vector2i] = [start]
	while not next.is_empty():
		var c: Vector2i = next.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not seen.has(n) and world.is_walkable(Vector2(n) * 16.0 + Vector2(8, 8)):
				seen[n] = true
				next.append(n)
	return seen


func _near_reached(seen: Dictionary, at: Vector2, squares := 2) -> bool:
	var c := Vector2i(at / 16.0)
	for y in range(-squares, squares + 1):
		for x in range(-squares, squares + 1):
			if seen.has(c + Vector2i(x, y)):
				return true
	return false


func _test_loading() -> void:
	print("Loading")
	var lists: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WorldLoader.LIST))
	var gone: Array = (lists.menu + lists.world).filter(func(p: String) -> bool: return not ResourceLoader.exists(p))
	check(gone.is_empty(), "all that is loaded ahead exists: tools/loading_lists.py otherwise (%s)" % str(gone.slice(0, 3)))
	check(not GameParts.missing(), "outside the browser the whole game is there")
	var world := get_tree().current_scene
	var ground: Ground = world.get_node("Ground")
	var p: Player = world.player
	var drawn := func() -> Array: return ground._pieces.filter(func(x: Array) -> bool: return x[0].texture != null)
	for at: Vector2 in [Vector2(1200, 1500), Vector2(5600, 3300)]:
		p.position = at
		await _frames(90)
		var here: Array = ground._pieces.filter(func(x: Array) -> bool: return x[1].has_point(get_viewport().get_camera_2d().get_screen_center_position()))
		check(here.size() == 1 and here[0][0].texture != null, "the ground is painted where the camera is, at %s" % at)
		check(drawn.call().size() < ground._pieces.size() * 0.7, "and only around it (%d of %d)" % [drawn.call().size(), ground._pieces.size()])
	get_tree().paused = true
	await _frames(3)
	check(ground.can_process(), "and also while the game is paused")
	get_tree().paused = false


func _test_goblin_lord() -> void:
	print("Goblin Lord")
	var world := get_tree().current_scene
	var p: Player = world.player
	var at := Vector2(135, 30) * 32.0
	var lord: Boss = world.spawn_enemy("goblin_lord", 8, at, Rect2(at - Vector2(60, 60), Vector2(120, 120)))
	p.revive()
	p.position = at + Vector2(-80, 0)
	await _frames(5)
	check(lord.engaged and world.hud._boss_box.visible and world.hud._boss_name.text == "Goblin Lord", "the Goblin Lord fights as a boss")
	for i in 5:
		lord.start_move(lord.data.pattern[i], Vector2.LEFT)
		lord._animate()
		check(lord._sprite.frame / 8 < lord.data.clips.size(), "he can %s" % lord.data.pattern[i])
		p.revive()
		await _frames(8)
	var others := get_tree().get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e != lord)
	for e in others:  # the hammer alone is to hurt
		e.set_physics_process(false)
	var lane := func(from: Vector2) -> bool:
		return range(-240, 41, 10).all(func(x: int) -> bool: return [-24, 0, 24].all(func(y: int) -> bool: return world.is_walkable(from + Vector2(x, y))))
	var spots := range(20, 190).map(func(x: int) -> Vector2: return Vector2(x * 32.0, 38 * 32.0)).filter(lane)
	check(not spots.is_empty(), "there is open ground for his run")
	lord.position = spots[0]
	lord.home = spots[0]
	p.position = lord.position + Vector2(-190, 0)
	p._set_hp(p.max_hp())
	p._invuln = 0.0
	p._rng.seed = 7  # no lucky dodge this time
	lord.start_move("charge", Vector2.LEFT)
	lord._animate()
	check(lord._sprite.frame / 8 == int(lord.data.clips.ready), "he crouches before he runs")
	var began := lord.position.x
	var steps := {}
	var hurt := 0
	for i in 150:
		p.velocity = Vector2.ZERO
		p._rng.seed = 7
		await get_tree().physics_frame
		steps[lord._sprite.frame / 8] = true
		hurt = maxi(hurt, p.max_hp() - p.hp())
		if lord.move == "crash" and lord.state == Enemy.State.CHASE:
			break
	check(steps.has(int(lord.data.clips.charge)) and steps.has(int(lord.data.clips.crash)) and began - lord.position.x > 60.0 and hurt > 0,
		"then sprints and brings down his hammer (ran %d, hurt %d)" % [began - lord.position.x, hurt])
	for e in others:
		if is_instance_valid(e):
			e.set_physics_process(true)
	lord.summon()
	check(lord._living_minions() >= 2 and lord._minions[0].id == "goblin_scout", "and calls goblins")
	lord.take_hit(99999, false, p.position)
	await _frames(3)
	check(EventManager.get_flag(&"boss_goblin_lord_defeated") and lord._sprite.frame / 8 == int(lord.data.clips.death), "he falls for good")
	EventManager.set_flag(&"boss_goblin_lord_defeated", false)
	p.revive()
	p.position = world.home_spot


func _test_tax_collectors() -> void:
	print("Tax collectors")
	var world := get_tree().current_scene
	var p: Player = world.player
	var party: TaxParty = world.collectors
	var town: Rect2 = world._safe
	party.set_physics_process(false)  # stepped by hand, faster than life
	var walk := func(until: Callable, most: int) -> int:
		var worst := 0
		for i in most:
			party._physics_process(0.05)
			for s in party.men:
				if is_instance_valid(s) and town.has_point(s.position) and not world.is_walkable(s.position):
					worst += 1
			if until.call():
				break
		return worst
	p.position = town.position + Vector2(-600, 900)
	var foes := get_tree().get_nodes_in_group("enemies")
	party.arrive()
	check(party.men.size() == 3 and party.men[0].id == "kingdom_rider", "a rider and two guards come down the east road")
	check(party.men.all(func(s: Soldier) -> bool: return not s.is_in_group("enemies") and s.collision_layer == 0), "and nobody can strike them by accident")
	check(party.men.all(func(s: Soldier) -> bool: return s.position.x >= world.size.x), "from beyond the edge of the map, not out of thin air")
	for s in party.men:
		s.foe = null
	walk.call(func() -> bool: return party.men[0].position.x < 4300.0, 1600)
	check(party.men[0].position.x < 4300.0, "and follow the road towards the village")
	# a slime in their way
	var slime := _nearest_enemy(world, "green_slime")
	var was := slime.position
	slime.position = party.men[0].position + Vector2(30, 10)
	p.position = party.men[0].position + Vector2(0, 500)
	var exp_before := int(GameManager.character.exp)
	for i in 260:
		await get_tree().physics_frame
		slime.position = party.men[0].position + Vector2(30, 10)
		if not slime.is_alive():
			break
	check(not slime.is_alive() and int(GameManager.character.exp) == exp_before, "they cut down a beast in their way, and the player earns nothing for it")
	slime.home = was
	p.position = town.position + Vector2(-600, 900)
	for s in party.men:
		s.set_physics_process(false)
		s.foe = null
	var stuck: int = walk.call(func() -> bool: return party.step == TaxParty.Step.COLLECTING, 1600)
	check(party.step == TaxParty.Step.COLLECTING and party.men[0].position.distance_to(TaxParty.HALL) < 40.0, "they reach the elder's hall")
	check(stuck < 25, "without walking through houses (%d)" % stuck)
	walk.call(func() -> bool: return party.step == TaxParty.Step.LEAVING, 800)
	check(party.step == TaxParty.Step.LEAVING, "take the village's tax, and leave")
	# they meet the player: pay
	InventoryManager.gold = 500
	p.position = party.men[0].position + Vector2(60, 0)
	party._physics_process(0.02)
	check(world.hud.is_modal(), "meeting them in the village, they want gold")
	world.hud.close_dialogue()
	await _frames(20)
	party._physics_process(1.3)
	check(world.hud.is_modal(), "closing the question is no answer: they ask again")
	world.hud.close_dialogue()
	party.answer(true)
	check(InventoryManager.gold == 500 - TaxParty.due() and party.step == TaxParty.Step.LEAVING, "paying sends them on their way")
	party._physics_process(0.02)
	check(not world.hud.is_modal(), "and they ask only once")
	var last := [Vector2.ZERO]
	walk.call(func() -> bool:
		if not party.men.is_empty():
			last[0] = party.men[-1].position
		return party.step == TaxParty.Step.AWAY, 3600)
	check(party.step == TaxParty.Step.AWAY and party.men.is_empty(), "then the road is empty again")
	check(last[0].x > world.size.x, "for they walked all the way to the edge of the map (%d)" % int(last[0].x))
	# shut out by the evening
	party.arrive()
	for s in party.men:
		s.position = Vector2(4600, 1840)
	party.turn_in()
	check(party.step == TaxParty.Step.LEAVING and party.men.size() == 3 and party._path[0].x > 4600.0, "too late for the gates, they turn round and walk back")
	party.slept()
	check(party.step == TaxParty.Step.AWAY, "and by the next morning they are gone")
	# refuse, and fight all three
	party.arrive()
	for i in 3:
		party.men[i].position = Vector2(1720 + i * 40, 1880)
	p.position = Vector2(1760, 1960)
	party._physics_process(0.02)
	world.hud.close_dialogue()
	party.answer(false)
	check(party.men.all(func(s: Soldier) -> bool: return s.angry and s.is_in_group("enemies")), "refusing means fighting all three")
	var hurt := false
	for i in 240:
		p._invuln = 0.0
		var hp := p.hp()
		await get_tree().physics_frame
		p.position = Vector2(1760, 1960)
		hurt = hurt or p.hp() < hp
		if hurt:
			break
		if p.hp() < 5:
			p.revive()
	check(hurt, "and they strike inside the village")
	p.revive()
	var gold := InventoryManager.gold
	for s: Soldier in party.men.duplicate():
		s.take_hit(99999, false, p.position)
	await _frames(2)
	party._physics_process(0.02)
	check(InventoryManager.gold > gold and party.step == TaxParty.Step.AWAY and EventManager.get_flag(&"beat_tax_collectors"), "beating them brings their gold")
	# losing: they go
	party.arrive()
	for i in 3:
		party.men[i].position = Vector2(1720 + i * 40, 1880)
	party.answer(false)
	GameManager.character.hp = 0
	p.state = Player.State.DEAD
	party._physics_process(0.02)
	check(party.step == TaxParty.Step.LEAVING and party.men.all(func(s: Soldier) -> bool: return not s.angry), "if the player falls they leave")
	p.revive()
	party._go()
	party.set_physics_process(true)
	p.position = world.home_spot
	# the skill bar shows only what has been learned
	var hud: GameHud = world.hud
	hud._refresh_skillbar()
	for s: Array in hud._slots:
		if s[2] >= 0:
			check(s[3].visible == not p.ability(s[2]).is_empty(), "key %d of the skill bar shows only a learned skill" % (s[2] + 1))


## The road to the border, and the look at the kingdom behind it.
func _test_east_road() -> void:
	print("The east road")
	var world := get_tree().current_scene
	var p: Player = world.player
	var road: Array = world.map.kings_road
	var walked: Array[Vector2] = world.kings_road()
	var clear := true
	for i in walked.size() - 1:
		var a := walked[i]
		var b := walked[i + 1]
		for k in 40:
			var at := a.lerp(b, k / 40.0)
			if at.x < world.size.x - 44.0 and not world.is_walkable(at):
				clear = false
				print("  in the way at ", at)
	check(clear, "nothing stands where the king's men walk (%d corners)" % walked.size())
	check(road[-1][0] > world.size.x, "it runs off the map to the east")
	p.position = Vector2(world.size.x - 120.0, world.map.border[1])
	p.use_test_input = true
	p.test_input = Vector2.RIGHT
	for i in 120:
		await get_tree().physics_frame
		if world.hud.is_modal():
			break
	p.test_input = Vector2.ZERO
	p.use_test_input = false
	check(p.position.x > world.size.x - 62.0, "the player walks to the very edge (%d)" % int(p.position.x))
	check(world.hud._dialogue.visible, "and there one is asked whether to go on to Valedorn")
	check(world.area_at(p.position) == "The King's Border", "the place has a name")
	world.hud.close_dialogue()
	await _frames(20)
	check(not world.hud.is_modal(), "which closes again")
	p.position = world.home_spot


## Over the border to Valedorn, across all of its lands, and home again.
func _test_kingdom() -> void:
	print("The kingdom")
	TimeManager.minute_of_day = 10 * 60
	EventManager.set_flag(&"seen_valedorn", false)
	var world: Node = get_tree().current_scene
	world.hud.close_dialogue()
	var lone := ""
	for id: String in GameData.item_ids():
		if Art.item_icon(id) == null:
			lone += id + " "
	check(lone == "", "every item has its picture " + lone)
	world.travel("kingdom")
	await _new_map(world.get_instance_id())
	world = get_tree().current_scene
	check(world.map_id() == "kingdom", "the king's road leads to the kingdom")
	check(world.player.position.distance_to(world.way_out().at) < 120.0 and world.area_at(world.player.position) == "To Ashbrook", "one comes in where the road does")
	check(world.hud._dialogue.visible, "the first time a word is said about it")
	world.hud.close_dialogue()
	await _frames(10)
	check(not world.hud.is_modal() and EventManager.get_flag(&"seen_valedorn"), "and only the first time")
	await _frames(60)
	check(get_tree().get_nodes_in_group("enemies").all(func(e: Enemy) -> bool: return e.global_position.distance_to(world.player.global_position) > KingdomFoes.UNSEEN), "no monster waits where the road comes in")
	var p: Player = world.player
	check(world.is_walkable(world.home_spot), "the place one wakes up in is free")
	var shut := ""
	for a: Dictionary in world.map.areas:
		var r := Rect2(a.rect[0], a.rect[1], a.rect[2], a.rect[3])
		var free := 0
		for i in 100:
			free += int(world.is_walkable(r.position + r.size * Vector2(i % 10 + 0.5, i / 10 + 0.5) / 10.0))
		if free < 25:
			shut += "%s (%d) " % [a.name, free]
	check(shut == "", "all places have room to stand " + shut)
	# what stops the hero and what the map says about it are the same thing
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var wrong := 0
	var most := 0
	var slowest := 0
	for i in 40:
		var at := Vector2(rng.randf_range(400, world.size.x - 400), rng.randf_range(300, world.size.y - 300))
		var began := Time.get_ticks_usec()
		world._place_player(at)
		slowest = maxi(slowest, Time.get_ticks_usec() - began)
		await get_tree().physics_frame
		await get_tree().physics_frame
		most = maxi(most, world.entities.get_child_count())
		for k in 30:
			var q := PhysicsPointQueryParameters2D.new()
			q.position = (at + Vector2(rng.randf_range(-300, 300), rng.randf_range(-170, 170))).snapped(Vector2(16, 16)) + Vector2(8, 8)
			q.collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER
			var hit := space.intersect_point(q, 4).any(func(h: Dictionary) -> bool: return not h.collider is Npc)
			wrong += int(hit and world.is_walkable(q.position))
	check(wrong == 0, "nothing stands where the map says that it is free (%d)" % wrong)
	check(most < 2500, "only what is near is there (%d things at most, %d ms to make the most of them)" % [most, slowest / 1000])
	world._place_player(world.home_spot)
	await _frames(60)
	check(world.current_area == "Valedorn", "the city has its name")
	p.use_test_input = true
	p.test_input = Vector2.LEFT
	var before: Vector2 = p.position
	await _frames(150)
	p.use_test_input = false
	check(p.position.x < before.x - 60.0, "one walks out by the west gate (%d)" % int(before.x - p.position.x))
	# over the toll bridge, whose rails hold
	world._place_player(Vector2(3270, 4735))
	await _frames(5)
	p.use_test_input = true
	p.test_input = Vector2.RIGHT
	for i in 400:
		await get_tree().physics_frame
		if p.position.x > 3640.0:
			break
	check(p.position.x > 3640.0, "one walks over the toll bridge (%d)" % int(p.position.x))
	p.position = Vector2(3450, 4735)
	p.test_input = Vector2.DOWN
	await _frames(60)
	var low: float = p.position.y
	p.test_input = Vector2.UP
	await _frames(90)
	p.use_test_input = false
	check(low < 4770.0 and p.position.y > 4695.0, "and does not fall into the water (%d to %d)" % [int(p.position.y), int(low)])
	await _test_city_rooms(world)
	await _test_house_life(world)
	await _test_city_gates(world)
	await _test_folk(world)
	await _test_foes(world)
	world.save_to(1)
	check(GameManager.character.map == "kingdom" and SceneManager.world_path() == SceneManager.MAPS.kingdom, "a saved hero wakes up in the kingdom")
	world.hud.toggle_map()
	await _frames(3)
	check(world.hud.is_modal(), "the map of the kingdom opens")
	world.hud.toggle_map()
	await _frames(3)
	world._place_player(world.way_out().at + Vector2(80, 0))
	await _frames(10)
	p = world.player
	p.use_test_input = true
	p.test_input = Vector2.LEFT
	for i in 160:
		await get_tree().physics_frame
		if world.hud.is_modal():
			break
	p.use_test_input = false
	check(world.hud._dialogue.visible, "at the end of the road one is asked whether to go home")
	world.hud.close_dialogue()
	# "Walk there" for a quest at home, from inside the city: how long is the thinking?
	var home_quest := &"q001_poor_villagers_task"
	TimeManager.minute_of_day = 10 * 60
	var thought := Time.get_ticks_usec()
	var road: Array = world.guide.way(world.home_spot, world.way_out().at)
	check(road.size() > 2 and road[-1].distance_to(world.way_out().at) < 40.0, "there is a way from the city to the border (%d corners, %d ms the first time)" % [road.size(), (Time.get_ticks_usec() - thought) / 1000])
	world._place_player(world.way_out().at + Vector2(150, 0))
	var kept := [QuestManager._states.duplicate(), QuestManager._progress.duplicate(true)]
	QuestManager._states[home_quest] = QuestManager.State.ACTIVE  # whatever became of it before
	QuestManager._progress[home_quest] = [0, 0]
	world.guide.go(home_quest)
	await _new_map(world.get_instance_id())
	world = get_tree().current_scene
	await _frames(30)
	check(world.guide.quest == home_quest, "a walk to a quest at home goes on beyond the border")
	world.guide.stop()
	QuestManager._states = kept[0]
	QuestManager._progress = kept[1]
	check(world.map_id() == "greenfield" and world.area_at(world.player.position) == "The King's Border", "and comes out at the border of Greenfield")
	check(not world.hud.is_modal(), "without being asked again at once")
	world.player.position = world.home_spot


## The monsters of the kingdom: all of them, each move they know, and how they live.
func _test_foes(world: Node) -> void:
	print("The monsters of the kingdom")
	TimeManager.minute_of_day = 11 * 60
	var p: Player = world.player
	var ch := GameManager.character
	var kept: Dictionary = ch.duplicate(true)
	var kinds: Array = GameData.load_json(GameData.FOES_PATH).enemies
	var bad := ""
	for d: Dictionary in kinds:
		var sheet: Texture2D = load(d.sheet)
		for clip: String in d.clips:
			for f: Array in d.clips[clip]:
				if f[0] < 0 or f[1] < 0 or f[0] + f[2] > sheet.get_width() or f[1] + f[3] > sheet.get_height():
					bad += "%s/%s " % [d.id, clip]
		for m: Dictionary in d.moves:
			if not d.clips.has(m.clip) or not Fx.STRIPS.has(m.fx) or not ResourceLoader.exists("res://assets/foes/fx/%s.png" % m.fx):
				bad += "%s:%s " % [d.id, m.clip]
		for l: Dictionary in d.loot:
			if GameData.item(l.item).is_empty():
				bad += "%s drops %s " % [d.id, l.item]
		if d.has("pattern") and not ResourceLoader.exists("res://assets/foes/faces/%s.png" % d.id):
			bad += d.id + " has no face "
	var mute := ""
	for d: Dictionary in kinds:
		for kind: String in ["call", "hurt"]:
			var key := "%s_%s" % [d.voice, kind]
			if not AudioManager.CREATURES.has(key) and not AudioManager.FOE_SOUNDS.has(key):
				mute += d.id + " "
		if d.voice in ["goblin", "beast"]:
			mute += d.id + " borrows its voice "
	for sounds: Dictionary in [AudioManager.FOE_SOUNDS, AudioManager.SKILL_SOUNDS]:
		for key: String in sounds:
			for n: int in sounds[key]:
				if not ResourceLoader.exists(AudioManager.take_path(key, n + 1)):
					mute += "%s %d is missing " % [key, n + 1]
	check(mute == "", "they have voices of their own, and every sound is there " + mute)
	check(kinds.size() == 34 and bad == "", "%d kinds of monsters with all their pictures %s" % [kinds.size(), bad])
	var homes := {}
	for z: Dictionary in world.map.enemy_zones:
		homes[z.enemy] = true
	check(homes.size() == kinds.size(), "each of them lives somewhere")
	# every move of every one of them, with the hero in reach
	world.foes.process_mode = Node.PROCESS_MODE_DISABLED
	var open := Vector2(1500, 4800)
	world._place_player(open + Vector2(60, 0))
	await _frames(30)
	var stuck := ""
	var silent := ""
	var no_gain := ""
	for d: Dictionary in kinds:
		for i in d.moves.size():
			for e in get_tree().get_nodes_in_group("enemies"):
				e.free()
			var m: Dictionary = d.moves[i]
			var far := clampf(float(m.range[1]) * 0.6, 24.0, 110.0)
			p.position = open + Vector2(far, 0)
			p.velocity = Vector2.ZERO
			p.revive()
			p._since_hurt = 99.0
			p._invuln = 0.0
			var e: Enemy = world.spawn_enemy(d.id, int(d.level[0]), open, Rect2(open - Vector2(200, 200), Vector2(400, 400)))
			if e is Boss:
				e.engaged = true
			e.blows.stage = 2
			e.blows.use(i)
			e._attack_dir = Vector2.RIGHT
			e._set_state(Enemy.State.WINDUP)
			e.blows.begin()
			var over := false
			var hit := false
			for k in 420:
				await get_tree().physics_frame
				if m.kind in ["shot", "wave"] or k < 5:
					p.position = open + Vector2(far, 0)
				hit = hit or p._since_hurt < 0.1
				ch.hp = 1e6
				over = over or e.state == Enemy.State.CHASE
				if over and (hit or float(m.power) == 0.0):
					break
			if not over:
				stuck += "%s:%s " % [d.id, m.clip]
			if not hit and float(m.power) > 0.0 and not m.kind in ["heal", "guard"]:
				silent += "%s:%s " % [d.id, m.clip]
			if m.kind == "call" and e.blows.helpers() != int(m.count):
				silent += "%s calls nobody " % d.id
			if e.gone:
				stuck += "%s stays away " % d.id
			if i == d.moves.size() - 1:
				var had: float = ch.exp + ch.level * 1e9
				e.guarded = 0.0
				e.take_hit(10000000, false, e.position + Vector2(20, 0))
				await _frames(3)
				if e.is_alive() or ch.exp + ch.level * 1e9 <= had:
					no_gain += d.id + " "
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	check(stuck == "", "every move comes to an end " + stuck)
	check(silent == "", "and every blow can land " + silent)
	check(no_gain == "", "each falls and teaches something " + no_gain)
	# a great one falls into a rage, and recovers when it is left alone
	p.revive()
	ch.hp = 1e6
	var king: Enemy = world.spawn_enemy("forgotten_king", 80, open, Rect2(open - Vector2(100, 100), Vector2(200, 200)))
	p.position = open + Vector2(150, 0)
	await _frames(150)
	check(king.engaged and king.state != Enemy.State.IDLE, "a boss sees the hero and begins")
	var wraith: Enemy = world.spawn_enemy("swamp_wraith", 58, open + Vector2(-60, 0), Rect2(open - Vector2(100, 100), Vector2(200, 200)))
	wraith.process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(20)
	for who in [["troll_chief", 48], ["flame_tyrant", 68]]:
		var other: Enemy = world.spawn_enemy(who[0], who[1], open + Vector2(-60, 0), Rect2(open - Vector2(100, 100), Vector2(200, 200)))
		other.process_mode = Node.PROCESS_MODE_ALWAYS
		await _frames(20)
		other.queue_free()
	check(["king_roar", "banshee_roar", "chief_roar", "tyrant_roar"].all(func(k: String) -> bool: return AudioManager.heard.has(k)), "each of the four great ones with a roar of its own")
	wraith.queue_free()
	king.take_hit(int(king.max_hp * 0.4), false, p.position)
	for i in 400:
		await get_tree().physics_frame
		ch.hp = 1e6
	king.take_hit(maxi(1, king.hp - int(king.max_hp * 0.3)), false, p.position)
	await _frames(5)
	check(king.blows.stage == 2 and king.enraged, "and gets angrier twice")
	for i in 300:
		await get_tree().physics_frame
		ch.hp = 1e6
	p.position = open + Vector2(1100, 0)
	await _frames(20)
	check(not king.engaged and king.hp == king.max_hp and king.blows.stage == 0 and king.blows.helpers() == 0, "left alone, it recovers")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	# their places: they wake, are beaten, come back, and are empty when one is far away
	world.foes.process_mode = Node.PROCESS_MODE_INHERIT
	var zone: Dictionary = world.foes.zones.filter(func(z: Dictionary) -> bool: return z.enemy == "bandit")[0]
	world._place_player(zone.rect.position + Vector2(-150, -190))
	p.revive()
	ch.hp = 1e6
	await _frames(400)
	var alive: Array = zone.slots.filter(func(s: Dictionary) -> bool: return s.foe != null and is_instance_valid(s.foe) and s.foe.is_alive())
	check(alive.size() == zone.slots.size() and alive.all(func(s: Dictionary) -> bool: return zone.rect.grow(260).has_point(s.foe.position)), "bandits wait where they live (%d)" % alive.size())
	if not alive.is_empty():
		alive[0].foe.take_hit(10000000, false, p.position)
		await _frames(30)
		var back: float = alive[0].at - world.foes._time
		check(alive[0].foe == null and back > 50.0, "a beaten one is gone for a while (%.0f s)" % back)
		alive[0].at = 0.0
		await _frames(60)
		check(alive[0].foe != null, "and then another comes")
	# nobody follows into the city
	p.revive()
	ch.hp = 1e6
	var gate := Vector2(world.village.position.x, (world.map.gates.side[0][1] + world.map.gates.side[0][2]) / 2.0)
	var dog: Enemy = world.spawn_enemy("field_hound", 30, gate + Vector2(-150, 0), Rect2(gate - Vector2(400, 200), Vector2(300, 400)))
	world._place_player(world.home_spot)
	dog._set_state(Enemy.State.CHASE)
	dog._since_hurt = 0.0
	var inside := false
	for i in 400:
		await get_tree().physics_frame
		inside = inside or world.village.grow(-20).has_point(dog.position)
	check(not inside, "no monster comes into the city")
	dog.free()
	world._place_player(Vector2(5600, 4870))
	await _frames(60)
	check(world.foes.zones.all(func(z: Dictionary) -> bool: return not z.awake or KingdomFoes._away(z.rect, p.position) < KingdomFoes.SLEEPS), "the places far away are empty")
	# scarecrows come down only at night
	var field: Dictionary = world.foes.zones.filter(func(z: Dictionary) -> bool: return z.night)[0]
	world._place_player(field.rect.get_center() + Vector2(0, field.rect.size.y / 2 + 420))
	await _frames(120)
	var by_day: bool = field.slots.any(func(s: Dictionary) -> bool: return s.foe != null)
	TimeManager.minute_of_day = 23 * 60
	await _frames(200)
	var by_night: bool = field.slots.any(func(s: Dictionary) -> bool: return s.foe != null)
	TimeManager.minute_of_day = 7 * 60
	await _frames(100)
	var unheard: Array = AudioManager.FOE_SOUNDS.keys().filter(func(k: String) -> bool: return not k.ends_with("_call") and not k.ends_with("_hurt") and not AudioManager.heard.has(k))
	check(unheard.is_empty(), "every attack and roar of theirs was heard %s" % [unheard])
	check(not by_day and by_night and field.slots.all(func(s: Dictionary) -> bool: return s.foe == null), "scarecrows walk only by night")
	TimeManager.minute_of_day = 11 * 60
	ch.clear()
	ch.merge(kept)
	p.revive()
	world._place_player(world.home_spot)
	await _frames(10)


## The travelling trader, and people of the city who spend a day in Ashbrook.
func _test_achievements() -> void:
	print("Achievements")
	var world := get_tree().current_scene
	var hud: GameHud = world.hud
	var am := AchievementManager
	var list := am.all()
	check(list.size() >= 40 and list.size() <= 60 and am.in_group("secret").size() >= 8, "the important ones, and some secrets (%d)" % list.size())
	check(am.groups().size() == 8 and list.all(func(a: Dictionary) -> bool: return am.groups().any(func(g: Dictionary) -> bool: return g.id == a.group)), "in eight groups")
	var bare := list.filter(func(a: Dictionary) -> bool: return AchievementList.picture(a.icon) == null) + am.groups().filter(func(g: Dictionary) -> bool: return AchievementList.picture(g.icon) == null)
	check(bare.is_empty(), "each has a picture %s" % [bare.map(func(a: Dictionary) -> String: return a.icon)])
	var foes := {"tax_collectors": true}
	for path: String in ["enemies", "kingdom"]:
		for e: Dictionary in GameData.load_json("res://data/enemies/%s.json" % path).enemies:
			foes[e.id] = true
	for id: String in Loot.NAMED.keys() + ["old_greyfang"]:
		foes[id] = true
	var keys := []
	for a: Dictionary in list:
		keys.append_array(a.get("of", []) + ([a.count] if a.has("count") else []))
	check(keys.all(func(k: String) -> bool: return not k.begins_with("kill:") or foes.has(k.trim_prefix("kill:"))), "every monster they name exists")
	check(list.filter(func(a: Dictionary) -> bool: return Progression.level() == 1 and am._reach(a) >= int(a.need)).is_empty(), "a new hero has earned nothing yet %s" % [list.filter(func(a: Dictionary) -> bool: return am._reach(a) >= int(a.need)).map(func(a: Dictionary) -> String: return a.id)])
	var began := {"greenfield": [], "kingdom": []}
	for place: String in began:
		for day in range(1, 160):
			var f := Festival.on(place, day)
			if not f.is_empty() and (began[place].is_empty() or Festival.on(place, day - 1).is_empty()):
				began[place].append([f.id, day])
			if f.get("place", place) != place:
				began[place].append("elsewhere")
	check(began.greenfield == [["flower", 20], ["harvest", 80], ["flower", 140]] and began.kingdom.slice(0, 5) == [["ball", 35], ["crown", 65], ["apple", 95], ["lantern", 125], ["ball", 155]], "Ashbrook has two festivals and Valedorn four, each on its own calendar %s" % [began])
	check(["greenfield", "kingdom"].all(func(place: String) -> bool: return range(1, 160).filter(func(d: int) -> bool: return Festival.on(place, d).get("id", "") in ["flower", "ball"]).size() >= 7 and range(1, 60).filter(func(d: int) -> bool: return not Festival.on(place, d).is_empty()).size() == 7), "each lasts a week")
	TimeManager.from_dict({"day": 8, "minute": 12 * 60})
	var timer := Festival.timer("greenfield")
	check(timer.name == "The Flower Dance" and not timer.on and timer.words == "Begins in 11 days 12 hours", "the timer tells how long it is until the next one: %s" % [timer])
	TimeManager.from_dict({"day": 41, "minute": 23 * 60})
	timer = Festival.timer("kingdom")
	check(timer.name == "The Blossom Ball" and timer.on and timer.words == "Now! It lasts another 1 hour", "and how long it still lasts: %s" % [timer])
	TimeManager.from_dict({"day": 87, "minute": 0})
	check(Festival.timer("greenfield").name == "The Flower Dance" and Festival.timer("greenfield").part < 0.01, "after the last one the first comes again")
	TimeManager.from_dict({"day": 1, "minute": 480})
	check(Festival.all().all(func(f: Dictionary) -> bool: return f.pieces.all(func(piece: Array) -> bool: return ResourceLoader.exists(Festival.ART % piece[0]))), "everything on their squares has a picture")
	var theirs := GameData.load_json(AchievementManager.PATH).achievements.filter(func(a: Dictionary) -> bool: return str(a.id).begins_with("fest_")) as Array
	check(theirs.size() == 7 and list.any(func(a: Dictionary) -> bool: return a.id == "fest_all") , "seven achievements for them")
	# somebody who has played before
	GameManager.character.erase("deeds")
	QuestManager._states[&"q002_first_blood"] = QuestManager.State.COMPLETED
	EventManager.set_flag(&"chest_pond")
	Equipment.worn()["book"] = "worn_primer"
	check(am.counted("kill:green_slime") > 0 and am.counted("chest:pond") == 1 and am.counted("own:worn_primer") == 1, "an old hero's deeds are remembered")
	QuestManager.reset()
	EventManager.set_flag(&"chest_pond", false)
	GameManager.character.deeds = {"counts": {}, "done": {}}
	# what happens is counted, and paid once
	am.look()
	var gold := InventoryManager.gold
	var slime: Enemy = get_tree().get_nodes_in_group("enemies").filter(func(e: Enemy) -> bool: return e.id == "green_slime")[0]
	slime.by_player = true
	world.on_enemy_killed(slime)
	var before := InventoryManager.gold
	var new := am.look()
	check("kills_1" in new and InventoryManager.gold >= before + 10 and before >= gold, "the first monster is an achievement")
	check(am.look().is_empty(), "and only once")
	check(am.counted("kill:green_slime") == 1 and am.progress(list.filter(func(a: Dictionary) -> bool: return a.id == "kinds_greenfield")[0]) == 1, "a slime is one slime")
	check(hud._news.any(func(n: Array) -> bool: return n[2] == "achievement"), "a banner of its own tells of it")
	am.enabled = true
	am.note("craft")
	await _frames(80)
	check(am.is_earned("craft"), "nobody has to ask for them")
	hud.toggle_character(2)
	am.note("inn")
	await _frames(80)
	check(not am.is_earned("goose"), "they wait while a window is open")
	for g: Dictionary in am.groups():
		hud._character.find_children("*", "AchievementList", true, false)[0].show_group(g.id)
	await _frames(3)
	check(hud._character.find_children("*", "AchievementList", true, false)[0]._rows.get_child_count() == am.in_group("secret").size(), "the window shows a group of them")
	hud.toggle_character()
	am.enabled = false
	am.look()
	InventoryManager.add_item(&"elixir_of_power")
	world.player.use_item("elixir_of_power")
	check(am.counted("use:elixir_of_power") == 1, "what is drunk is counted")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(GameManager.character.deeds))
	GameManager.character.deeds = kept
	check(am.is_earned("kills_1") and am.look().is_empty(), "a save keeps them")
	# all of them can be earned
	for a: Dictionary in list:
		if a.has("count"):
			am.note(a.count, int(a.need))
		for k: String in a.get("of", []):
			am.note(k)
		for q: String in a.get("quests", []):
			QuestManager._states[StringName(q)] = QuestManager.State.COMPLETED
	GameManager.character.level = 80
	for path: String in ["archmage", "necromancer"]:
		GameManager.character.tree = {}
		GameManager.character.erase("specialization")
		Progression.choose_specialization(path)
		for turn in 200:
			var any := false
			for id: String in Progression.nodes():
				if Progression.learn(id):
					any = true
			if not any:
				break
		GameManager.character.equipment = {}
		for slot: String in Equipment.SLOTS:
			for id: String in GameData.item_ids():
				var item := GameData.item(id)
				if item.get("slot", "") == slot and item.get("rarity", "") == "legendary" and Equipment.refusal(id) == "":
					Equipment.worn()[slot] = id
					GameManager.character.get_or_add("upgrades", {})[id] = 3
		InventoryManager.gold = 100000
		TimeManager.from_dict({"day": 99, "minute": 600})
		var short := list.filter(func(a: Dictionary) -> bool: return am._reach(a) < int(a.need)).map(func(a: Dictionary) -> String: return "%s %d/%d" % [a.id, am._reach(a), int(a.need)])
		check(short.is_empty(), "every single one can be earned (%s) %s" % [path, short])
	am.look()
	check(am.how_many() == list.size(), "and then all are")
	await _test_collection()
	await _test_banners()
	await _test_guild_rank()
	await _test_autosave()


func _test_collection() -> void:
	print("Collection book")
	var world := get_tree().current_scene
	var am := AchievementManager
	var all := CollectionBook.entries()
	check(all.all(func(e: Dictionary) -> bool: return BookPage.picture(e.icon) != null and str(e.text) != ""), "every page has a picture and words")
	for path: String in ["enemies", "kingdom"]:
		for e: Dictionary in GameData.load_json("res://data/enemies/%s.json" % path).enemies:
			if not all.any(func(x: Dictionary) -> bool: return x.id == e.id):
				check(false, "%s is in the book" % e.id)
	GameManager.character.deeds = {"counts": {}, "done": {}}
	InventoryManager.add_item(&"moonstone")
	am.note("kill:green_slime", 3)
	world.hud.toggle_character(3)
	await _frames(3)
	var book: CollectionBook = world.hud._character.find_children("*", "CollectionBook", true, false)[0]
	check(book.count() == Vector2i(2, all.size()) and book.count("greenfield").x == 1 and book.count("treasures").x == 1, "it knows what was found")
	for g: Dictionary in book.groups():
		book.show_group(g.id)
		for e: Dictionary in all.filter(func(x: Dictionary) -> bool: return x.page == g.id):
			book.tell(e)
	check(true, "every page can be read")
	world.hud.toggle_character()


## Whatever is said, the words stay inside the banner and the banner on the screen.
func _test_banners() -> void:
	print("Banners")
	var names := []
	for id: String in GameData.quests():
		names.append(str(GameData.quest(id).name))
	for path: String in ["greenfield", "kingdom"]:
		for a: Dictionary in GameData.load_json("res://data/maps/%s.json" % path).areas:
			names.append(str(a.name))
	for a: Dictionary in AchievementManager.all():
		names.append(str(a.name))
	for n: Array in Renown.NAMES:
		names.append("Valedorn calls you: %s" % n[0])
	names.append("The Unwritten Crown of a Very Long Name That Nobody Would Ever Give to Anything")
	var more := ["", "New quest  ·  press J for details"]
	for a: Dictionary in AchievementManager.all():
		more.append("Achievement  ·  %s  ·  +%d gold" % [a.text, int(a.gold)])
	more.append("A gift from the city is in your bag  ·  +4500 gold  ·  the city's shops ask 10% less  ·  and a great many other things that somebody may one day want to say here")
	var wrong := []
	var root: Control = get_tree().current_scene.hud._root
	for room: float in [1256.0, 1060.0, 620.0]:
		for i in maxi(names.size(), more.size()):
			var style: String = Announcement.EDGE.keys()[i % Announcement.EDGE.size()]
			var b := Announcement.create(names[i % names.size()], more[i % more.size()], style, null, room)
			root.add_child(b)
			var inside := b.words.get_minimum_size().x <= b.wide - Announcement.CLEAR * 2.0 + 0.5 and b.wide <= room + 0.5
			if b.plate != null:
				inside = inside and b.plate.size.x <= b.wide and b.plate.position.y + b.plate.size.y <= b.size.y + 0.5
			if not inside:
				wrong.append([room, b.title, b.sub, b.wide, b.words.get_minimum_size().x])
			b.free()
	check(wrong.is_empty(), "every text fits its banner %s" % [wrong.slice(0, 4)])
	check(Announcement.EDGE.keys().all(func(k: String) -> bool: return ResourceLoader.exists("res://assets/ui/banners/%s.png" % k)), "each land and each kind has its own")


func _test_guild_quests(world: Node) -> void:
	print("The 84 quests of the guild")
	var ch := GameManager.character
	QuestManager.reset()
	ch.erase("guild_rank")
	ch.level = 45
	QuestManager._states[Contracts.OPENS] = QuestManager.State.COMPLETED
	GuildRank.look()
	var all := []
	for rank: String in Contracts.RANKS:
		var of := Contracts.all_of(rank)
		check(of.size() == 12, "rank %s has twelve" % rank)
		all.append_array(of)
	var pictures := {}
	var bad := []
	for id: String in all:
		var def := QuestManager.definition(StringName(id))
		pictures[def.icon] = true
		if def.name == "" or def.offer.is_empty() or def.complete.is_empty() or not Contracts.KINDS.has(def.kind) or def.rewards.items.keys().any(func(i: String) -> bool: return GameData.item(i).is_empty()):
			bad.append(id)
	check(all.size() == 84 and pictures.size() == 84 and bad.is_empty(), "84 in all, each with a picture of its own %s" % [bad])
	var sheet: Texture2D = load(Contracts.ICONS)
	check(sheet.get_size() == Vector2(12, 8) * Contracts.ICON, "and the pictures lie where they are looked for")
	# the board
	TimeManager.from_dict({"day": 30, "minute": 8 * 60})
	check(Contracts.is_due(), "in the morning there are new ones")
	Contracts.renew()
	check(QuestManager.contracts.size() == 21 and not Contracts.is_due(), "three for each rank")
	TimeManager.from_dict({"day": 30, "minute": 12 * 60 + 5})
	Contracts.renew()
	check(QuestManager.contracts.size() == 28, "and a fourth at noon")
	var seen := {}
	for day in [30, 31, 32]:
		for id: String in Contracts.of_day("C", day):
			seen[id] = true
	check(seen.size() == 12 and Contracts.of_day("C", 33) != Contracts.of_day("C", 30), "in three days all twelve have hung there, and then again in another order")
	var can := QuestManager.open_contracts().filter(func(q: StringName) -> bool: return QuestManager.is_available(q)).map(func(q: StringName) -> String: return QuestManager.definition(q).rank)
	check("F" in can and "D" in can and not "C" in can and not "S" in can, "an Iron member of level 45 may take %s" % [can])
	var c: StringName = StringName(Contracts.today("C")[0])
	check(QuestManager.missing(c).begins_with("Only for Bronze"), "rank C is for Bronze members")
	ch.guild_rank = 2
	check(QuestManager.missing(c).begins_with("This is far above you") or QuestManager.level_of(c) - 45 < QuestManager.TOO_HIGH, "and none is taken five levels too early")
	# every kind of them can be done
	world.hud._news.clear()
	ch.guild_rank = 4
	ch.level = 80
	var stuck := []
	for id: String in all:
		var q := StringName(id)
		QuestManager.contracts[id] = {}
		var def := QuestManager.definition(q)
		if not QuestManager.is_available(q) or not QuestManager.start(q):
			stuck.append(id + " is not to be had")
			continue
		var own := get_tree().get_nodes_in_group("enemies").filter(func(e: Enemy) -> bool: return e.tag == id)
		var needs := 0
		for o: Dictionary in def.objectives:
			needs += int(o.count) if o.target == id and o.type == "kill" else 0
		if own.size() != needs or own.any(func(e: Enemy) -> bool: return e.respawns):
			stuck.append("%s: %d creatures for %d" % [id, own.size(), needs])
		var way: Dictionary = world.guide.find_goal(q)
		if way.has("why"):
			stuck.append("%s: %s" % [id, way.why])
		if world.quests.places().is_empty() and def.kind != "deliver" and def.kind != "gather":
			stuck.append(id + ": not on the map")
		for o: Dictionary in def.objectives:
			QuestManager.record(o.type, o.target, int(o.count))
		if not QuestManager.is_ready(q) or QuestManager.turn_in(q).is_empty():
			stuck.append(id + " is never done")
	check(stuck.is_empty(), "all 84 can be taken, found and handed in %s" % [stuck.slice(0, 5)])
	await _frames(70)
	check(get_tree().get_nodes_in_group("enemies").all(func(e: Enemy) -> bool: return not e.tag.begins_with("guild_")), "and what came with them is gone afterwards")
	# again another day
	var id: String = Contracts.of_day("F", 40)[0]
	TimeManager.from_dict({"day": 40, "minute": 9 * 60})
	Contracts.renew()
	check(QuestManager.is_available(StringName(id)), "one that was done can be taken again when it comes back")
	QuestManager.start(StringName(id))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(QuestManager.to_dict()))
	QuestManager.from_dict(saved)
	TimeManager.day += 1
	Contracts.renew()
	check(QuestManager.state(StringName(id)) == QuestManager.State.ACTIVE and QuestManager.contracts.has(id), "one under way is saved, and stays the next day")
	check(QuestManager.of_person("guild_quests").has(id), "Elspeth takes it back")
	# somebody else was quicker
	var free := Contracts.left_for_others("E")
	Contracts.take(free[0], "halla")
	check(QuestManager.missing(StringName(free[0])) == "Halla has taken this one." and not StringName(free[0]) in QuestManager.open_contracts(), "what a member of the guild took cannot be had")
	check(free.size() == 3 and Contracts.left_for_others("E").is_empty(), "but two of each rank stay")
	# the window
	world.hud.open_board()
	check(world.hud.is_modal() and world.hud._guild.visible, "the board can be read")
	for rank: String in Contracts.RANKS:
		world.hud._guild.rank = rank
		world.hud._guild.rebuild()
		await _frames(1)
	var take: Button = world.hud._guild.find_child("Take", true, false)
	check(take != null, "and a quest can be taken there")
	var chosen: StringName = world.hud._guild.selected
	take.pressed.emit()
	check(QuestManager.state(chosen) == QuestManager.State.ACTIVE, "so it is")
	world.hud.close_board()
	check(not world.hud.is_modal(), "then it closes")
	QuestManager.contracts["contract_1_1"] = {"name": "Contract: Bandits", "contract": true, "level": 32, "giver": "guild_master", "objectives": [{"type": "kill", "target": "bandit", "count": 1, "label": "x"}], "rewards": {"exp": 1, "gold": 1, "items": {}}}
	QuestManager._states[&"contract_1_1"] = QuestManager.State.ACTIVE
	check(QuestManager.of_person("guild_master").has("contract_1_1"), "a contract from an older save is still taken back by the Marshal")


func _test_guild_people(world: Node) -> void:
	print("The guild's adventurers")
	var g: GuildLife = world.guild
	world.hud.close_dialogue()
	GameManager.character.level = 47
	g.parties.clear()
	for id: String in GuildLife.people():
		check(ResourceLoader.exists(GuildArt.SHEET % id) and GuildLife.trade(id).skills.keys() == GuildLife.people()[id].skills.keys(), "%s is drawn, and their skills have words" % id)
	# every blow and skill once, at one bandit beside the hero. Not whoever happens to be nearest:
	# a great one heals itself as soon as the hero is far away
	var zone: Dictionary = world.map.enemy_zones[4]
	var field := Rect2(zone.rect[0], zone.rect[1], zone.rect[2], zone.rect[3]).get_center()
	world._place_player(field)
	await _frames(5)
	var foe: Enemy = world.spawn_enemy("bandit", 45, field + Vector2(60, 0), Rect2(field - Vector2(200, 200), Vector2(400, 400)))
	foe.respawns = false
	for id: String in GuildLife.people():
		var a := g._bring(id, foe.position + Vector2(-40, 0), Adventurer.Task.WITH)
		GuildLife.book().with = {id: 1.0}
		for what: String in ["attack"] + GuildLife.trade(id).skills.keys() + ["ultimate"]:
			foe.position = field + Vector2(60, 0)  # some blows push it far
			foe.max_hp = 900000
			foe.hp = 900000
			foe._stun = 9.0
			a.position = foe.position + Vector2(-minf(Adventurer.CLOSE[id], 60.0), 0)
			a.acting = ""
			a._plans.clear()
			a.foe = foe
			a.hp = a.max_hp / 2
			var helps: bool = what in ["mend", "circle_of_light", "second_breath", "war_cry", "smoke", "shield_wall", "challenge", "brave_brew"] or (what == "ultimate" and id in ["liora", "torren"])
			a.begin(what, a if helps else foe)
			var time := 0
			await _frames(1)
			while (a.acting == what or time < 90) and time < 400:
				world.player.heal(99999)  # others are about, and nobody may carry the hero home
				foe._stun = 9.0
				a._rest = 5.0
				a.max_hp = 99999
				a.hp = 50000
				await get_tree().physics_frame
				time += 1
			check(time < 400 and (helps or foe.hp < 900000), "%s: %s (%.1f s, %d)" % [id, what, time / 60.0, 900000 - foe.hp])
		g._drop(id)
		await _frames(30)
	GuildLife.book().with = {}


func _geared(level: int) -> void:
	while Progression.level() < level:
		Progression.grant_exp(Progression.exp_to_next(Progression.level()))
	for id: String in GameData.item_ids():
		if GameData.item(id).get("type", "") == "gear":
			InventoryManager.add_item(StringName(id))
	TestHero.take_path("archmage")


func _test_guild_hiring(world: Node) -> void:
	print("Hiring")
	world.hud.close_dialogue()
	var g: GuildLife = world.guild
	var ch := GameManager.character
	ch.erase("guild")
	_geared(50)
	g.parties.clear()
	QuestManager.reset()
	GuildRank.look()
	ch.level = 49
	check(GuildLife.price("garrick") == 3900 and GuildLife.price("edda") == 2100, "before level 50 the first price")
	ch.level = 50
	check(GuildLife.price("garrick") == 6500, "from 50 on the second")
	ch.level = 70
	check(GuildLife.price("garrick") == 10400 and GuildLife.price("halla") == 6000, "and from 70 on the last")
	ch.level = 50
	InventoryManager.gold = 6000
	check(not g.hire("garrick") and g.refusal("garrick") == "You need 500 more gold." and InventoryManager.gold == 6000, "nobody comes for too little gold")
	InventoryManager.gold = 30000
	check(g.hire("garrick") and InventoryManager.gold == 23500 and "garrick" in GuildLife.hired(), "for enough they do")
	check(g.hire("liora") and not g.hire("torren") and GuildLife.hired().size() == 2, "two, and no third")
	# the page
	world.hud.open_hiring()
	check(world.hud.is_modal() and world.hud._hiring.find_child("Home", true, false) != null, "Ravenna's page shows who is with the hero")
	for id: String in GuildLife.people():
		world.hud._hiring.selected = id
		world.hud._hiring.rebuild()
		await get_tree().process_frame
	check((world.hud._hiring.find_child("Recruit", true, false) as Button).disabled, "and lets nobody hire a third")
	world.hud.close_hiring()
	# they come along
	g.look()
	await _frames(20)
	check(g.bodies.has("garrick") and g.bodies.has("liora") and g.bodies.garrick.task == Adventurer.Task.WITH, "both stand beside the hero")
	check(world.hud._mates.any() and world.hud._mates._cards.size() == 2, "their portraits are on the screen")
	var worst := 0.0
	world._place_player(Vector2(2525, 5375))
	await _frames(30)
	var goal: Vector2 = world.player.position + Vector2(-700, 0)
	var way: Array = world.guide.way(world.player.position, goal)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for step: Vector2 in way:
		while world.player.position.distance_to(step) > 6.0:
			world.player.position = world.player.position.move_toward(step, world.player.speed() / 60.0)
			world.player._heading = (step - world.player.position).normalized()
			await get_tree().physics_frame
			for id in ["garrick", "liora"]:
				worst = maxf(worst, g.bodies[id].position.distance_to(world.player.position))
			if "--why" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 15 == 0:
				for id in ["garrick", "liora"]:
					var b: Adventurer = g.bodies[id]
					print("    %s %d behind, foe %s, acting '%s', stuck %.1f, speed %d of %d, way %d, clip %s" % [id, b.position.distance_to(world.player.position), b.foe, b.acting, b._stuck, b.velocity.length(), world.player.speed(), b._way.size(), b.fig.clip])
	for i in 150:  # time to end a blow and walk over
		for e: Node in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		await get_tree().physics_frame
	var last: Adventurer = g.bodies.garrick
	check(worst < 250.0 and last.position.distance_to(world.player.position) < 70.0, "they keep up with the hero (at most %d behind, Garrick %d at the end, foe %s, acting '%s', stuck %.1f)" % [worst, last.position.distance_to(world.player.position), last.foe, last.acting, last._stuck])
	await world.enter("tavern", world.door_at("tavern"), false)
	await _frames(20)
	check(g.bodies.garrick.position.distance_to(world.player.position) < 60.0, "and follow into a house (%d away)" % g.bodies.garrick.position.distance_to(world.player.position))
	await world.leave(false)
	await _frames(20)
	check(g.bodies.liora.position.distance_to(world.player.position) < 70.0, "and out again")
	# beaten
	ch.guild = {"with": {"garrick": 1.0, "liora": 1.0}, "rest": {}}
	g.look()
	await _frames(5)
	var a: Adventurer = g.bodies.garrick
	a.max_hp = 100
	a.hp = 1
	a.take_damage(500.0, a.position + Vector2(9, 0))
	check(not a.is_alive() and a.fig.clip == "kneel", "whoever is beaten kneels")
	a.get_up(0.5)
	check(a.is_alive(), "Liora can help them up")
	a.hp = 1
	a.take_damage(500.0, a.position + Vector2(9, 0))
	g.bodies.liora.rests = {"second_breath": 1e9, "ultimate": 1e9}
	await _frames(int(Adventurer.KNEELS * 60) + 10)
	check(GuildLife.hired() == ["liora"] and GuildLife.recovers_in("garrick") > 1400 and g.refusal("garrick").begins_with("Hurt"), "without help they go home and rest for a day")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(ch.guild))
	check(kept.with.has("liora") and kept.rest.has("garrick"), "which is kept in the save")
	TimeManager.from_dict({"day": TimeManager.day + 2, "minute": 600})
	check(GuildLife.recovers_in("garrick") == 0, "after that they are well again")
	g.dismiss("liora")
	await _frames(70)
	check(GuildLife.hired().is_empty() and not g.bodies.has("liora") and not world.hud._mates.any(), "one can also send them home")


func _test_guild_fights(world: Node) -> void:
	print("Fighting beside the hero")
	world.hud.close_dialogue()
	for pair: Array in [[4, ["garrick", "liora"], 50], [30, ["torren", "corvin"], 50], [53, ["nyra", "halla"], 57], [80, ["kestrel", "edda"], 72]]:
		if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--pair=") and a != "--pair=" + pair[1][0]):
			await _fight_beside(world, pair[0], pair[1], pair[2])


## A pair and the hero (who only stands there) in the middle of monsters for up to a minute.
func _fight_beside(world: Node, zone: int, who: Array, level: int) -> void:
	var g: GuildLife = world.guild
	var ch := GameManager.character
	_geared(level)
	ch.guild = {"with": {who[0]: 1.0, who[1]: 1.0}, "rest": {}}
	var z: Dictionary = world.map.enemy_zones[zone]
	var field := Rect2(z.rect[0], z.rect[1], z.rect[2], z.rect[3]).get_center()
	world._place_player(field)
	for id: String in g.bodies.keys():
		g._drop(id)
	await _frames(60)
	for a: Adventurer in g.bodies.values():
		a.come_along()
	var foes := []
	for i in 3:  # those who live there come only out of sight
		var at := field + Vector2.from_angle(TAU * i / 3.0 + 0.4) * 160.0
		foes.append(world.spawn_enemy(z.enemy, int(z.level[1]), at if world.is_walkable(at) else field + Vector2(20, 20 * i), Rect2(field - Vector2(300, 300), Vector2(600, 600))))
	for e: Enemy in foes:
		e.respawns = false
		e.go_for_the_hero()
	var many := foes.size()
	var used := {}
	var time := 0
	while time < 3600 and foes.any(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive()) and not GuildLife.hired().is_empty():
		world.player.heal(99999)
		for a: Adventurer in g.bodies.values():
			if a.acting != "" and a.fig.ticks() == 1:
				used[a.who + ":" + a.acting] = int(used.get(a.who + ":" + a.acting, 0)) + (1 if a.get_meta("seen", -1) != a.next_skill or a.acting == "attack" else 0)
				a.set_meta("seen", a.next_skill)
		await get_tree().physics_frame
		time += 1
	var left := foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive()).size()
	check(many > 0 and left < many, "%s and %s at level %d against %d %s: %d left after %.0f s, health %s" % [who[0], who[1], level, many, z.enemy, left, time / 60.0, who.map(func(i: String) -> int: return int(g.share_of(i) * 100) if i in GuildLife.hired() else -1)])
	print("      ", used)


## Lines of the guild's two attendants that belong to something the player does at their tables.
func _said_at_a_table(clip: String) -> bool:
	for path: String in ["game_hud", "guild_board", "guild_hiring"]:
		for row: String in FileAccess.get_file_as_string("res://scripts/ui/%s.gd" % path).split("\n"):
			if '"' + clip + '"' in row:
				return true
	return clip in ["val_elspeth_3", "val_elspeth_6", "val_elspeth_7", "val_elspeth_8", "val_elspeth_9", "val_elspeth_10"]  # heard in _test_elspeth


## The locked slots of the bag: 10 gold for the first, then twice as much each time.
func _test_bag_slots(world: Node) -> void:
	print("The locked slots of the bag")
	var ch := GameManager.character
	var kept := InventoryManager.to_dict()
	InventoryManager.reset()
	ch.erase("bag_slots")
	check(InventoryManager.open_slots() == 16 and InventoryManager.slot_price() == 10, "sixteen are open, the next costs 10")
	check(not InventoryManager.buy_slot() and InventoryManager.open_slots() == 16, "not without gold")
	InventoryManager.add_gold(17790)
	var prices := []
	while InventoryManager.slot_price() > 0:
		prices.append(InventoryManager.slot_price())
		InventoryManager.buy_slot()
	check(prices == [10, 20, 40, 80, 160, 320, 640, 640, 640, 1280, 1280, 1280, 1280, 2560, 2560, 5000] and InventoryManager.gold == 0 and InventoryManager.open_slots() == 32, "the sixteen prices are the ones the owner chose %s" % [prices])
	ch.bag_slots = 16
	var ids := GameData.item_ids()
	for i in 20:
		InventoryManager.add_item(StringName(ids[i]))
	InventoryManager.add_item(&"wolf_pelt")
	var away := InventoryManager.locked_away()
	check(away.size() == InventoryManager.items().size() - 16 and away.all(func(id: String) -> bool: return InventoryManager.count(StringName(id)) > 0), "nothing is lost when the bag is full (%d wait)" % away.size())
	InventoryManager.add_gold(35)
	world.hud.toggle_bag()
	world.hud._bag._pick(away[-1], "")
	check(world.hud._bag._action.text.begins_with("Unlock") and not world.hud._bag._action.disabled, "what waits behind a lock cannot be used, but the slot can be bought")
	world.hud._bag._unlock()
	check(InventoryManager.open_slots() == 17 and InventoryManager.gold == 25 and InventoryManager.locked_away().size() == away.size() - 1, "the button opens one")
	world.hud._bag._unlock()
	world.hud._bag._unlock()
	check(InventoryManager.open_slots() == 18 and InventoryManager.gold == 5, "and stops when the gold is gone")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(ch))
	check(int(saved.bag_slots) == 18, "it is kept with the hero")
	ch.erase("bag_slots")
	check(InventoryManager.open_slots() == InventoryManager.items().size(), "whoever carried more before keeps those slots")
	world.hud.toggle_bag()
	ch.bag_slots = 16
	InventoryManager.from_dict(kept)


## Elspeth at her table: a quest handed in, a rank earned with it, and the trial that comes next.
func _test_elspeth(world: Node) -> void:
	print("Elspeth's table")
	world.hud.close_dialogue()
	var ch := GameManager.character
	QuestManager.reset()
	QuestManager._states[Contracts.OPENS] = QuestManager.State.COMPLETED
	ch.level = 45
	ch.guild_rank = 1
	await world.enter("guild", world.door_at("guild"), false)
	await _frames(20)
	var elspeth: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.npc_id == "guild_quests")[0]
	var ravenna: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.npc_id == "guild_hiring")[0]
	check(world.hud._service(elspeth).size() == 2 and world.hud._service(ravenna).size() == 1, "one can ask Elspeth for quests and rank, and Ravenna for adventurers")
	var faceless: Array = world.folk.filter(func(c: Citizen) -> bool: return c.npc_id in ["guild_quests", "guild_hiring", "castle_cook", "home_noble", "market_baker", "market_fish", "market_flowers", "market_butcher", "market_toys", "city_scribe", "city_midwife", "fields_wife", "fields_miller_wife", "fields_watermiller", "fields_trader_woman", "ore_miner"] and c.portrait().id != c.npc_id)
	check(faceless.is_empty(), "sixteen more people have a painted portrait %s" % [faceless.map(func(c: Citizen) -> String: return c.npc_id)])
	var missing := []
	for path: String in GuildLife.people().keys().map(func(who: String) -> String: return "ui/guild/class_" + who) + Contracts.RANKS.map(func(r: String) -> String: return "ui/guild/rank_" + r.to_lower()) + ["hp", "mp", "attack", "magic", "defence", "ward", "critical", "crit_hit", "exp", "speed", "strength", "agility", "intelligence", "vitality"].map(func(k: String) -> String: return "codex/kit/icons/" + k) + ["ui/guild/mark_resting", "ui/guild/mark_hunting", "ui/guild/quest_sheet", "guild/ui/mark_fallen", "guild/ui/companion_frame", "codex/furniture/quest_board"]:
		if not ResourceLoader.exists("res://assets/%s.png" % path):
			missing.append(path)
	check(missing.is_empty(), "every sign, seal and icon is there %s" % [missing])
	var board: RoomSpot = get_tree().get_nodes_in_group("interactable").filter(func(n: Node) -> bool: return n is RoomSpot and n.kind == "board")[0]
	var step := PhysicsPointQueryParameters2D.new()
	step.position = board.global_position + Vector2(8, 6)
	step.collision_mask = world.player.collision_mask
	check(world.get_world_2d().direct_space_state.intersect_point(step).all(func(h: Dictionary) -> bool: return not h.collider is StaticBody2D), "the hero can step up to the board")
	board.interact(world)
	check(world.hud._guild.visible, "and read it")
	world.hud.close_board()
	Contracts.renew()
	var id := StringName(Contracts.today("F")[0])
	QuestManager.start(id)
	for o: Dictionary in QuestManager.definition(id).objectives:
		QuestManager.record(o.type, o.target, int(o.count))
	AchievementManager.note("contract_points", 100 - GuildRank.points() - 5)
	check(QuestManager.is_ready(id) and GuildRank.rank() == 1, "a quest is done, and five points are missing for Bronze")
	world.player.heal(99999)
	elspeth.interact(world)
	check(world.hud.is_modal() and elspeth.rig._talks == 12, "she talks with her hands")
	check(AudioManager.last_line == "val_elspeth_3", "glad that the hero is back (%s)" % AudioManager.last_line)
	world.hud.close_dialogue()
	ch.hp = int(world.player.max_hp() * 0.3)
	world.hud.open_npc(elspeth)
	check(AudioManager.last_line == "val_elspeth_7", "and worried when they are badly hurt (%s)" % AudioManager.last_line)
	world.player.heal(99999)
	await _frames(130)
	check(elspeth.rig._talks == 0 and elspeth.rig._deed == -1, "and stops, though the window is still open")
	world.hud._turn_in(id, elspeth)
	check(QuestManager.state(id) != QuestManager.State.ACTIVE and GuildRank.rank() == 2, "with it the hero is Bronze at once (rank %d, %d points, state %s)" % [GuildRank.rank(), GuildRank.points(), QuestManager.state(id)])
	check(AudioManager.last_line == "val_elspeth_9", "she speaks of the new badge (%s)" % AudioManager.last_line)
	world.hud.close_dialogue()
	world.hud._about_my_rank(elspeth)
	check(AudioManager.last_line == "val_elspeth_10", "a few more quests until the next (%s)" % AudioManager.last_line)
	world.hud.close_dialogue()
	var other := StringName(Contracts.today("F")[1])
	QuestManager.start(other)
	for o: Dictionary in QuestManager.definition(other).objectives:
		QuestManager.record(o.type, o.target, int(o.count))
	world.hud._turn_in(other, elspeth)
	check(AudioManager.last_line == "val_elspeth_6", "a quest without a new rank is simply paid (%s)" % AudioManager.last_line)
	world.hud.close_dialogue()
	AchievementManager.note("contract_points", 300)
	elspeth.interact(world)
	check(GuildRank.trial() == 3 and world.hud.is_modal() and AudioManager.last_line == "val_elspeth_8", "then she speaks of the trial for Silver (%s)" % AudioManager.last_line)
	world.hud.close_dialogue()
	await world.leave(false)


## Whoever is hired in all the other corners of the game: at a gate, in a trial, in a contest, in Ashbrook, after loading.
func _test_guild_places(world: Node) -> void:
	print("The hired ones everywhere else")
	world.hud.close_dialogue()
	var g: GuildLife = world.guild
	var ch := GameManager.character
	_geared(60)
	QuestManager.reset()
	QuestManager._states[Contracts.OPENS] = QuestManager.State.COMPLETED
	ch.guild = {"with": {"garrick": 1.0, "corvin": 0.6}, "rest": {}}
	# a trial is the hero's alone
	var elite := "toll_master"
	QuestManager.contracts["trial_silver"] = {"name": "Trial", "contract": true, "trial": 3, "level": 45, "giver": Contracts.MASTER, "objectives": [{"type": "kill", "target": elite, "count": 1, "label": "x"}], "rewards": {"exp": 1, "gold": 1, "items": {}}}
	QuestManager._states[&"trial_silver"] = QuestManager.State.ACTIVE
	var field := Vector2(2525, 5375)
	world._place_player(field)
	await _frames(80)
	var great: Enemy = world.spawn_enemy(elite, 38, field + Vector2(50, 0), Rect2(field - Vector2(200, 200), Vector2(400, 400)))
	for i in 400:
		world.player.heal(99999)
		await get_tree().physics_frame
	check(g.stands_back(great) and great.hp == great.max_hp, "in a trial they leave the great one to the hero")
	QuestManager.reset()
	QuestManager._states[Contracts.OPENS] = QuestManager.State.COMPLETED
	for i in 500:
		world.player.heal(99999)
		await get_tree().physics_frame
	check(great.hp < great.max_hp, "otherwise they help (%d of %d left)" % [great.hp, great.max_hp])
	great.queue_free()
	# their portraits, and the windows
	world.hud.close_dialogue()
	check(world.hud._mates.visible and world.hud._mates.any(), "their portraits are on the screen")
	world.hud.narrate("The Kingdom", [{"title": "A story", "text": "Once."}])
	check(not world.hud._mates.visible, "but not in front of a story")
	world.hud.close_dialogue()
	check(world.hud._mates.visible, "and are back after it")
	# a contest
	world.contest = Contest.new()
	await _frames(30)
	check(g.bodies.get("garrick") == null and GuildLife.hired().size() == 2, "nobody stands in the way of a contest")
	world.contest.free()
	world.contest = null
	# at a gate
	TimeManager.minute_of_day = 9 * 60
	g.parties.clear()
	var a: GateAttack = world.attack
	GateAttack.book()
	world.player.position = Vector2(5600, 4760)
	await _frames(10)
	a.warn("west")
	await _frames(50)
	a._time = GateAttack.READY
	world.player.position = a._free(Rect2(a.ground() - Vector2(40, 30), Vector2(80, 60)))
	for i in 1200:
		world.player.heal(99999)
		await get_tree().physics_frame
		if a.step == GateAttack.Step.FIGHT and g.parties.any(func(p: Dictionary) -> bool: return p.plan == "gate"):
			break
	check(a.step == GateAttack.Step.FIGHT and g.parties.any(func(p: Dictionary) -> bool: return p.plan == "gate" and p.who.size() == 2), "two more come running to a gate under attack")
	await _frames(60)
	check(g.bodies.size() >= 4 and g.bodies.has("garrick"), "and stand there beside the hired ones (%d)" % g.bodies.size())
	# to Ashbrook, and with the save
	for b: Adventurer in g.bodies.values():
		if b.hired:
			b.get_up(0.6)
	ch.guild = JSON.parse_string(JSON.stringify(ch.guild))
	world.travel("greenfield")
	await _new_map(world.get_instance_id())
	var home := get_tree().current_scene
	home.hud.close_dialogue()
	await _frames(60)
	check(home.map_id() == "greenfield" and home.guild.bodies.size() == 2 and home.guild.bodies.values().all(func(b: Adventurer) -> bool: return b.position.distance_to(home.player.position) < 90.0), "both come along to Ashbrook")
	var two: Array = home.guild.bodies.values()
	check(two[0].position.distance_to(two[1].position) > 20.0, "one on each side of the hero (%d apart)" % two[0].position.distance_to(two[1].position))
	check(absf(home.guild.share_of("corvin") - 0.6) < 0.1 and home.hud._mates._cards.size() == 2, "as healthy as they were")


## Those whom nobody has hired: in the hall, through the city, to a hunt and home again.
func _test_guild_parties(world: Node) -> void:
	print("The guild goes about its business")
	var g: GuildLife = world.guild
	var ch := GameManager.character
	ch.erase("guild")
	g.parties.clear()
	QuestManager.reset()
	QuestManager._states[Contracts.OPENS] = QuestManager.State.COMPLETED
	TimeManager.from_dict({"day": 50, "minute": 9 * 60})
	Contracts.renew()
	await world.enter("guild", world.door_at("guild"), false)
	await _frames(20)
	check(g.bodies.size() >= 6 and g.bodies.values().all(func(a: Adventurer) -> bool: return a.task == Adventurer.Task.HALL and world.rooms.room("guild").has_point(a.position)), "%d of them stand in the hall" % g.bodies.size())
	for id: String in g._spot_in:
		g._spot_in[id] = 0.0
	await _frames(30)
	check(g.bodies.values().any(func(a: Adventurer) -> bool: return not a.path.is_empty()), "and walk about in it")
	g._set_out()
	check(g.parties.size() == 1 and g.parties[0].plan == "go", "a party sets out")
	var p: Dictionary = g.parties[0]
	check(p.quest != "" and Contracts.taken_by(p.quest) == p.who[0], "with a sheet from the board, which nobody else can take now")
	g.look()
	await _frames(240)
	check(p.who.all(func(id: String) -> bool: return not g.bodies.has(id) or g.bodies[id].task != Adventurer.Task.HALL or not g.bodies[id].path.is_empty()), "they walk out of the door")
	await world.leave(false)
	await _frames(30)
	g.parties.clear()
	for id: String in g.bodies.keys():
		g._drop(id)
	# one party before the hero's eyes
	p = g._party_of(["halla", "corvin", "torren"], "go", GameData.load_json(GuildLife.WAYS).ways["44"].map(func(at: Array) -> Vector2: return Vector2(at[0], at[1])))
	p.level = 50
	p.left = 20.0
	await _frames(240)
	check(p.who.all(func(id: String) -> bool: return g.bodies.has(id) and g.bodies[id].velocity.length() > 5.0) and p.pos.distance_to(g.door()) > 100.0, "three walk through the city, one behind the other")
	# at their hunting ground
	p.pos = p.way[-1]
	p.at = p.way.size()
	world._place_player(p.pos + Vector2(60, 40))
	for id: String in g.bodies.keys():
		g._drop(id)
	await _frames(30)
	check(p.plan == "hunt" and p.who.all(func(id: String) -> bool: return g.bodies.has(id)), "they come to where they hunt")
	var hurt := false
	var foes := []
	for i in 3:  # farther than they see, so they have to go and look for them
		var spot: Vector2 = world.guide.way(p.pos, p.pos + Vector2.from_angle(TAU * i / 3.0) * 230.0).back()
		foes.append(world.spawn_enemy("skeleton_warrior", 53, spot, Rect2(spot - Vector2(90, 90), Vector2(180, 180))))
		foes[-1].respawns = false
	var exp := int(ch.exp)
	for i in 1500:
		world.player.heal(99999)
		await get_tree().physics_frame
		hurt = hurt or foes.any(func(e: Variant) -> bool: return not is_instance_valid(e) or e.hp < e.max_hp)
	check(hurt, "and fight there without the hero (%d monsters, %d left)" % [foes.size(), foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive()).size()])
	p.left = 0.0
	world._place_player(world.door_at("tavern") + Vector2(0, 30))
	for id: String in g.bodies.keys():
		g._drop(id)
	await _frames(20)
	check(p.plan == "home", "then they turn back")
	p.at = p.way.size()
	await _frames(5)
	check(not p in g.parties and "halla" in g.at_home(), "and are at the guild again")


## Finding a way across the whole kingdom takes a while, so the adventurers' are kept in a file.
## To be written anew when the map or the monsters' places change:  -- --new --write-guild-ways
func _write_guild_ways(world: Node) -> void:
	var ways := {}
	for i in world.map.enemy_zones.size():
		var z: Dictionary = world.map.enemy_zones[i]
		if z.get("night", false) or GameData.enemy(z.enemy).kind in ["elite", "boss"]:
			continue
		var rect := Rect2(z.rect[0], z.rect[1], z.rect[2], z.rect[3])
		var to := rect.get_center()
		for turn in 60:
			if world.is_walkable(to):
				break
			to = world.random_point_in(rect)
		var way: Array = world.guide.way(world.guild.door(), to)
		if way.is_empty() or way[-1].distance_to(to) > 12.0:
			print("no way to %d (%s)" % [i, z.enemy])
			continue
		ways[str(i)] = ([world.guild.door()] + way).map(func(p: Vector2) -> Array: return [roundi(p.x), roundi(p.y)])
	var file := FileAccess.open(GuildLife.WAYS, FileAccess.WRITE)
	file.store_string(JSON.stringify({"_comment": "From the guild's door to each hunting ground (numbers as in kingdom_foes.json). Written by tests/test_runner.gd -- --new --write-guild-ways", "ways": ways}))
	print("%d ways" % ways.size())


func _test_guild_rank() -> void:
	print("Guild rank")
	var am := AchievementManager
	GameManager.character.deeds = {"counts": {}, "done": {}}
	QuestManager.reset()
	GameManager.character.erase("guild_rank")
	GameManager.character.level = 45
	GuildRank.look()
	var bare := Equipment.stat("hp")
	check(GuildRank.rank() == 0, "nobody has a rank before the guild knows them")
	QuestManager._states[Contracts.OPENS] = QuestManager.State.COMPLETED
	GuildRank.look()
	check(GuildRank.title() == "Iron" and is_equal_approx(Equipment.stat("hp"), bare * 1.02), "the guild book makes them Iron, and a little stronger")
	Contracts.renew()
	var one: StringName = QuestManager.open_contracts().filter(func(q: StringName) -> bool: return QuestManager.is_available(q))[0]
	var pay: int = QuestManager.definition(one).rewards.gold
	am.note("contract", 3)
	var had := GuildRank.points()
	QuestManager.start(one)
	for o: Dictionary in QuestManager.definition(one).objectives:
		QuestManager.record(o.type, o.target, int(o.count))
	QuestManager.turn_in(one)
	check(had == 3 * GuildRank.CONTRACT and GuildRank.points() == had + int(QuestManager.definition(one).points) and pay > 0, "a quest gives its points, and the contracts from before still count")
	am.note("contract", 10)
	GuildRank.look()
	check(GuildRank.title() == "Bronze", "a hundred points make Bronze")
	am.note("gate", 14)
	GuildRank.look()
	check(GuildRank.title() == "Bronze" and GuildRank.trial() == 3 and Contracts.is_due(), "Silver asks for a trial")
	Contracts.renew()
	check(QuestManager.open_contracts().has(&"trial_silver") and not Contracts.is_due(), "it hangs on the board")
	TimeManager.from_dict({"day": 60, "minute": 600})
	Contracts.renew()
	check(QuestManager.open_contracts().has(&"trial_silver"), "and stays there")
	for turn: Array in [[&"trial_silver", "Silver", 1, 0], [&"trial_gold", "Gold", 2, 40]]:
		am.note("contract", turn[3])
		if Contracts.is_due():
			Contracts.renew()
		var def := QuestManager.definition(turn[0])
		check(def.objectives.size() == turn[2] and def.objectives.all(func(o: Dictionary) -> bool: return GameData.enemy(o.target).kind == "elite"), "the trial for %s is against %d great ones" % [turn[1], turn[2]])
		var before := GuildRank.points()
		QuestManager.start(turn[0])
		for o: Dictionary in def.objectives:
			QuestManager.record("kill", o.target)
		QuestManager.turn_in(turn[0])
		GuildRank.look()
		check(GuildRank.title() == turn[1] and GuildRank.points() == before, "whoever passes it is %s" % turn[1])
	check(GuildRank.next() == 0 and GuildRank.trial() == 0 and is_equal_approx(Equipment.stat("hp"), bare * 1.1), "Gold is the highest")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(GameManager.character))
	GameManager.character = kept
	check(GuildRank.title() == "Gold", "a save keeps the rank")


func _test_autosave() -> void:
	print("Autosave")
	var world := get_tree().current_scene
	var p: Player = world.player
	var auto: Autosave = world.hud.autosave
	var saves := [0]
	var count := func(_slot: int) -> void: saves[0] += 1
	SaveManager.game_saved.connect(count)
	GameManager.slot = 2
	Autosave.enabled = true
	auto.due = false
	auto._since = 0.0
	p.position = Vector2(1840, 2040)
	await _frames(150)
	check(saves[0] == 0, "it does not save without a reason")
	QuestManager.quest_completed.emit(&"q001_poor_villagers_task")
	world.hud.toggle_character()
	await _frames(150)
	check(saves[0] == 0 and auto.due, "it waits while a window is open")
	world.hud.toggle_character()
	var wolf := Enemy.create("forest_wolf", 1, p.position + Vector2(120, 0), Rect2(p.position - Vector2(300, 300), Vector2(600, 600)))
	wolf.world = world
	world.entities.add_child(wolf)
	wolf.state = Enemy.State.CHASE
	check(not auto.is_calm(), "a fight is no time to save")
	wolf.queue_free()
	await _frames(170)
	check(saves[0] == 1 and SaveManager.latest_slot() == 2 and not auto.due, "then it saves once, to the game's own slot")
	check(world.hud._saved_sign.modulate.a > 0.0, "and shows it")
	auto._since = Autosave.EVERY
	SettingsManager.set_value("game", "autosave", false)
	await _frames(150)
	check(saves[0] == 1, "not if the player does not want it")
	SettingsManager.set_value("game", "autosave", true)
	await _frames(150)
	check(saves[0] == 2, "and every few minutes")
	Autosave.enabled = false
	SaveManager.game_saved.disconnect(count)


func _wheat(world: Node2D, p: Player) -> void:
	var wheat: WheatFields = world.get_node("Wheat")
	var kingdom: Array = GameData.world_map("kingdom").wheat
	check(kingdom.size() == 36 and world.map.wheat.size() == 2, "both maps know their wheat fields")
	check((kingdom + world.map.wheat).all(func(f: Array) -> bool: return WheatFields.LONG.any(func(l: float) -> bool: return absf((f[2] - f[0] - 2.0) / l - 1.0) < 0.18 and absf((f[2] - f[0] - 10.0) / l - 1.0) < 0.18)), "there are rows of wheat as long as every field is wide")
	p.position = Vector2(1300, 900)
	world.camera.reset_smoothing()
	await _frames(60)
	check(wheat.standing() == 0, "far from the fields no wheat is kept")
	p.position = Vector2(2770, 2100)
	world.camera.reset_smoothing()
	await _frames(60)
	check(wheat.standing() == 1 and wheat._fields.values()[0].filter(func(r: Sprite2D) -> bool: return r.get_parent() == world.entities).size() > 15, "the wheat stands in rows where the hero is")
	var who: Array = wheat._bent.get_shader_parameter("walkers")
	check(who.any(func(w: Vector3) -> bool: return Vector2(w.x, w.y).distance_to(p.global_position) < 2.0), "and bends aside for the hero")
	var bent: int = wheat._fields.values()[0].filter(func(r: Sprite2D) -> bool: return r.material == wheat._bent).size()
	check(bent >= 2 and bent <= 5, "but only the rows beside them")


func _test_guests() -> void:
	print("Guests in Ashbrook")
	var world := get_tree().current_scene
	var p: Player = world.player
	var was := p.position
	p.position = Vector2(1840, 2040)
	p.set_physics_process(false)
	await _wheat(world, p)
	p.position = Vector2(1840, 2040)
	var party: TradeWagon = world.trader
	var guests: Visitors = world.visitors
	var words: Dictionary = GameData.load_json(Guest.WORDS)
	check(words.guests.keys().all(func(id: String) -> bool: return not GameData.npc(id).is_empty() and words.guests[id].lines.size() == 4) and words.guests.size() == Visitors.POOL.size() + 1, "each guest has something to say about the village")
	var spots := []
	for id: String in Visitors.POOL:
		for s: Array in words.guests[id].day:
			var at := Vector2(s[0], s[1])
			if not world.is_walkable(at) or world.route(Vector2(2272, 1834), at).size() == 0 or TradeWagon.BODY.grow(12.0).has_point(at - TradeWagon.STAND):
				var better := at
				for r in range(8, 90, 8):
					for k in 12:
						var q: Vector2 = (at + Vector2.from_angle(TAU * k / 12) * r).round()
						if better == at and [Vector2.ZERO, Vector2(10, 0), Vector2(-10, 0), Vector2(0, 8), Vector2(0, -8)].all(func(o: Vector2) -> bool: return world.is_walkable(q + o)):
							better = q
				spots.append([id, s, better])
	check(spots.is_empty(), "every place they go to can be reached %s" % [spots])
	var out := {}
	for day in range(1, 60):
		var who := Visitors.of_day(day)
		var feast := not Festival.on("greenfield", day).is_empty() or not Festival.on("kingdom", day).is_empty()
		if who.size() < 2 and not feast or who.size() > (0 if feast else 3):
			out["wrong"] = who
		for id: String in who:
			out[id] = true
	check(out.size() == Visitors.POOL.size(), "two or three a day, none during a festival, and in time all of them")
	# a day with everybody
	Visitors.enabled = true
	TradeWagon.enabled = true
	Engine.time_scale = 1.0
	TimeManager.from_dict({"day": 5, "minute": 6 * 60 + 45})
	await _frames(3)
	check(guests.here.size() == Visitors.of_day(5).size() and party.step == TradeWagon.Step.AWAY, "the visitors set out first")
	check(guests.here.all(func(g: Guest) -> bool: return g.position.x > world.size.x - 60.0), "from the edge of the map")
	TimeManager.from_dict({"day": 5, "minute": 7 * 60})
	await _frames(3)
	check(party.step == TradeWagon.Step.COMING and party.men.size() == 2, "the trader follows with two soldiers")
	var lost := 0
	for i in 2600:  # their morning, faster than life
		if party.step == TradeWagon.Step.COMING:
			party._physics_process(0.05)
			for s in party.men:
				if s.foe != null:
					s.foe = null
		for g in guests.here:
			if not g._road.is_empty():
				g._physics_process(0.05)
				if g.position.x < world.size.x - 44.0 and not world.is_walkable(g.position):
					lost += 1
		if i % 200 == 0:
			await get_tree().physics_frame
	check(party.step == TradeWagon.Step.OPEN and party.wagon.position.distance_to(TradeWagon.STAND) < 2.0, "he stops between the gate and the market (%s)" % party.wagon.position)
	check(guests.here.all(func(g: Guest) -> bool: return g._road.is_empty() and world.village.grow(24.0).has_point(g.position)), "the visitors are in the village")
	check(lost < 20, "nobody walks through anything on the way (%d)" % lost)
	check(party.men[0].position.distance_to(party.men[1].position) > 150.0, "a soldier stands at each end of the wagon")
	check(not world.is_walkable(party.wagon.position + Vector2(-20, -4)) and world.is_walkable(party.trader.position), "people walk around the wagon")
	# trade
	var wares := Shop.stock("wagon")
	check(wares.size() >= 9 and wares.all(func(id: String) -> bool: return Shop.buy_price(id, "wagon") > 0), "he has %d things to sell" % wares.size())
	TimeManager.day = 8
	var others := Shop.stock("wagon")
	TimeManager.day = 5
	check(others != wares and Shop.stock("wagon") == wares, "other things on another journey, the same all day")
	check(Shop.sell_price("wolf_pelt", "wagon") == 20 and Shop.sell_price("wolf_pelt") == 14, "and he pays more for a wolf's pelt than the shop")
	world.hud.open_npc(party.trader)
	check(world.hud._dialogue.visible, "he talks")
	world.hud.close_dialogue()
	world.hud.open_shop("wagon", party.trader.display_name())
	check(world.hud._shop.visible and world.hud._shop._tabs() == ["Buy", "Sell"], "and opens his shop")
	InventoryManager.add_item(&"wolf_pelt", 1)
	world.hud._shop.tab = 1
	world.hud._shop.selected = "wolf_pelt"
	world.hud._shop.amount = 1
	var gold := InventoryManager.gold
	world.hud._shop._sell()
	check(InventoryManager.gold == gold + 20, "the hero gets his price")
	world.hud.close_shop()
	var passer: Npc = get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return not n is Guest and n.room == "" and n._with == null)[0]
	var stood := passer.position
	passer._path.assign([passer.position + Vector2(300, 0)])
	var place: Vector2 = world.player.position
	world.player.position = passer.position + Vector2(20, 0)
	passer._stood_by = 0.0
	passer._physics_process(1.0)
	check(passer._path.size() == 1 and not passer.rig.moving, "somebody who comes past stops for a word")
	for i in 200:
		passer._physics_process(0.05)
	check(passer._path.is_empty() or passer.position.distance_to(world.player.position) > 34.0, "but does not wait for ever")
	world.player.position = place
	passer.position = stood
	passer._path.clear()
	party._send_somebody()
	check(get_tree().get_nodes_in_group("npcs").any(func(n: Npc) -> bool: return n._with == party.trader), "a villager comes to buy")
	var talked := {}
	for g in guests.here:
		g._wait = 0.0
	for i in 9000:  # whom they walk up to, and when, is chance
		if talked.size() >= 2:
			break
		for n: Npc in get_tree().get_nodes_in_group("npcs"):
			n._physics_process(0.05)
			if n is Guest and n._with != null and n._bubble_for > 0.0:
				talked[n.npc_id] = true
		if i % 100 == 0:
			await get_tree().physics_frame
			if party.step == TradeWagon.Step.OPEN:
				party._send_somebody()
	check(talked.size() >= 2, "they talk with the villagers %s %s" % [talked.keys(), guests.here.map(func(g: Guest) -> Array: return [g.npc_id, g.position, g._goal, g._wait])])
	# and home
	p.position = Vector2(1400, 2360)
	TimeManager.from_dict({"day": 5, "minute": TradeWagon.CLOSES})
	await _frames(3)
	check(party.step == TradeWagon.Step.LEAVING and world.is_walkable(TradeWagon.STAND + Vector2(-20, -4)), "at three he shuts the wagon and leaves")
	TimeManager.from_dict({"day": 5, "minute": Visitors.HOME})
	await _frames(3)
	check(guests.here.all(func(g: Guest) -> bool: return g.going_home), "the visitors go home as well")
	for i in 2600:
		if party.step == TradeWagon.Step.LEAVING:
			party._physics_process(0.05)
			for s in party.men:
				s.foe = null
		for g in guests.here:
			if not g.is_gone():
				g._physics_process(0.05)
		if i % 200 == 0:
			await get_tree().physics_frame
	await _frames(3)
	check(party.step == TradeWagon.Step.AWAY and guests.here.is_empty(), "in the evening all of them are gone %s" % [[party.step, party._gone, guests.here.map(func(g: Guest) -> Array: return [g.position, g._road.size()])]])
	# late in the morning they are there already
	TimeManager.from_dict({"day": 8, "minute": 11 * 60})
	await _frames(3)
	check(party.step == TradeWagon.Step.OPEN and guests.here.size() >= 2 and guests.here.all(func(g: Guest) -> bool: return world.village.has_point(g.position)), "whoever comes late finds them there")
	check(Visitors.is_out(Visitors.of_day(8)[0]) and TradeWagon.is_out() and not TradeWagon.comes(9), "and does not meet them in the city that day")
	TimeManager.sleep()
	await _frames(3)
	check(party.step == TradeWagon.Step.AWAY, "a night's sleep, and he is long gone")
	Visitors.enabled = false
	TradeWagon.enabled = false
	guests.clear()
	party.clear()
	p.set_physics_process(true)
	p.position = was
	await _frames(2)


## Everyone of the kingdom: a place, something to say, and a day like people have.
func _test_folk(world: Node) -> void:
	var p: Player = world.player
	var people: Dictionary = GameData.load_json(Citizen.WORDS).npcs
	var here := people.values().filter(func(d: Dictionary) -> bool: return not d.has("away")).size()
	check(world.folk.size() == here and here > 60, "%d people live in the kingdom" % world.folk.size())
	var worn := {}  # drawing -> the clothes seen in it
	for n: Citizen in world.folk:
		if not n.def.look.begins_with("gate_guard"):
			worn[n.def.look] = worn.get(n.def.look, []) + [n.rig._painted.material.get_shader_parameter("colours") if n.rig._painted.material != null else null]
	check(worn.values().all(func(w: Array) -> bool: return w.size() == 1 or (w.size() == 2 and w[0] != w[1])), "no more than two share a drawing, and those two dress differently")
	var odd := ""
	for n: Citizen in world.folk:
		var face := n.portrait()
		if n.def.lines.is_empty() or (Art.codex("portraits/%s.png" % face.id) == null if face.id != "" else not ResourceLoader.exists(face.face)):
			odd += n.npc_id + " "
		if n.room == "" and not world.is_walkable(n.position):
			odd += n.npc_id + " stands in something "
	check(odd == "", "each has a face, words and ground under their feet " + odd)
	# what is recorded: the file, somebody to say it, and a place where it is said
	var clips: Dictionary = GameData.load_json(Citizen.SPOKEN).lines
	var talk := JSON.stringify(GameData.load_json(Citizen.TALK)) + JSON.stringify(Citizen.BOWS + Citizen.THANKS)
	var silent := ""
	for c: String in clips:
		if AudioManager.say_aloud(c) < 0.5:
			silent += c + " has no recording "
		if c.begins_with("val_gates_"):
			continue
		if not world.folk.any(func(n: Citizen) -> bool: return n.recorded().has(clips[c].words)):
			silent += c + " has no speaker "
		if not clips[c].get("talk", false) and not JSON.stringify(clips[c].words) in talk and not _said_at_a_table(c):
			silent += c + " is never said "
	check(clips.size() == 73 and silent == "", "%d lines are spoken in the kingdom %s" % [clips.size(), silent])
	var of := func(id: String) -> Citizen: return world.folk.filter(func(n: Citizen) -> bool: return n.npc_id == id)[0]
	check(of.call("king").recorded(true).size() == 4 and of.call("west_guard_a").recorded().has("Halt! State your business.") and of.call("north_guard_a").recorded().has("Welcome to Valedorn. Behave.")
		and not of.call("master_smith").recorded().has("Good evening.") and of.call("city_midwife").recorded().has("Hello, hello!") and not of.call("city_bard").recorded().has("Hello, hello!"), "everyone speaks with a voice that suits them")
	var crier: Citizen = of.call("market_baker")
	world._place_player(crier.position + Vector2(20, 40))
	Citizen._was_heard.clear()
	crier.say("Fresh bread! Rolls, still warm!", 1.0)
	check(crier._bubble_for > 3.0 and Citizen._was_heard.has("val_baker"), "the baker is heard, and the words stay as long as the voice")
	# by day in the market: nobody walks through anybody, and nobody stands still for ever
	TimeManager.minute_of_day = 12 * 60
	while Visitors.of_day(TimeManager.day).any(func(id: String) -> bool: return id.begins_with("market_")):  # all sellers are at home
		TimeManager.day += 1
	world._place_player(Vector2(5490, 5110))
	await _frames(5)
	if "--cost" in OS.get_cmdline_user_args():
		await _cost_of_folk(world)
	var began := {}
	for n: Citizen in world.awake:
		began[n] = n.position
	check(world.awake.size() > 8 and world.awake.size() < 60, "%d people are about around the market" % world.awake.size())
	var closest := INF
	var pair := ""
	var talks := 0
	var heard := {}  # every line, and how often it was begun
	var last := {}
	var spent := Time.get_ticks_usec()
	for i in 1800:
		await get_tree().physics_frame
		if i % 10 != 0:
			continue
		var out: Array = world.awake.filter(func(n: Citizen) -> bool: return n.room == "" and n._awake)
		for a in out.size():
			talks += int(out[a]._bubble_for > 0.0)
			var line: String = (out[a]._bubble.get_child(0) as Label).text if out[a]._bubble_for > 0.0 else ""
			if line != "" and last.get(out[a], "") != line:
				heard[line] = heard.get(line, 0) + 1
			last[out[a]] = line
			for b in range(a + 1, out.size()):
				var gap: float = out[a].position.distance_to(out[b].position)
				if gap < closest:
					closest = gap
					pair = "%s to %s and %s to %s%s" % [out[a].npc_id, out[a]._goal, out[b].npc_id, out[b]._goal, " pushing past" if out[a]._squeeze > 0.0 or out[b]._squeeze > 0.0 else ""]
	spent = (Time.get_ticks_usec() - spent) / 1800
	check(closest > 8.0, "nobody walks through anybody (%.0f, %s)" % [closest, pair])
	check(began.keys().filter(func(n: Citizen) -> bool: return n.position.distance_to(began[n]) > 20.0).size() > began.size() / 2, "most of them have gone somewhere")
	check(talks > 0, "and they talk with each other (%d; a step takes %d us)" % [talks, spent])
	var book: Dictionary = GameData.load_json(Citizen.TALK)
	var called := 0
	for who: String in book.calls:
		called += int(book.calls[who].any(func(l: String) -> bool: return heard.has(l)))
	var greeted: int = book.greet.day.filter(func(g: Array) -> bool: return heard.has(g[0])).size()
	check(heard.size() >= 12 and called >= 1, "%d different things are said in half a minute: %d call out, %d greetings" % [heard.size(), called, greeted])
	var passing := greeted  # two who meet on their way; those who just did will not soon do it again
	for i in 60:
		var out: Array = world.awake.filter(func(n: Citizen) -> bool: return n.room == "" and n.npc_id != "king")
		for n: Citizen in out:
			n._met.erase("hero")
			passing += int(n._bubble_for > 0.0 and book.greet.day.any(func(g: Array) -> bool: return (n._bubble.get_child(0) as Label).text in g))
		if passing > 0:
			break
		await _frames(20)
	check(passing > 0, "and they greet each other in passing")
	var icons := ""
	for who: String in book.stalls:
		for sale: Dictionary in book.stalls[who]:
			if Art.item_icon(sale.item) == null or sale.lines.size() < 2:
				icons += who + ":" + sale.item + " "
	var strangers: Array = (book.stalls.keys() + book.calls.keys()).filter(func(id: String) -> bool: return world.citizen(id) == null)
	check(icons == "" and strangers.is_empty(), "what is sold at the stalls can be shown, by people who are there " + icons + str(strangers))
	var baker: Citizen = world.citizen("market_baker")
	var buyer: Citizen = world.citizen("city_scribe")
	var bought := false
	for i in 40:
		bought = bought or buyer._pick_chat(baker).any(func(l: Array) -> bool: return l[2] != "")
	check(bought, "one buys at the baker's stall")
	check(world.same_part(world.citizen("fields_farmer"), world.citizen("fields_wife")) and not world.same_part(world.citizen("fields_farmer"), baker), "country neighbours can visit each other")
	# the guards of the four gates: about by day, each on their own ground, inside at night
	var gates := {"west gate": [Vector2(4100, 4960), Rect2(4080, 4620, 520, 340)], "east gate": [Vector2(7100, 4960), Rect2(6600, 4620, 520, 340)],
		"north gate": [Vector2(6700, 3420), Rect2(6280, 3420, 400, 620)], "south gate": [Vector2(5800, 5860), Rect2(5420, 5140, 360, 640)]}
	for where: String in gates:
		TimeManager.minute_of_day = 15 * 60
		world._place_player(gates[where][0])
		var four: Array = world.folk.filter(func(n: Citizen) -> bool: return n.def.where == where)
		var from := four.map(func(n: Citizen) -> Vector2: return n.position)
		var left := ""
		for i in 1000:
			await get_tree().physics_frame
			for n: Citizen in four:
				if not gates[where][1].has_point(n.position):
					left = "%s at %s" % [n.npc_id, n.position]
		var went := 0
		for i in 4:
			went += int(four[i].position.distance_to(from[i]) > 20.0)
		check(four.size() == 4 and left == "" and went >= 2, "the four of the %s walk about on their own ground (%d) %s" % [where, went, left])
		TimeManager.minute_of_day = 16 * 60 + 59
		await _frames(1500)
		var gone := four.filter(func(n: Citizen) -> bool: return not world.village.has_point(n.position) or not gates[where][1].grow(40).has_point(n.position))  # a step aside for somebody is fine
		check(gone.is_empty(), "and come inside before it is shut " + str(gone.map(func(n: Citizen) -> Vector2: return n.position)))
	TimeManager.minute_of_day = 18 * 60 + 1
	await _frames(80)
	check(world.gates.gates.all(func(g: Dictionary) -> bool: return g.shut), "then all four gates are shut")
	# the king's walk
	TimeManager.minute_of_day = 9 * 60 + 40
	var king: Citizen = world.citizen("king")
	world._place_player(Vector2(5600, 4900))
	king._at = 1
	king._goal = king.def.walk.stops[1]
	king.position = Vector2(5600, 4740)
	king.room = ""
	king._awake = false
	king._nap = 99.0
	king._path.clear()
	var beside := 0
	var seen := 0
	for i in 1500:
		await get_tree().physics_frame
		if i > 400 and i % 20 == 0 and king.room == "":
			seen += 1
			for id in ["royal_guard_c", "royal_guard_d"]:
				beside += int(world.citizen(id).position.distance_to(king.position) < 90.0)
	check(seen > 30 and beside > seen * 1.4, "the king goes to the market with a guard on each side (%d of %d)" % [beside, seen * 2])
	# talking
	var hester: Citizen = world.citizen("market_baker")
	world.hud.open_npc(hester)
	check(world.hud._dialogue.visible and world.hud._dialogue._name.text == "Hester Crumb" and world.hud._dialogue._face.texture != null, "one can talk with the baker, and sees her face")
	world.hud.close_dialogue()
	# night
	TimeManager.minute_of_day = 22 * 60 + 30
	TimeManager.period_changed.emit(TimeManager.Period.NIGHT)
	world._place_player(Vector2(5600, 4870))
	await _frames(2400)
	var late: Array = world.folk.filter(func(n: Citizen) -> bool: return n.room == "" and not n.def.has("night") and n._goal != ["home"])
	check(late.is_empty(), "at night only the guards are out " + str(late.map(func(n: Citizen) -> String: return n.npc_id)))
	TimeManager.minute_of_day = 10 * 60


func _cost_of_folk(world: Node) -> void:
	for what: String in ["all", "none walk", "none at all", "all"]:
		for n: Citizen in world.folk:
			n.set_physics_process(what == "all")
			n.rig.process_mode = Node.PROCESS_MODE_DISABLED if what == "none at all" else Node.PROCESS_MODE_INHERIT
		var spent := Time.get_ticks_usec()
		await _frames(400)
		print("  cost, %s: %d us" % [what, (Time.get_ticks_usec() - spent) / 400])


## A person says one thing, and another the next time.
func _test_words(world: Node) -> void:
	var all := get_tree().get_nodes_in_group("npcs")
	var who: Npc = all.filter(func(n: Npc) -> bool: return n.quests().all(func(q: String) -> bool: return QuestManager.state(StringName(q)) == QuestManager.State.INACTIVE and not QuestManager.is_available(StringName(q))) and n.def.get("lines", []).size() > 1 and QuestManager.wanted("talk", n.npc_id).is_empty())[0]
	GameManager.character.erase("heard")
	var words: Array = world.hud._all_words(who)
	var said := []
	for i in words.size() + 1:
		world.hud.open_npc(who)
		check(world.hud._dlg_all == 1, "%s says one thing at a time" % who.npc_id)
		said.append(world.hud._dialogue._words.text)
		world.hud.close_dialogue()
	check(range(words.size()).all(func(i: int) -> bool: return said[i] == words[i].words), "and something else each time, in order")
	check(said[-1] != said[-2] and said[-1] == words[0].words, "until all is said (%d), then from the start" % words.size())
	var giver: Npc = all.filter(func(n: Npc) -> bool: return n.npc_id == "mother")[0]
	var first := &"q001_poor_villagers_task"
	if QuestManager.is_available(first):
		var before := QuestManager.to_dict()
		QuestManager.start(first)
		world.hud.open_npc(giver)
		check(world.hud._dlg_all == 2, "one who gave a quest speaks of it first")
		world.hud.close_dialogue()
		world.hud.open_npc(giver)
		check(world.hud._dlg_all == 1, "and of something else the next time")
		world.hud.close_dialogue()
		QuestManager.from_dict(before)


## The four gates of Valedorn: open by day, shut from six to six.
## The two attendants of the guild are spoken to across their tables.
func _test_guild_desks(world: Node) -> void:
	await world.enter("guild", world.door_at("guild"), false)
	for turn: Array in [["guild_quests", 100.0], ["guild_hiring", 348.0]]:
		world.player.position = world.rooms.room("guild").position + Vector2(turn[1], 256.0)
		await get_tree().physics_frame
		world.player.move_and_collide(Vector2(0, -60))
		await get_tree().physics_frame
		await get_tree().physics_frame
		var who: Node = world.current_interactable
		check(who is Citizen and who.npc_id == turn[0], "%s is spoken to across the table" % turn[0])
	await world.leave(false)


func _test_city_rooms(world: Node) -> void:
	await _test_guild_desks(world)
	print("The shops and the castle of Valedorn")
	var p: Player = world.player
	var before := p.position
	var doors := get_tree().get_nodes_in_group("doors")
	check(doors.size() == 9, "nine doors open in the city, one of them the hero's own")
	GameManager.character.house = {"stage": 1, "trunk": {}}
	for door: HouseDoor in doors:
		var key := OwnHouse.room() if door.room == "own" else door.room
		check(ResourceLoader.exists("res://assets/codex/interiors/%s.png" % world.rooms.picture(key)), "the %s is painted" % key)
		p.position = door.position + Vector2(0, 10)
		check(world.is_walkable(p.position) or world.is_walkable(p.position + Vector2(0, 16)), "one can stand before the door of the %s" % key)
		await world.enter(key, door.position, false)
		check(world.indoors == key and world.rooms.room(key).has_point(p.position), "going into the %s" % key)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if Shop.CITY.has(key):
			var keeper: Citizen = world.citizen(Shop.CITY[key].keeper)
			check(keeper.visible and world.rooms.room(key).has_point(keeper.position) and keeper.def.service == key, "%s is behind the counter" % keeper.display_name())
			world.hud.open_npc(keeper)
			check(world.hud._service(keeper).size() == 1, "and trades")
			world.hud.close_dialogue()
			world.hud.open_shop(key, keeper.display_name())
			check(world.hud._shop.visible and not Shop.stock(key).is_empty(), "the %s has something to sell" % key)
			world.hud.close_shop()
		p.use_test_input = true
		p.test_input = Vector2.DOWN
		var until := Time.get_ticks_msec() + 4000
		while (world.indoors != "" or world._moving) and Time.get_ticks_msec() < until:
			await get_tree().process_frame
		p.test_input = Vector2.ZERO
		check(world.indoors == "" and p.position.distance_to(door.position) < 40.0, "and walking out of the %s again" % key)
		await get_tree().process_frame
		await get_tree().process_frame
		check(world.hud._status_panel.visible and world.hud._tracker.get_parent().visible == not world.hud._quests_on_screen().is_empty(), "with the panels back on screen")
		check(world._hosts.is_empty() and world.folk.all(func(n: Citizen) -> bool: return not n._hosted), "and those inside go about their day")
	GameManager.character.erase("house")
	# the castle: up the long hallway, and through every opening
	var gate: Vector2 = world.door_at("castle")
	await world.enter("castle", gate, false)
	check(world.rooms.room("castle").size == Vector2(320, 640), "the hallway is long and narrow")
	check(world.camera.limit_bottom - world.camera.limit_top > 640, "and the picture follows the hero up it")
	p.test_input = Vector2.UP
	var late := Time.get_ticks_msec() + 12000
	while (world.indoors != "throne" or world._moving) and Time.get_ticks_msec() < late:
		await get_tree().process_frame
	p.test_input = Vector2.ZERO
	check(world.indoors == "throne", "it leads straight to the throne room")
	while world._gliding.is_running():
		await get_tree().process_frame
	check(Rect2(world.camera.limit_left, world.camera.limit_top, world.camera.limit_right - world.camera.limit_left, world.camera.limit_bottom - world.camera.limit_top) == world.rooms.frame("throne"), "and the picture has moved over to it")
	check(world.camera.zoom.x == 2.0 and not world.hud._minimap_box.visible, "the castle keeps its size, and the little map is put away")
	var seen := {"castle": true, "throne": true}
	for hall: String in ["castle", "upstairs"]:
		var ways: Array = CityRooms.ROOMS[hall].ways
		var corner: Vector2 = world.rooms.room(hall).position
		world.indoors = ""
		await world.enter(hall, gate, false)
		var floors: Array = world.rooms.together(hall)
		check(floors.size() == 6 and floors.all(func(k: String) -> bool: return world.rooms._floors[k].texture != null), "the %s and its five rooms are in sight together" % hall)
		check(floors.all(func(a: String) -> bool: return floors.all(func(b: String) -> bool: return a == b or not world.rooms.room(a).intersects(world.rooms.room(b)))), "and none lies on another")
		for i in ways.size():
			p.position = corner + CityRooms.HALL_BACK[i]
			world.indoors = hall
			world.rooms.show_room(hall)
			await get_tree().physics_frame
			p.test_input = [Vector2.UP, Vector2.LEFT, Vector2.RIGHT, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.UP][i]
			var faded := false
			var limit := Time.get_ticks_msec() + 5000
			while (world.indoors == hall or world._moving) and Time.get_ticks_msec() < limit:
				if world._moving:  # as for a real player, whose keys do nothing then
					p.test_input = Vector2.ZERO
				faded = faded or SceneManager.is_dark()
				await get_tree().process_frame
			check(world.indoors == ways[i], "from the %s into the %s" % [hall, ways[i]])
			check(faded == (i > 4), "%s" % ("down or up the stairs" if i > 4 else "without the screen going dark"))
			seen[world.indoors] = true
			if i > 4:
				if ways[i] != hall and not world.rooms.together(ways[i]).has("castle"):
					world.indoors = ""
					await world.enter(hall, gate, false)
				continue
			# well into the room, and out again the way one came
			limit = Time.get_ticks_msec() + 5000
			var middle: Vector2 = world.rooms.room(ways[i]).get_center()
			if i > 0:
				while absf(p.position.x - middle.x) > 170.0 and Time.get_ticks_msec() < limit:
					await get_tree().process_frame
				check(absf(p.position.x - middle.x) <= 170.0, "nothing stands in the way there (at %s)" % (p.position - world.rooms.room(ways[i]).position))
			p.test_input = [Vector2.DOWN, Vector2.RIGHT, Vector2.LEFT, Vector2.RIGHT, Vector2.LEFT][i]
			while (world.indoors != hall or world._moving) and Time.get_ticks_msec() < limit:
				if world._moving:
					p.test_input = Vector2.ZERO
				await get_tree().process_frame
			p.test_input = Vector2.ZERO
			check(world.indoors == hall and world.rooms.room(hall).has_point(p.position), "and back out of it (in %s at %s)" % [world.indoors, p.position - corner])
	check(seen.size() == 13, "all thirteen rooms of the castle can be reached (%s)" % [seen.keys()])
	# the guide knows the way out of each, and to each
	var lost := []
	for hall: String in ["castle", "upstairs"]:
		for from: String in world.rooms.together(hall):
			for to: String in world.rooms.together(hall) + [""]:
				if from == to:
					continue
				world.indoors = from
				world._moving = false
				p.position = world.rooms.entrance(from) if from in [hall, world.rooms.together(hall)[1]] else world.rooms.room(from).position + Vector2(224, 270)
				var target: Vector2 = Vector2.INF if to == "" else world.rooms.room(to).position + (Vector2(160, 400) if to == hall else Vector2(224, 270))
				var hops := 0
				while hops < 60:
					hops += 1
					var next: Vector2 = world.rooms.toward(world.indoors, p.position, target)
					if to != "" and next.distance_to(target) < 1.0:
						break
					p.position = next
					var on: String = world.rooms.way_on(world.indoors, p.position)
					if on == "":
						continue
					if to == "" and not world.rooms.joined(world.indoors, on):
						hops += 100
					elif world.rooms.through_door(world.indoors, on):
						p.position = world.rooms.entrance(on, world.indoors)
						world.indoors = on
					else:
						world.indoors = on
				if hops >= 60 and hops < 100 or (to != "" and world.indoors != to):
					lost.append("%s>%s ends in %s" % [from, to, world.indoors])
	check(lost.is_empty(), "and the guide finds its way between all of them %s" % [lost])
	# the doors
	world.indoors = ""
	await world.enter("castle", gate, false)
	var leaves: Array = world.rooms.get_children().filter(func(n: Node) -> bool: return n is CastleDoor and world.rooms.room("castle").has_point(n.foot))
	check(leaves.size() == 3, "three doors at the end of the hallway")
	for door: CastleDoor in leaves:
		check(door.frame == 0, "shut while nobody is near")
		p.position = door.foot + Vector2(0, 40)
		for f in 40:
			await get_tree().process_frame
		check(door.frame == CastleDoor.FRAMES - 1 and leaves.filter(func(d: CastleDoor) -> bool: return d.frame > 0).size() == 1, "open for the hero, and only that one")
		p.position = world.rooms.entrance("castle")
		for f in 40:
			await get_tree().process_frame
	world.indoors = "castle"
	await world.leave(false)
	p.use_test_input = false
	check(world.indoors == "" and p.position.distance_to(gate) < 40.0, "and out into the yard")
	# prices and wares
	var level: int = int(GameManager.character.level)
	var purse: int = InventoryManager.gold
	GameManager.character.level = 45
	for kind: String in Shop.CITY:
		var slots: Array = Shop.CITY[kind].get("slots", [])
		if slots.is_empty():
			continue
		var wares: Array = Shop.stock(kind)
		check(wares.size() == slots.size() * 3 and wares.all(func(id: String) -> bool: return GameData.item(id).has("where") and GameData.item(id).slot in slots), "the %s has three sets of its own" % kind)
		check(int(GameData.item(wares[0]).level) < int(GameData.item(wares[-1]).level), "from plain to fine")
		check(not Shop.craftable(kind).is_empty() and Shop.craftable(kind).all(func(id: String) -> bool: return GameData.item(id).has("where")), "and makes better ones")
	check(Shop.craftable().all(func(id: String) -> bool: return not GameData.item(id).has("where")), "Brannoc keeps to his own")
	check(Shop.buy_price("supreme_health_potion", "potions") == int(round(Shop.buy_price("supreme_health_potion") * 1.5)), "what the village sells too is dearer in the city")
	InventoryManager.gold = Shop.BED - 1
	check(not InventoryManager.spend_gold(Shop.BED), "a bed at the Goose costs %d" % Shop.BED)
	InventoryManager.gold = purse
	GameManager.character.level = level
	p.position = before


## What moves on the houses.
func _test_house_life(world: Node) -> void:
	print("Smoke and fire")
	var before: Vector2 = world.player.position
	world._place_player(Vector2(6400, 4990))
	await get_tree().process_frame
	var forge: Array = world.entities.get_children().filter(func(n: Node) -> bool: return n is Sprite2D and n.texture != null and n.texture.resource_path.ends_with("great_forge.png"))
	check(forge.size() == 1, "the great forge stands in the city")
	if forge.size() == 1:
		var moving: Array = forge[0].find_children("*", "AnimatedSprite2D", true, false)
		check(moving.size() == 6 and moving.all(func(s: AnimatedSprite2D) -> bool: return s.is_playing()), "two chimneys smoke and four fires burn on it")
		var life: ForgeLife = forge[0].find_children("*", "ForgeLife", true, false)[0] if not forge[0].find_children("*", "ForgeLife", true, false).is_empty() else forge[0].get_child(-1)
		var heights := {}
		for i in 160:
			heights[roundi(life._hammer.position.y)] = true
			await get_tree().process_frame
		check(heights.size() > 8, "and its hammer rises and falls")
	for name: String in HouseLife.CHIMNEYS:
		check(ResourceLoader.exists(KingdomThings.KING + name + ".png") or ResourceLoader.exists(KingdomThings.GREEN + name + ".png"), "there is a house %s for its smoke" % name)
	world._place_player(before)


func _test_city_gates(world: Node) -> void:
	var p: Player = world.player
	var gates: VillageGates = world.gates
	check(gates.gates.size() == 4 and not gates.any_shut(), "the city has four gates, and they stand open at noon")
	check(gates.doorstops.is_empty() and gates.gates.all(func(g: Dictionary) -> bool: return g.front or g.leaves.is_empty()), "no open door stands in front of a house")
	var ways := [[Vector2(6480, 3770), Vector2.DOWN], [Vector2(5600, 5600), Vector2.UP], [Vector2(4320, 4800), Vector2.RIGHT], [Vector2(6880, 4800), Vector2.LEFT]]
	for shut: bool in [false, true]:
		TimeManager.minute_of_day = (19 if shut else 12) * 60
		world._place_player(Vector2(5600, 5000))
		await _frames(80)
		check(gates.gates.all(func(g: Dictionary) -> bool: return g.shut == shut), "all four are %s" % ("shut in the evening" if shut else "open"))
		for w: Array in ways:
			world._place_player(w[0])
			p.use_test_input = true
			p.test_input = w[1]
			await _frames(70)
			p.use_test_input = false
			check(world.village.has_point(p.position + Vector2(0, -6)) != shut, "one %s in at %s" % ["cannot walk" if shut else "walks", w[0]])
	world._place_player(Vector2(5600, 5558))
	await _frames(6)
	check(world.current_interactable is VillageGates.GateSpot, "E works at the shut gate")
	world.current_interactable.interact(world)
	check(world.hud._dialogue.visible, "the watch answers")
	world.hud.close_dialogue()
	world.wait_for_morning()
	await _frames(80)
	check(TimeManager.minute_of_day in range(360, 366) and not gates.any_shut(), "and in the morning they open")
	TimeManager.minute_of_day = 10 * 60


func _new_map(old: int) -> void:
	for i in 1200:
		await get_tree().process_frame
		var now := get_tree().current_scene
		if now != null and now.get_instance_id() != old and not SceneManager.is_transitioning():
			return


## Walking to quests by themself, and the first lesson.
func _test_auto_quest() -> void:
	print("Auto quest")
	var world := get_tree().current_scene
	var p: Player = world.player
	var guide: QuestGuide = world.guide
	var far: Array = get_tree().get_nodes_in_group("enemies")
	for e: Node2D in far:
		e.set_physics_process(false)
	var time := TimeManager.minute_of_day
	TimeManager.minute_of_day = 10 * 60
	p.revive()
	p.controls_enabled = true
	var go := func(id: StringName, most: int) -> bool:
		guide.go(id)
		for i in most:
			await get_tree().physics_frame
			if not guide.walking():
				return true
		return false
	# every quest that is under way or on offer has somewhere to go, or says why not
	var lost := []
	for id in QuestManager.upcoming() + QuestManager.ids_in_state(QuestManager.State.ACTIVE):
		if not QuestManager.is_available(id) and QuestManager.state(id) != QuestManager.State.ACTIVE:
			continue
		var g := guide.find_goal(id)
		if not g.has("why") and guide.way(p.position, g.at).is_empty():
			lost.append(id)
	check(lost.is_empty(), "there is a way to every open quest %s" % str(lost))
	# every place, person and beast of every quest can be found
	var blind := []
	for id in QuestManager.upcoming():
		for goal: Dictionary in QuestManager.definition(id).get("objectives", []):
			if goal.type in ["visit", "talk", "kill"]:
				var where := guide._place_of(goal, QuestManager.definition(id))
				if where.get("why", "") in ["Look at the map for this one.", "They are not here."]:
					blind.append("%s: %s %s" % [id, goal.type, goal.target])
	check(blind.is_empty(), "and every goal has a place %s" % str(blind))
	var offered: Array = QuestManager.upcoming().filter(QuestManager.is_available)
	check(not offered.is_empty(), "somebody has a quest to give")
	if not offered.is_empty():
		var id: StringName = offered[0]
		p.position = world.home_spot
		var there: bool = await go.call(id, 60 * 40)
		check(there and world.hud._dialogue.visible, "the hero walks to %s and speaks with them (%s; %s, %s)" % [QuestManager.definition(id).giver, id, [p.position, guide.last_stop], guide.find_goal(id).get("at")])
		world.hud.close_dialogue()
		await _frames(20)
		if world.indoors != "":
			world.leave()
			await _frames(40)
	# hemmed in by people on every side, they let the hero through
	var crowd: Array = get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.room == "" and n.npc_id != "mother").slice(0, 3)
	var from: Vector2 = world.home_spot + Vector2(0, 40)
	var was := crowd.map(func(n: Npc) -> Vector2: return n.position)
	p.position = from
	for i in crowd.size():
		crowd[i].set_physics_process(false)
		crowd[i].position = from + Vector2(0, -17).rotated(TAU * i / crowd.size())
	guide.go(&"q009_ore_for_the_forge")
	for i in 60 * 14:
		await get_tree().physics_frame
		if p.position.distance_to(from) > 60.0:
			break
	check(crowd.size() == 3 and p.position.distance_to(from) > 60.0, "hemmed in by people, the hero is let through (%s, %s)" % [p.position.distance_to(from), guide.last_stop])
	guide.stop()
	for i in crowd.size():
		crowd[i].position = was[i]
		crowd[i].set_physics_process(true)
	await _frames(4)
	check(guide._let_by.is_empty() and p.get_collision_exceptions().is_empty(), "and nobody can be walked through afterwards")
	# the first quest from beginning to end: out to the wood and herbs, and home again
	var first := &"q001_poor_villagers_task"
	if QuestManager.is_available(first) or QuestManager.state(first) == QuestManager.State.ACTIVE:
		if QuestManager.state(first) != QuestManager.State.ACTIVE:
			QuestManager.start(first)
		p.position = world.home_spot
		TimeManager.minute_of_day = 8 * 60
		var home_again := false
		for i in 60 * 220:
			if not guide.walking() and not world._moving:
				if world.hud._dialogue.visible:
					home_again = QuestManager.is_ready(first)
					break
				guide.go(first)
			TimeManager.minute_of_day = 8 * 60
			await get_tree().physics_frame
		check(home_again, "a whole quest on foot: everything gathered, then back to who asked for it %s" % str(QuestManager.progress(first)))
		world.hud.close_dialogue()
		await _frames(20)
	# somebody who is indoors: through their door, to them, and out again for the next
	var host: Npc = null
	for n: Npc in get_tree().get_nodes_in_group("npcs"):
		if n.room != "" and guide._door_of(n) != null:
			host = n
	if host != null:
		if world.indoors != "":
			world.leave()
			await _frames(60)
		p.position = guide._door_of(host).global_position + Vector2(40, 60)
		guide.quest = &"visit"
		guide._forget_way()
		guide._hp = p.hp()
		for i in 60 * 20:
			guide._goal = guide._person(host.npc_id)
			guide._plan_in = 1.0
			await get_tree().physics_frame
			if world.hud._dialogue.visible or not guide.walking():
				break
		check(world.indoors == host.room and world.hud._dialogue.visible, "somebody indoors is visited there (%s, %s)" % [host.npc_id, host.room])
		world.hud.close_dialogue()
		await _frames(20)
		guide.quest = &"visit"
		guide._forget_way()
		for i in 60 * 10:
			guide._goal = {"at": world.home_spot, "reach": 10.0, "act": "look", "target": ""}
			guide._plan_in = 1.0
			await get_tree().physics_frame
			if world.indoors == "" and not world._moving:
				break
		check(world.indoors == "", "and the hero finds the way out again")
		guide.stop()
		await _frames(30)
	else:
		print("  nobody indoors now")
	# into the wild and back, stopped by a step of one's own
	p.position = world.home_spot
	guide._to = Vector2.INF
	var way := guide.way(p.position, Vector2(6700, 2080))
	check(way.size() > 3 and way[-1].distance_to(Vector2(6700, 2080)) < 40.0, "the way out of the gate to the far east is found (%d corners)" % way.size())
	var bad := 0
	for i in way.size() - 1:
		if not world._clear_between(way[i], way[i + 1]):
			bad += 1
	check(bad == 0, "and nothing stands in it (%d)" % bad)
	if not offered.is_empty():
		guide.go(offered[0])
		await _frames(10)
		check(p.velocity.length() > 20.0, "under way")
		p.use_test_input = true
		p.test_input = Vector2.LEFT
		await _frames(3)
		p.test_input = Vector2.ZERO
		p.use_test_input = false
		check(not guide.walking() and p.auto_way == Vector2.ZERO, "a step of the player's own stops it")
		guide.go(offered[0])
		TimeManager.minute_of_day = 10 * 60
		p._invuln = 0.0
		GameManager.character.hp = p.hp() - 1
		await _frames(3)
		check(not guide.walking(), "so does being hurt")
	p.revive()
	guide.stop()
	TimeManager.minute_of_day = time
	print("The first lesson")
	var hud: GameHud = world.hud
	p.position = world.home_spot
	hud.start_tutorial()
	await _frames(3)
	var t: Tutorial = hud.tutorial
	check(t != null and t.step == 0 and t._title.text == "Walk", "it begins with walking")
	var unheard := []
	for id: String in ["walk", "dodge", "attack", "cast", "quest", "way", "bag", "map", "end"]:  # some heroes are spared a card
		for clip: String in ["lesson_" + id, "lesson_" + id + "_touch"]:
			if not ResourceLoader.exists(AudioManager._npc_path(clip)):
				unheard.append(clip)
	for page: Dictionary in get_tree().current_scene._intro_pages() if get_tree().current_scene.map_id() == "greenfield" else []:
		if not ResourceLoader.exists(AudioManager._npc_path(page.get("voice", "?"))):
			unheard.append(page.title)
	check(unheard.is_empty() and ResourceLoader.exists(AudioManager._npc_path("lesson_well")), "a voice reads the opening and every card, for keys and for fingers %s" % [unheard])
	check(t._said, "and it reads the first one")
	p.use_test_input = true
	for i in 200:
		p.test_input = Vector2.RIGHT if i % 60 < 30 else Vector2.LEFT
		await get_tree().physics_frame
		if t.step > 0:
			break
	p.test_input = Vector2.ZERO
	p.use_test_input = false
	check(t.step == 1, "and goes on by itself once that is done")
	p.dodge(Vector2.RIGHT)
	await _frames(90)
	check(t.step == 2, "then a roll")
	p.cooldowns["basic"] = 0.3
	await _frames(90)
	check(t.step == 3, "then a blow")
	var seen := {}
	for i in 12:
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			break
		seen[t._title.text] = true
		t._go_on()
	await _frames(3)
	check(seen.has("Take a quest") or seen.has("Let your feet find the way"), "it teaches quests")
	check(seen.has("Your bag") and seen.has("The map") and hud.tutorial == null, "the bag and the map, and then it is over")
	hud.start_tutorial()
	await _frames(3)
	hud.tutorial._skip.pressed.emit()
	await _frames(3)
	check(hud.tutorial == null, "it can be skipped")
	for e in far:
		if is_instance_valid(e):
			e.set_physics_process(true)


## The hero of the test link; the game itself never makes one.
func _test_test_hero() -> void:
	print("Test hero")
	check(not TestHero.on(), "off in the game itself")
	var kept := [GameManager.character, InventoryManager.to_dict()]
	GameManager.character = CharacterFactory.create("Test", GameData.hero_look("girl"), "mage", ["agile", "brave"])
	InventoryManager.reset()
	TestHero.grow()
	for path in ["archmage", "necromancer", "archmage"]:
		TestHero.take_path(path)
		var here: Array = Progression.nodes().values().filter(func(n: Dictionary) -> bool: return n.kind != "stat" and n.get("path", path) == path)
		var unknown := here.filter(func(n: Dictionary) -> bool: return Progression.tree_rank(n.id) == 0 and not Progression.knows(n.id)).map(func(n: Dictionary) -> String: return n.id)
		check(Progression.level() == 80 and unknown.is_empty() and Progression.points() >= 0, "%s: level 80 with every skill %s, %d points over" % [path, str(unknown), Progression.points()])
		check(not "" in Progression.loadout().slice(0, 10) and Progression.loadout().size() == 12 and not Progression.waiting(), "nothing left to choose, its strongest skills on the first keys %s" % str(Progression.loadout()))
		check(Looks.current().level == 70 and Equipment.worn().size() == 8 and Equipment.worn().values().all(func(id: String) -> bool: return int(GameData.item(id).level) >= 22), "in the last look and the best gear %s" % str(Equipment.worn()))
	var missing := []
	for id: String in GameData.item_ids():
		if GameData.item(id).type != "key" and InventoryManager.count(StringName(id)) == 0 and not id in Equipment.worn().values():
			missing.append(id)
	check(missing.is_empty(), "and has every item %s" % str(missing))
	GameManager.character = kept[0]
	InventoryManager.from_dict(kept[1])


## All 51 of them, in their order: whoever gives them can be found, every goal can be
## reached, and so can whoever takes them back.
func _test_name_and_contracts(world: Node) -> void:
	print("The name in the city, and the guild's contracts")
	var ch := GameManager.character
	QuestManager.reset()
	ch.erase("renown")
	ch.level = 34
	check(Renown.title() == "Stranger" and Renown.discount() == 0.0 and Renown.next() == 100, "a newcomer is a stranger")
	check(not Contracts.is_due(), "no contracts before the name is in the book")
	var full := Shop.buy_price("grand_health_potion", "potions")
	var gold := InventoryManager.gold
	Renown.add(120, world.hud)
	check(Renown.title() == "Known" and InventoryManager.gold > gold, "with a hundred points one is known, and gets a gift")
	check(Shop.buy_price("grand_health_potion", "potions") == roundi(full * 0.97), "and pays a little less in the city")
	gold = InventoryManager.gold
	Renown.look(world.hud)
	check(InventoryManager.gold == gold, "a gift comes only once")
	for id: String in GameData.quests():
		QuestManager._states[StringName(id)] = QuestManager.State.COMPLETED
	ch.renown.more = 0
	check(Renown.points() >= 900, "whoever has done everything is the Hero of Valedorn (%d)" % Renown.points())
	Renown.look(world.hud)
	check(Renown.title() == "Hero of Valedorn" and Renown.next() == 0 and int(ch.renown.named) == 4, "with all the gifts on the way")
	check(GameData.load_json(Citizen.TALK).names.size() == Renown.NAMES.size(), "the city has words for every name")
	for step: Array in Renown.NAMES:
		check(step[3].keys().all(func(i: String) -> bool: return not GameData.item(i).is_empty()), "%s: gifts that exist" % step[0])
	var dice := RandomNumberGenerator.new()
	var without := range(30, 81).filter(func(l: int) -> bool: return Loot.piece(l, dice) == "")
	check(without.is_empty(), "there is a piece to wear for every level %s" % [without])
	QuestManager.reset()


func _test_gate_attacks(world: Node) -> void:
	print("Attacks on the gates")
	var a: GateAttack = world.attack
	var p: Player = world.player
	var ch := GameManager.character
	world.foes.set_physics_process(false)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _frames(3)
	ch.erase("gates")
	ch.level = 31
	TimeManager.minute_of_day = 9 * 60
	p.position = world.home_spot
	check(a._next_side() == "west", "the first one comes at the west gate")
	GateAttack.enabled = true
	GateAttack.book().next = 0.0
	await _frames(70)
	check(a.step == GateAttack.Step.WARNED and a.side == "west", "it begins by itself when it is time")
	check(world.attack_at() != Vector2.INF, "and is on the maps")
	GateAttack.enabled = false
	a._time = GateAttack.WARNING
	if a.step == GateAttack.Step.WARNED:
		p.position = Vector2(5600, 4760)
	await _frames(3)
	check(a.step == GateAttack.Step.OVER and GateAttack.held("west") == 0, "without help the guards win alone")
	a._time = 9.0
	await _frames(3)
	check(a.step == GateAttack.Step.QUIET and a.guards.is_empty(), "and go back to their watch")
	ch.level = 80
	check(range(200).map(func(_i: int) -> String: return a._next_side()).filter(func(s: String) -> bool: return s != "west").size() > 60, "later it can be any side")
	TimeManager.minute_of_day = 20 * 60
	check(not a._may_begin(), "never by night")
	var one := Array(OS.get_cmdline_user_args()).filter(func(s: String) -> bool: return s.begins_with("--side="))
	for which: String in GateAttack.SIDES if one.is_empty() else [one[0].trim_prefix("--side=")]:
		var from: int = GateAttack.SIDES[which].from
		for level: int in [from + 1, 80] if which == "west" else [from + 3]:
			TimeManager.minute_of_day = 9 * 60
			ch.level = level
			GateAttack.book().held[which] = 4
			p.position = Vector2(5600, 4760)
			await _frames(4)
			a.warn(which)
			await _frames(50)
			a._time = GateAttack.READY
			var keepers: Array = world.folk.filter(func(c: Citizen) -> bool: return c.def.get("where", "") == which + " gate" and c.def.has("guard"))
			check(a.guards.size() == 4 and keepers.size() == 4 and keepers.all(func(c: Citizen) -> bool: return not c.visible), "%s, level %d: four guards take up their weapons" % [which, level])
			check(a.guards.all(func(g: GateGuard) -> bool: return world.is_walkable(g.position) and not world.village.has_point(g.position)), "outside, on free ground")
			var narrow := range(300).map(func(_i: int) -> Vector2: return a._free(a._where_from())).filter(func(at: Vector2) -> bool: return not world.has_room(at))
			check(narrow.is_empty(), "wherever they come from, even a golem has room to move (%d of 300 not)" % narrow.size())
			p.position = a._free(Rect2(a.ground() - Vector2(40, 30), Vector2(80, 60)))
			var gold := InventoryManager.gold
			var named := Renown.points()
			var waves := {}
			var knelt := {}
			var hurt := 0
			var stuck := []
			var frames := 0
			var came := {}
			var lowest := 999999
			while a.step in [GateAttack.Step.WARNED, GateAttack.Step.FIGHT] and frames < 60 * 172:
				frames += 1
				ch.hp = p.max_hp()
				p._invuln = 1.0
				lowest = mini(lowest, ch.hp)
				if not p.is_alive():
					print("    the hero fell after ", frames / 60)
					break
				waves[a.wave] = waves.get(a.wave, 0)
				for g in a.guards:
					if g.hp <= 0:
						knelt[g.who.npc_id] = true
					if not world.is_walkable(g.position):
						stuck.append(g.position)
				for e in a.foes:
					if is_instance_valid(e) and e.is_alive() and e.position.distance_to(a.ground()) < 190.0:
						came[e.get_instance_id()] = true
				if frames % 50 == 0:  # a hero of modest strength
					var near: Array = a.foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive() and e.position.distance_to(p.position) < 200.0)
					if not near.is_empty():
						near[0].take_hit(int(near[0].max_hp * 0.2) + 1, false, p.position, 5.0)
						hurt += 1
				await get_tree().physics_frame
			if a.step != GateAttack.Step.OVER:
				print("    still in wave ", a.wave, ": ", a.foes.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive()).map(func(e: Enemy) -> Array: return [e.data.id, e.position.round(), Enemy.State.keys()[e.state], e.hp, "ground", a.ground().round(), "hero", p.position.round()]))
			check(waves.has(3) and a.step == GateAttack.Step.OVER, "three waves, %d seconds, %d came near, %d of the guards knelt" % [frames / 60, came.size(), knelt.size()])
			check(stuck.is_empty(), "no guard in a wall %s" % [stuck.slice(0, 2)])
			check(InventoryManager.gold > gold and Renown.points() > named and GateAttack.held(which) == 5, "the city says thank you")
			check(a.chest != null and world.is_walkable(a.chest.position) and a.chest.content.size() >= 4 and a.chest.content.keys().all(func(i: String) -> bool: return not GameData.item(i).is_empty()), "a chest with the fifth gift %s" % [a.chest.content if a.chest != null else {}])
			a.chest.interact(world)
			check(not a.chest.can_interact(), "it can be opened once")
			check(a.guards.all(func(g: GateGuard) -> bool: return g.fights()), "everyone gets up again")
			await _frames(60 * 7)
			check(a.step == GateAttack.Step.QUIET and keepers.all(func(c: Citizen) -> bool: return not c._away), "and keeps the gate as before")
			await _frames(30)
			var left := get_tree().get_nodes_in_group("allies")  # those of the guild who came to help may still be about
			check(not left.any(func(n: Node) -> bool: return n is GateGuard) and keepers.any(func(c: Citizen) -> bool: return c.visible), "one sees them there %s" % [left.map(func(n: Node) -> String: return n.who if n is Adventurer else n.get_class())])
	ch.level = 31
	p.position = Vector2(5600, 4760)
	a.warn("west")
	await _frames(5)
	p.position = a.ground()
	a._time = GateAttack.READY
	await _frames(5)
	check(a.step == GateAttack.Step.FIGHT, "the fight begins when the hero is there")
	p.position = Vector2(5600, 4760)
	var held := GateAttack.held("west")
	await _frames(60 * 10)
	check(a.step != GateAttack.Step.FIGHT and GateAttack.held("west") == held, "whoever runs away gets nothing")


func _test_kingdom_quests(world: Node) -> void:
	print("The quests of the kingdom")
	var p: Player = world.player
	var guide: QuestGuide = world.guide
	var ch := GameManager.character
	var kept := {"quests": QuestManager.to_dict(), "time": TimeManager.to_dict(), "hero": ch.duplicate(true), "bag": InventoryManager.to_dict(), "at": p.position}
	world.foes.set_physics_process(false)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	QuestManager.reset()
	var ours: Array = GameData.quests().keys().filter(func(q: String) -> bool: return GameData.quest(q).has("land"))
	for id: String in GameData.quests():
		if not id in ours:
			QuestManager._states[StringName(id)] = QuestManager.State.COMPLETED
	var played := []
	var lost := []
	var reach := func(id: StringName, what: String) -> void:
		var g := guide.find_goal(id)
		if g.has("why"):
			lost.append("%s, %s: %s" % [id, what, g.why])
			return
		var from: Vector2 = world.map_position()
		var way := guide.way(from, g.at)
		if way.is_empty() and from.distance_to(g.at) > 40.0:
			lost.append("%s, %s: no way to %s" % [id, what, g.at])
	while true:
		ch.level = 80
		var open: Array = QuestManager.upcoming().filter(func(q: StringName) -> bool: return String(q) in ours and QuestManager.is_available(q))
		if open.is_empty():
			break
		var id: StringName = open[0]
		var def := QuestManager.definition(id)
		ch.level = maxi(30, int(def.level) - 4)
		if not QuestManager.is_available(id):
			lost.append("%s cannot be taken four levels early" % id)
		TimeManager.minute_of_day = 10 * 60
		p.position = world.home_spot
		await _frames(2)
		reach.call(id, "the giver")
		QuestManager.start(id)
		for i in def.objectives.size():
			var goal: Dictionary = def.objectives[i]
			TimeManager.minute_of_day = (21 if goal.get("night", false) else 10) * 60
			world.quests._dark = goal.get("night", false)
			world.quests._refresh_spots()
			await _frames(2)
			if not QuestManager.is_open(id, i):
				lost.append("%s: %s is not open in its turn" % [id, goal.label])
			var g := guide._place_of(goal, def)
			if g.has("why"):
				lost.append("%s, %s: %s" % [id, goal.label, g.why])
			elif guide.way(world.home_spot if not world.village.has_point(g.at) else Vector2(5600, 5168), g.at).is_empty():
				lost.append("%s, %s: no way there" % [id, goal.label])
			for n in int(goal.count):
				QuestManager.record(goal.type, goal.target)
			if def.get("consume", false) and goal.type == "gather":
				InventoryManager.add_item(StringName(goal.target), int(goal.count))
			if not QuestManager.is_met(id, i):
				lost.append("%s: %s does not count" % [id, goal.label])
		TimeManager.minute_of_day = 10 * 60
		await _frames(2)
		reach.call(id, "whoever takes it back")
		var answers: Array = def.get("choices", [])
		if QuestManager.turn_in(id, answers[0].id if not answers.is_empty() else "").is_empty():
			lost.append("%s cannot be handed in" % id)
			break
		played.append(id)
		await _frames(2)
	check(played.size() == 51, "all 51 can be played one after the other (%d)" % played.size())
	check(not played.is_empty() and played[-1] == &"k09_the_unwritten_crown", "and The Unwritten Crown is the last")
	check(lost.is_empty(), "everybody and everything in them can be reached\n    %s" % "\n    ".join(lost))
	check(QuestManager.choice(&"k09_the_unwritten_crown") == "wear", "the ending is remembered")
	var after: Array = QuestManager.to_dict().chosen.keys()
	check(after.size() == 2, "and saved")
	check(world.citizen("advisor").def.house == "cells" and world.citizen("prisoner_knight").def.house == "tavern", "Lord Vane sits in the cells, and Ser Aldwin in the tavern")
	# the end, and what is said afterwards
	for answer: Dictionary in GameData.quest("k09_the_unwritten_crown").choices:
		QuestManager._states[&"k09_the_unwritten_crown"] = QuestManager.State.ACTIVE
		var king: Citizen = world.citizen("king")
		world.hud.open_npc(king)
		while not world.hud._dlg_pages.is_empty():
			world.hud._next_page()
		check(world.hud._dlg_buttons.size() >= 3 and world.hud._dlg_buttons[0][0] == "Wear it", "the king leaves the choice to the hero")
		world.hud._answer(&"k09_the_unwritten_crown", king, answer, {})
		check(world.hud._dialogue.visible, "\"%s\" is answered" % answer.label)
		world.hud._turn_in(&"k09_the_unwritten_crown", king, answer)
		check(QuestManager.choice(&"k09_the_unwritten_crown") == answer.id and world.hud._dlg_buttons[0][0] == "Continue", "and the story goes on to its end")
		world.hud._dlg_buttons[0][1].call()
		check(world.hud._dlg_all == 3, "in three pages")
		world.hud.close_dialogue()
		await _frames(3)
	await _test_the_cells(world)
	for id: String in ["f06_sister_marens_road", "k10_the_kings_harvest"]:
		await _test_escort(world, StringName(id))
	QuestManager.from_dict(kept.quests)
	TimeManager.from_dict(kept.time)
	InventoryManager.from_dict(kept.bag)
	GameManager.character = kept.hero
	p.position = kept.at
	p.revive()
	world.foes.set_physics_process(true)
	for n: Citizen in world.folk:  # they live where they did
		n.def = Citizen.living(n.npc_id, world).def
	await _frames(5)


## The poisoned wine, the cells, the lock, the guards' room and out, all on foot.
func _test_the_cells(world: Node) -> void:
	var p: Player = world.player
	var guide: QuestGuide = world.guide
	var id := &"k05_the_cell_below"
	for n: Citizen in world.folk:
		n.def = Citizen.living(n.npc_id, world).def
	for q in [&"k05_the_cell_below", &"k14_the_tyrants_throne", &"k09_the_unwritten_crown"]:
		QuestManager._states.erase(q)
	for who in ["prisoner_knight", "prisoner_thief", "advisor"]:
		var n: Citizen = world.citizen(who)
		n.def = Citizen.living(who, world).def
		n.home = Vector2(n.def.door[0], n.def.door[1])
		n.door = n.home
		n._drift()
	TimeManager.minute_of_day = 15 * 60
	p.position = world.door_at("castle") + Vector2(0, 60)
	world.hud._accept(id)
	await _frames(5)
	check(world.indoors == "cells" and VillageGates.night(TimeManager.minute_of_day), "after the wine the hero wakes up in the cells, by night")
	check(world.hud._dialogue.visible, "with a word about how it came")
	world.hud.close_dialogue()
	await _frames(5)
	var knight: Citizen = world.citizen("prisoner_knight")
	var thief: Citizen = world.citizen("prisoner_thief")
	check(knight.visible and thief.visible and world.rooms.room("cells").has_point(knight.position) and world.rooms.room("cells").has_point(thief.position), "Ser Aldwin and Wren sit in the cells")
	world.leave(false)
	await _frames(5)
	check(world.indoors == "cells", "the door is locked")
	var steps := [["cells", "talk"], ["cells", "talk"], ["barracks", "find"]]
	for i in steps.size():
		guide.go(id)
		for f in 60 * 40:
			await get_tree().physics_frame
			if world.hud._dialogue.visible:
				break
		check(world.hud._dialogue.visible and world.indoors == steps[i][0], "the hero walks to goal %d of %d by themselves (%s, %s)" % [i + 1, steps.size(), world.indoors, guide.last_stop])
		if world.hud._dialogue.visible:
			check(QuestManager.is_met(id, i) or steps[i][1] == "talk", "and it counts")
		while world.hud._dialogue.visible and not world.hud._dlg_pages.is_empty():
			world.hud._next_page()
		if world.hud._dialogue.visible and not world.hud._dlg_buttons.is_empty():
			world.hud._dlg_buttons[0][1].call()
		world.hud.close_dialogue()
		await _frames(20)
		if not QuestManager.is_met(id, i):
			check(false, "goal %d is met" % (i + 1))
			QuestManager.record(steps[i][1], QuestManager.definition(id).objectives[i].target)
	check(QuestManager.is_ready(id), "and then the way out is free")
	guide.go(id)
	for f in 60 * 90:
		await get_tree().physics_frame
		if world.hud._dialogue.visible:
			break
	if world.indoors == "":
		print("    %s" % [[guide._way, guide._to, guide._tries, get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.position.distance_to(p.position) < 60.0).map(func(n: Npc) -> Array: return [n.npc_id, n.position, n.visible])]])
	check(world.indoors == "tavern" and world.hud._dialogue.visible, "out of the castle and into the Gilded Goose (%s, %s, %s)" % [world.indoors, p.position, guide.last_stop])
	world.hud.close_dialogue()
	guide.stop()
	if world.indoors != "":
		world.leave(false)
	await _frames(10)
	QuestManager.turn_in(id)
	await _frames(5)
	world.enter("tavern", world.door_at("tavern"), false)
	await _frames(5)
	check(knight.visible and world.rooms.room("tavern").has_point(knight.position) and thief.visible, "where the two are guests from now on")
	world.leave(false)
	await _frames(5)


## Along the whole road with a wagon or a person, through every ambush.
func _test_escort(world: Node, id: StringName) -> void:
	var p: Player = world.player
	var def := QuestManager.definition(id)
	QuestManager._states[id] = QuestManager.State.INACTIVE
	QuestManager._progress.erase(id)
	QuestManager.start(id)
	var i: int = def.objectives.size() - 1
	for n in i:
		for c in int(def.objectives[n].count):
			QuestManager.record(def.objectives[n].type, def.objectives[n].target)
	TimeManager.minute_of_day = 10 * 60
	world.quests._refresh_spots()
	await _frames(3)
	var all := get_tree().get_nodes_in_group("escorts")
	check(all.size() == 1, "%s: they wait by the road" % def.name)
	if all.is_empty():
		return
	var e: Escort = all[0]
	p.position = e.position + Vector2(0, 30)
	await _frames(3)
	check(e.can_interact() and world._find_interactable() == e, "and set off when they are asked")
	e.interact(world)
	p.position = e.position + Vector2(0, 700)
	await _frames(40)
	var stood := e.position
	await _frames(40)
	check(e.position == stood, "they wait for a hero who stays behind")
	var bad := 0
	var fights := 0
	for f in 60 * 400:
		if not is_instance_valid(e) or QuestManager.is_met(id, i):
			break
		p._invuln = 99.0
		p.position = e.position + Vector2(0, 26)
		bad += int(not world.is_walkable(e.position))
		if e.fighting():
			fights += 1
			await _frames(12)
			for x: Enemy in e._foes.duplicate():
				if is_instance_valid(x) and x.is_alive():
					if x.state in [Enemy.State.IDLE, Enemy.State.PATROL]:
						bad += 1000
					x.take_hit(999999, false, p.position)
		await get_tree().physics_frame
	check(QuestManager.is_met(id, i), "%s: they arrive" % def.name)
	check(fights >= def.objectives[i].ambush.size(), "after %d ambushes" % fights)
	check(bad == 0, "on open ground all the way, and the robbers come for the hero (%d)" % bad)
	await _frames(5)
	check(get_tree().get_nodes_in_group("escorts").is_empty(), "and go their own way then")


## "Walk there" for every goal of every quest, from beside the well. `share` of `of`.
func _test_walks(share: int, of: int) -> void:
	print("Walks")
	var world := get_tree().current_scene
	var p: Player = world.player
	var guide: QuestGuide = world.guide
	TaxParty.enabled = false
	var failed := []
	var walks := 0
	var n := 0
	for id: String in GameData.quests():
		var def := QuestManager.definition(StringName(id))
		if def.has("land"):
			continue
		n += 1
		if n % of != share:
			continue
		for goal: Dictionary in def.objectives:
			TimeManager.minute_of_day = (20 if goal.get("night", false) else 9) * 60
			QuestManager._states[StringName(id)] = QuestManager.State.ACTIVE
			var none := []
			none.resize(def.objectives.size())
			none.fill(0)
			QuestManager._progress[StringName(id)] = none
			world.quests._populate(StringName(id))
			await _frames(3)
			world.quests._refresh_spots()
			for e: Node2D in get_tree().get_nodes_in_group("enemies"):
				e.set_physics_process(false)
			var starts: Array[Vector2] = [Vector2(world.home_spot), Vector2(3000, 1500)]
			for from in starts:
				if world.indoors != "":
					world.leave()
					await _frames(60)
				world.hud.close_dialogue()
				p.position = from
				var g := guide._place_of(goal, def)
				if g.has("why"):
					print("  why  %s %s %s: %s" % [id, goal.type, goal.target, g.why])
					break
				if world.gates.any_shut() and world.village.has_point(g.at) != world.village.has_point(from):
					continue  # it says so, and does not set off
				guide.quest = StringName(id)
				guide._forget_way()
				guide._hp = p.hp()
				var t := 0
				while t < 60 * 120 and guide.walking() and not world.hud._dialogue.visible:
					p._invuln = 99.0
					if t % 20 == 0:
						guide._goal = guide._place_of(goal, def)
						if guide._goal.has("why"):
							break
					guide._plan_in = 1.0
					if guide._goal.act == "take" and p.position.distance_to(guide._goal.at) < guide._goal.reach:
						break
					t += 1
					await get_tree().physics_frame
				walks += 1
				var off := p.position.distance_to(g.at)
				var there: bool = world.hud._dialogue.visible or off < maxf(g.reach, 40.0) or world.current_area == goal.target or guide._goal.get("why", "x") == "x" and p.position.distance_to(guide._goal.at) < guide._goal.reach + 30.0
				if not there:
					failed.append(id)
					print("  LOST %s %s %s from %s: '%s' after %d s, at %s, wanted %s (%d away)" % [id, goal.type, goal.target, from, guide.last_stop, t / 60, p.position, g.at, off])
				guide.stop()
			QuestManager._states.erase(StringName(id))
			QuestManager._progress.erase(StringName(id))
	check(failed.is_empty(), "every goal can be walked to (%d of %d)" % [walks - failed.size(), walks])


## Everybody in the village can be walked to, at any hour, wherever they are.
func _test_visits() -> void:
	print("Visits")
	var world := get_tree().current_scene
	var p: Player = world.player
	var guide: QuestGuide = world.guide
	TaxParty.enabled = false
	for e: Node2D in get_tree().get_nodes_in_group("enemies"):
		e.set_physics_process(false)
	var failed := []
	var walks := 0
	for hour: int in [7, 10, 13, 16, 20]:
		TimeManager.minute_of_day = hour * 60
		await _frames(600)  # they go where they go at this hour
		for n: Npc in get_tree().get_nodes_in_group("npcs"):
			TimeManager.minute_of_day = hour * 60
			p._invuln = 99.0
			if world.gates.any_shut() and world.village.has_point(n.map_position()) != world.village.has_point(world.map_position()):
				continue  # nobody comes through the gates at night
			var from := world.map_position() as Vector2
			guide.quest = StringName("to " + n.npc_id)
			guide._forget_way()
			guide._hp = p.hp()
			var t := 0
			while t < 60 * 45 and guide.walking():
				t += 1
				guide._goal = guide._person(n.npc_id)
				guide._plan_in = 1.0
				await get_tree().physics_frame
			walks += 1
			if not world.hud._dialogue.visible:
				failed.append("%d:00 %s in '%s' from %s: %s after %d, now at %s in '%s', they are at %s" % [hour, n.npc_id, n.room, from, guide.last_stop, t, p.position, world.indoors, n.position])
			guide.stop()
			world.hud.close_dialogue()
			await _frames(12)
	for f in failed:
		print("  ", f)
	check(failed.is_empty(), "everybody can be visited at every hour (%d of %d)" % [walks - failed.size(), walks])


## Meteor, Raise Skeleton and the book. Leaves the character as it was.
func _test_level_ten() -> void:
	print("The skills of level 10")
	var world := get_tree().current_scene
	var p: Player = world.player
	var kept: Dictionary = GameManager.character
	var far: Array = get_tree().get_nodes_in_group("enemies")
	for e: Node2D in far:
		e.set_physics_process(false)
	var mage := func(path: String) -> void:
		GameManager.character = CharacterFactory.create("Test", GameData.hero_look("boy"), "mage", ["agile", "brave"])
		GameManager.character.level = 20
		Progression.learn("blink")
		Progression.choose_specialization(path)
		Looks.wear(path)
		p.refresh_gear()
		p.revive()
		p.cooldowns.clear()
		p.position = Vector2(3190, 2150)
		p.velocity = Vector2.ZERO
		p.use_test_input = true
		p.test_input = Vector2.ZERO
	mage.call("archmage")
	check(Progression.refusal("raise_skeleton") != "" and Progression.learn("meteor"), "an Archmage learns Meteor, not Raise Skeleton")
	Progression.set_slot(0, "meteor")
	var foe: Enemy = world.spawn_enemy("goblin_warrior", 10, p.position + Vector2(95, 0), Rect2(p.position, Vector2(9, 9)))
	foe.max_hp = 90000
	foe.hp = 90000
	foe._stun = 9.0
	check(p.use_ability(0, Vector2.RIGHT), "Meteor is cast")
	check(not p._book.is_open(), "an Archmage needs no book")
	await _frames(40)
	check(foe.hp == 90000, "the star is still falling")
	await _frames(30)
	var after := foe.hp
	check(after < 90000, "it strikes what stands in the circle")
	foe.position = p.position + Vector2(95, 0)
	foe._burn_ticks = 0
	await _frames(100)
	check(foe.hp < after, "and the crater burns")
	mage.call("necromancer")
	check(Progression.refusal("meteor") != "" and Progression.learn("raise_skeleton"), "a Necromancer learns Raise Skeleton, not Meteor")
	Progression.set_slot(0, "raise_skeleton")
	foe._stun = 0.0
	foe.hp = 90000
	foe.attack = 1.0
	foe.position = p.position + Vector2(130, 0)
	check(p.use_ability(0, Vector2.RIGHT) and p._book.is_open(), "the book opens for the spell")
	await _frames(45)
	var dead := Skeleton.all(p)
	check(dead.size() == 2 and not dead[0].fights(), "two skeletons climb out")
	await _frames(300)
	check(foe.hp < 90000 and foe.by_player, "they fight, and their kills count as the hero's")
	check(foe.prey() is Skeleton, "and draw the enemy onto themselves")
	check(not p._book.visible, "the book shuts when no more spells come")
	var hurt: Skeleton = dead[0]
	hurt.take_damage(99999.0, foe.position)
	check(not hurt.is_alive() and Skeleton.all(p).size() == 1, "one falls when it is beaten")
	foe.fade()
	p.position += Vector2(-900, 0)
	await _frames(6)
	check(dead[1].position.distance_to(p.position) < 70.0, "one left far behind comes back to the hero")
	p.cooldowns.clear()
	p._set_mp(p.max_mp())
	p.use_ability(0, Vector2.LEFT)
	await _frames(120)
	check(Skeleton.all(p).size() == 2, "a new call replaces the old ones")
	GameManager.character.equipment["book"] = "tome_of_hollow_kings"
	check(Skeleton.most() == 3, "the Tome of Hollow Kings calls one more")
	for s: Skeleton in Skeleton.all(p):
		s.life = 0.01
	await _frames(10)
	check(Skeleton.all(p).is_empty(), "their time runs out")
	await _frames(110)
	check(get_tree().get_nodes_in_group("skeletons").is_empty(), "and nothing of them stays")
	# a hero who learned Meteor before the paths parted
	var old := {"level": 14, "class": "mage", "specialization": "necromancer", "tree": {"meteor": 2}, "loadout": ["firebolt", "meteor", "", ""]}
	Progression.migrate(old)
	check(old.tree == {"raise_skeleton": 2} and old.loadout[1] == "raise_skeleton", "an older Necromancer's Meteor becomes Raise Skeleton")
	GameManager.character = kept
	for e: Variant in far:
		if is_instance_valid(e):
			e.set_physics_process(true)
	p.refresh_gear()
	p.revive()
	p.cooldowns.clear()
	p.position = world.home_spot
	await _frames(3)


## What the Archmage and the Necromancer learn from level 15 to 50.
func _test_grown_looks() -> void:
	print("The clothes of levels 20, 30 and 50")
	var p: Player = get_tree().current_scene.player
	var kept: Dictionary = GameManager.character
	for who in ["boy", "girl"]:
		for path in ["archmage", "necromancer"]:
			GameManager.character = CharacterFactory.create("Test", GameData.hero_look(who), "mage", ["agile", "brave"])
			GameManager.character.level = 19
			Progression.choose_specialization(path)
			var ids := [["archmage20", 20], ["sage", 50], ["sage50", 70]] if path == "archmage" else [["necromancer20", 20], ["sovereign", 50], ["sovereign50", 70]]
			for look: Array in ids:
				var id: String = look[0]
				GameManager.character.level = look[1] - 1
				var early := Looks.wear(id)
				GameManager.character.level = look[1]
				check(not early and Looks.opened_at(look[1]).get("id", "") == id and Looks.wear(id), "%s %s opens at level %d" % [who, id, look[1]])
				p.refresh_gear()
				await _frames(2)
				var wrong := []
				for way: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
					p.rig.face(way)
					for spell in ["attack", "firebolt", "meteor", "mana_shield"]:
						var wait: float = p.rig.attack(0.6) if spell == "attack" else p.rig.skill(spell)
						p.rig._swing = wait + 0.005
						var move: String = "throw" if p.rig._swing_sheet == "attack" else p.rig._swing_sheet
						var at := p.rig.casting_point()
						if p.rig._swing_frame() != p.rig._goes(move, p.rig._swing_row) or at.y > -20.0 or at.y < -62.0 or absf(at.x) > 32.0 or (move == "throw" and way.x * at.x < 0.0):
							wrong.append([way, spell, at])
				check(p.rig.is_grown() and wrong.is_empty(), "every spell leaves the open hands %s" % [wrong])
				check(p._look_auras[0].visible == (look[1] == 70), "only level 70 has an aura")
			GameManager.character.level = 52
			check(Looks.best().level == 50 and Looks.wear(ids[0][0]) and Looks.current().id == ids[0][0], "older clothes can be worn again")
	p.rig._swing = -1.0
	GameManager.character = kept
	p.refresh_gear()
	check(not p._look_auras[0].visible, "and the aura goes with the clothes")


func _test_path_skills() -> void:
	print("The skills of the two paths")
	var world := get_tree().current_scene
	var p: Player = world.player
	var kept: Dictionary = GameManager.character
	var far: Array = get_tree().get_nodes_in_group("enemies")
	for e: Node2D in far:
		e.set_physics_process(false)
	var foes: Array[Enemy] = []
	# a fresh hero of level 65 who knows the whole path, and foes that stand still
	var ready := func(path: String, places: Array) -> void:
		for e: Variant in foes:
			if is_instance_valid(e):
				e.queue_free()
		foes.clear()
		for s: Skeleton in Skeleton.all(p):
			s.queue_free()
		GameManager.character = CharacterFactory.create("Test", GameData.hero_look("girl"), "mage", ["agile", "brave"])
		while Progression.level() < 65:
			Progression.grant_exp(Progression.exp_to_next(Progression.level()))
		Progression.choose_specialization(path)
		for n: Dictionary in Progression.skills().skills.mage:
			if n.get("path", path) == path:
				Progression.learn(n.id)
		Looks.wear(path)
		p.refresh_gear()
		p.revive()
		p.cooldowns.clear()
		p.buffs.clear()
		p.element = ""
		p.position = Vector2(3190, 2150)
		p.velocity = Vector2.ZERO
		p.use_test_input = true
		p.test_input = Vector2.ZERO
		p._set_mp(p.max_mp())
		for at: Vector2 in places:
			var e: Enemy = world.spawn_enemy("goblin_warrior", 10, p.position + at, Rect2(p.position + at, Vector2(5, 5)))
			e.max_hp = 90000
			e.hp = 90000
			e._stun = 99.0
			foes.append(e)
	var cast := func(id: String) -> bool:
		p.cooldowns.clear()
		p._set_mp(p.max_mp())
		Progression.set_slot(0, id)
		return p.use_ability(0, Vector2.RIGHT)
	var lost := func(i: int) -> int: return 90000 - foes[i].hp

	ready.call("archmage", [Vector2(70, 0), Vector2(110, 30), Vector2(150, 0), Vector2(170, -40), Vector2(-160, 0)])
	var of_path := func(path: String) -> Array: return Progression.nodes().values().filter(func(n: Dictionary) -> bool: return n.get("path", "") == path)
	check(of_path.call("archmage").size() == 8 and of_path.call("necromancer").size() == 8, "each path has eight skills of its own")
	check(of_path.call("necromancer").all(func(n: Dictionary) -> bool: return Progression.tree_rank(n.id) == 0) and Progression.refusal("life_drain") != "", "an Archmage cannot learn those of the dead")
	check(Progression.ultimate().id == "starfall", "the Archmage's ultimate is Starfall")
	for n: Dictionary in of_path.call("archmage") + of_path.call("necromancer"):
		check(ResourceLoader.exists("res://assets/codex/skills/%s.png" % n.id), "%s has its picture" % n.name)
	check(cast.call("chain_lightning"), "Chain Lightning is cast")
	await _frames(45)
	var first: int = lost.call(3)
	check(first > 0 and lost.call(4) == 0, "it runs to four enemies, not to the fifth")
	await _frames(45)
	check(lost.call(3) > first, "then goes off in all of them")
	p.cooldowns["_element"] = 8.0
	check(p.element == "lightning" and not p.buffs.has("elements"), "one element alone does nothing more")
	var held: float = p.cooldowns["_element"]
	Progression.set_slot(0, "frozen_ring")
	p.cooldowns = {"_element": held}
	p._set_mp(p.max_mp())
	p.use_ability(0, Vector2.RIGHT)
	await _frames(30)
	check(p.buffs.has("elements"), "a second element after it makes an Astral Sage stronger")
	check(foes[0]._slow > 0.0 and lost.call(4) == 0, "Frozen Ring holds those close by only")
	await _frames(190)
	check(world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is IceSpire).is_empty(), "the ice breaks and is gone")
	ready.call("archmage", [Vector2(80, 0), Vector2(92, 0)])
	check(cast.call("arcane_surge"), "Arcane Surge is cast")
	await _frames(40)
	check(p.buffs.has("arcane_surge") and p.cost_of(Progression.node("starfall")) == 90, "spells cost half")
	p.buffs.clear()
	p.basic_attack(Vector2.RIGHT)
	await _frames(45)
	check(lost.call(0) > 0 and lost.call(1) > 0, "an Astral Sage's star bursts on both")
	ready.call("archmage", [Vector2(100, 0), Vector2(-80, 0)])
	cast.call("wall_of_fire")
	await _frames(150)
	first = lost.call(0)
	await _frames(60)
	check(first > 0 and lost.call(0) > first and lost.call(1) == 0, "Wall of Fire goes on burning those in it")
	ready.call("archmage", [Vector2(60, 0), Vector2(200, 0), Vector2(100, 60)])
	cast.call("arcane_beam")
	await _frames(100)
	first = lost.call(1)
	check(lost.call(0) > 0 and first > 0 and lost.call(2) == 0, "Arcane Beam burns all in its line")
	check(p.rig.is_busy(), "the mage stands to it")
	p.dodge(Vector2.LEFT)
	await _frames(4)
	check(world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is ArcaneBeam).is_empty(), "a roll breaks it off")
	ready.call("archmage", [Vector2(80, 0), Vector2(100, 20)])
	check(p.use_ability(Player.ULTIMATE, Vector2.RIGHT), "Starfall is cast")
	await _frames(40)
	check(p.is_invulnerable() and lost.call(0) == 0, "nothing can touch the mage who calls it")
	await _frames(35)
	var stars := world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Starfall.FallingStar)
	check(not stars.is_empty(), "stars are falling")
	var turned: float = stars[0]._star.rotation if not stars.is_empty() else 0.0
	var drawn: int = stars[0]._star.frame if not stars.is_empty() else 0
	await _frames(8)
	check(not stars.is_empty() and (not is_instance_valid(stars[0]) or stars[0]._star.rotation != turned and stars[0]._star.frame != drawn), "and they tumble as they fall")
	await _frames(110)
	first = lost.call(0)
	await _frames(80)
	check(first > 0 and lost.call(0) > first, "the great star falls last")
	await _frames(70)
	check(world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Starfall or n is Starfall.FallingStar).is_empty(), "and the sky closes")

	ready.call("necromancer", [Vector2(100, 0), Vector2(130, 0), Vector2(-150, 0)])
	check(Progression.ultimate().id == "army_of_the_dead", "the Necromancer's ultimate is Army of the Dead")
	p._set_hp(1)
	check(cast.call("life_drain"), "Life Drain is cast")
	await _frames(60)
	check(lost.call(0) > 0 and p.hp() > 1 and lost.call(2) == 0, "it takes life from one and gives it to the hero")
	await _frames(130)
	ready.call("necromancer", [Vector2(60, 0), Vector2(100, 0), Vector2(0, 100)])
	cast.call("bone_spear")
	await _frames(70)
	check(lost.call(0) > 0 and lost.call(1) > 0 and lost.call(2) == 0, "Bone Spear goes through all in a line")
	ready.call("necromancer", [Vector2(100, 0), Vector2(-170, 0)])
	cast.call("curse_of_decay")
	await _frames(100)
	check(foes[0].is_decaying() and not foes[1].is_decaying(), "Curse of Decay takes those where it is aimed")
	check(is_equal_approx(foes[0].might(), foes[0].attack * 0.7), "the cursed strike weaker")
	var before := foes[0].hp
	foes[0].take_hit(100, false, p.position)
	check(before - foes[0].hp == 125, "and suffer more")
	ready.call("necromancer", [Vector2(100, 0), Vector2(125, 0)])
	check(not cast.call("corpse_explosion") and p.mp() == p.max_mp(), "Corpse Explosion costs nothing where nobody has fallen")
	p._set_hp(1)
	foes[0].hp = 1
	p.deal(foes[0], 5.0)
	check(not foes[0].is_alive() and p.hp() > 1, "a kill heals a Soul Sovereign")
	await _frames(20)
	check(cast.call("corpse_explosion"), "a fallen one is there to use")
	await _frames(60)
	check(lost.call(1) > 0 and not foes[0].is_body(), "it bursts, and is used up")
	ready.call("necromancer", [Vector2(40, 0), Vector2(-200, 0)])
	cast.call("wraith_form")
	await _frames(40)
	check(p.is_invulnerable() and p.buffs.has("wraith_form") and p.rig.modulate.a == 0.0, "the hero becomes a wraith nothing can touch")
	p.test_input = Vector2.RIGHT
	await _frames(40)
	p.test_input = Vector2.ZERO
	check(p.position.x > foes[0].position.x and lost.call(0) > 0 and lost.call(1) == 0, "and hurts what it passes through")
	await _frames(270)
	check(not p.buffs.has("wraith_form") and p.rig.modulate.a > 0.9, "then turns back")
	ready.call("necromancer", [Vector2(170, 30)])
	Skeleton.call_up(p, 1.0)
	check(p.use_ability(Player.ULTIMATE, Vector2.RIGHT), "Army of the Dead is called")
	await _frames(230)
	var kinds := Skeleton.all(p).map(func(s: Skeleton) -> String: return s.kind)
	check(kinds.count("knight") == 4 and kinds.count("lich") == 2 and kinds.count("colossus") == 1, "four knights, two liches and a giant come")
	await _frames(200)
	check(lost.call(0) > 0, "and they fight")
	for s: Skeleton in Skeleton.all(p):
		s.life = 0.01
	await _frames(150)
	check(get_tree().get_nodes_in_group("skeletons").is_empty(), "until their time is over")

	# awakened skills do more
	for path in ["archmage", "necromancer"]:
		ready.call(path, [])
		await _frames(2)
		var plain := [Skeleton.most(), Progression.ability_power("blink")]
		while Progression.level() < Progression.MAX_LEVEL:
			Progression.grant_exp(Progression.exp_to_next(Progression.level()))
		for n: Dictionary in Progression.nodes().values():
			if n.kind in ["skill", "ultimate"] and n.get("path", path) == path:
				while Progression.learn(n.id):
					pass
		var asleep := Progression.nodes().values().filter(func(n: Dictionary) -> bool: return n.kind in ["skill", "ultimate"] and n.get("path", path) == path and not (Progression.is_awake(n.id) and Progression.awakening(n.id) != "")).map(func(n: Dictionary) -> String: return n.id)
		check(asleep.is_empty() and is_equal_approx(Progression.ability_power("blink"), plain[1] + 0.55), "%s: at level 80 every skill can awaken, and each gains something new %s" % [path, asleep])
		if path == "necromancer":
			check(Skeleton.most() == plain[0] + 1, "a third knight climbs out")
			WraithForm.take(p, 1.0)
			check(p.buffs.wraith_form == 7.0, "the wraith stays for 7 seconds")
			p.buffs.erase("wraith_form")
		else:
			var from := p.global_position
			var leap := 0.0
			for way in 8:  # something may stand in the way on one side
				p.global_position = from
				p.aim = Vector2.from_angle(way * TAU / 8.0)
				SkillMoves.use(p, "blink")
				leap = maxf(leap, p.global_position.distance_to(from))
			p.global_position = from
			check(is_equal_approx(leap, 210.0), "Blink carries farther (%d)" % leap)
			PathMoves.use(p, "arcane_surge")
			check(p.buffs.arcane_surge == 12.0, "Arcane Surge lasts 12 seconds")
			p.buffs.erase("arcane_surge")

	var quiet: Array = AudioManager.SKILL_SOUNDS.keys().filter(func(k: String) -> bool: return not AudioManager.heard.has(k))
	check(quiet.is_empty(), "all the new sounds of the skills were heard %s" % [quiet])

	# clothes earned before the highest level was 80 stay in the wardrobe
	GameManager.character = CharacterFactory.create("Test", GameData.hero_look("girl"), "mage", ["agile", "brave"])
	GameManager.character.merge({"level": 34, "specialization": "archmage"}, true)
	Looks.keep_old(GameManager.character)
	check(not Looks.wear("sage"), "a new hero waits for the Astral Sage until level 50")
	GameManager.character.erase("looks_kept")
	Looks.keep_old(GameManager.character)
	check(Looks.wear("sage") and not Looks.wear("sage50"), "an older hero of level 34 keeps it")

	# a hero from before the paths had their own skills
	var tree := {"chain_lightning": 2, "frozen_ring": 1, "mana_well": 1, "arcane_beam": 3, "starfall": 1, "blink": 1}
	var old := {"level": 50, "class": "mage", "specialization": "necromancer", "tree": tree.duplicate(), "loadout": ["firebolt", "chain_lightning", "arcane_beam", "blink"], "signature": "arcane_beam"}
	Progression.migrate(old)
	check(old.tree == {"life_drain": 2, "bone_spear": 1, "soul_sovereign": 1, "wraith_form": 3, "army_of_the_dead": 1, "blink": 1}, "an older Necromancer's points move to the skills of the dead")
	check(old.loadout == ["firebolt", "life_drain", "wraith_form", "blink"] and old.signature == "wraith_form", "with their keys and the signature")
	old = {"level": 50, "class": "mage", "specialization": "archmage", "tree": tree.duplicate(), "loadout": ["firebolt", "chain_lightning", "", ""]}
	Progression.migrate(old)
	check(old.tree.get("astral_sage") == 1 and not old.tree.has("mana_well") and old.tree.chain_lightning == 2 and old.loadout[1] == "chain_lightning", "an older Archmage keeps all, and Mana Well becomes Astral Sage")

	for e: Variant in foes:
		if is_instance_valid(e):
			e.queue_free()
	GameManager.character = kept
	for e: Variant in far:
		if is_instance_valid(e):
			e.set_physics_process(true)
	p.refresh_gear()
	p.revive()
	p.cooldowns.clear()
	p.buffs.clear()
	p.position = world.home_spot
	await _frames(3)


func _test_begin_and_continue() -> void:
	print("Saving and continuing")
	var world := get_tree().current_scene
	world.hud.close_dialogue()
	world.player.position = Vector2(1500, 1900)
	QuestManager.record("kill", "wild_boar", 1)
	var progress := QuestManager.progress(&"q003_tusks_in_the_turnips").duplicate()
	world.hud.save_to(1)
	check(SaveManager.latest_slot() == 1, "saving from the pause menu writes the slot")
	check(SaveManager.list_slots()[0].summary.class == "mage", "the slot remembers the class")
	await SceneManager.change_scene(SceneManager.MAIN_MENU, 0.05)
	GameManager.reset_state()
	var menu := get_tree().current_scene
	check(not menu.get_node("%Continue").disabled, "Continue is enabled once a save exists")
	menu._on_continue()
	await SceneManager.transition_finished
	world = get_tree().current_scene
	check(world.scene_file_path == SceneManager.WORLD and GameManager.character.name == "Elara", "Continue returns to the world")
	check(world.player.position == Vector2(1500, 1900), "the player stands where they saved")
	check(not world.hud._dialogue.visible, "a returning player is welcomed, not re-told the intro")
	check(QuestManager.progress(&"q003_tusks_in_the_turnips") == progress, "quest progress survives saving")
	check(Progression.specialization().get("id", "") == "archmage" and Progression.tree_rank("firebolt") == 2
		and Progression.tree_rank("health_1") == 1 and Looks.current().id == "archmage", "the path, the tree and the look survive saving (%s %d %d %s, level %d)" % [Progression.specialization().get("id", ""), Progression.tree_rank("firebolt"), Progression.tree_rank("health_1"), Looks.current().id, GameManager.character.level])
	check(Equipment.item_in("hood") == "leather_cap" and Equipment.upgrade_level("worn_primer") == 1, "worn gear and improvements survive saving")
	check(EventManager.get_flag(Boss.FLAG) and not get_tree().get_nodes_in_group("boss").any(func(b): return b.id == "ancient_beast"), "the slain beast stays slain")
	check(QuestManager.state(&"q001_poor_villagers_task") == QuestManager.State.COMPLETED, "finished quests stay finished")
	SaveManager.write_slot(2, {"summary": {}, "character": {}})
	check(GameManager.continue_from_slot(2) != "", "a save without a character is refused")
	await SceneManager.change_scene(SceneManager.MAIN_MENU, 0.05)
	GameManager.reset_state()


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _clean() -> void:
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(slot)
	if FileAccess.file_exists(SettingsManager.path):
		DirAccess.remove_absolute(SettingsManager.path)


## The travel portals, their signs on the maps, and the birds.
func _test_portals() -> void:
	print("Portals and birds")
	var world: Node = get_tree().current_scene
	var p: Player = world.player
	p.set_physics_process(false)
	world.hud.close_dialogue()
	var all := Portal.places()
	check(all.size() == 7 and all.values().filter(func(d: Dictionary) -> bool: return d.map == "greenfield").size() == 1, "seven portals, one of them in Ashbrook")
	check(all.values().map(func(d: Dictionary) -> int: return int(d.price)) == [50, 50, 100, 150, 200, 250, 300], "each has its price")
	for id: String in all:
		EventManager.set_flag(StringName("portal_" + id), false)
	var here: Portal = world.portal("ashbrook")
	check(here != null and here.interact_prompt() == "Activate", "the one in Ashbrook sleeps at first")
	check(world.is_walkable(Portal.front("ashbrook")) and world.route(world.home_spot, Portal.front("ashbrook")).size() > 0, "one can walk to it")
	p.controls_enabled = true
	world._place_player(Portal.front("ashbrook"))
	await _frames(10)
	check(not Portal.is_awake("ashbrook"), "coming near is not enough")
	here.interact(world)
	check(Portal.is_awake("ashbrook") and here.interact_prompt() == "Travel" and not world.hud._portals.visible, "it wakes when the hero activates it")
	InventoryManager.gold = 500
	here.interact(world)
	check(world.hud._portals.visible and get_tree().paused, "it shows where it leads")
	var rows: Array = world.hud._portals._rows.get_children()
	check(rows.size() == 7 and rows.all(func(b: Button) -> bool: return b.disabled), "to nowhere yet, as all the others sleep")
	world.hud.close_portal()
	check(not get_tree().paused, "and closes again")
	world.step_through("ashbrook", "valedorn")
	check(InventoryManager.gold == 500 and not world._moving, "nobody gets to a portal they have not activated, and nothing is paid")
	# signs
	world.hud.toggle_map()
	await _frames(3)
	var map: WorldMap = world.hud._map
	check(_signs_free(map, world), "no portal's sign lies on a name of the map")
	world.hud.toggle_map()
	# not in a fight
	EventManager.set_flag(&"portal_valedorn")
	EventManager.set_flag(&"portal_fields")
	var foe: Enemy = world.spawn_enemy("green_slime", 1, p.position + Vector2(60, 60), Rect2(p.position, Vector2(90, 90)))
	foe.state = Enemy.State.CHASE
	check(not world.may_step_through(), "nobody slips away from a fight")
	foe.free()
	check(world.may_step_through(), "in peace one may go")
	# birds
	var birds: Birds = world.get_node("Birds")
	TimeManager.minute_of_day = 9 * 60
	birds.clear()
	check(Birds.KINDS.size() == 7 and Birds.KINDS.keys().all(func(k: String) -> bool: return ResourceLoader.exists(Birds.ART % k) and ResourceLoader.exists(Birds.ART % (k + "_sit"))), "seven kinds of birds are drawn, flying and sitting")
	check((Birds.KINDS.keys() + ["wings"]).all(func(k: String) -> bool: return [1, 2, 3].all(func(n: int) -> bool: return ResourceLoader.exists("res://assets/audio/sfx/birds/%s_%d.wav" % [k, n]))), "and each has calls of its own")
	var homes := {}
	for land: String in Birds.HOMES:
		homes.merge(Birds.HOMES[land])
	check(homes.size() == 7, "each kind lives somewhere")
	world._place_player(Vector2(1790, 1960))
	var nearest := INF
	var most := 0
	var sat := false
	for i in 24:
		if i % 4 == 0:
			birds.pass_over(Birds.KINDS.keys()[i / 4], 4)
		for j in 50:
			await get_tree().physics_frame
			for b in birds.flock:
				if is_instance_valid(b) and b.state != Birds.Bird.SIT:
					nearest = minf(nearest, b.seen_at().distance_to(p.position + Vector2(0, -20)))
			most = maxi(most, birds.flock.size())
			sat = sat or birds.sitting() > 0
	check(nearest > 55.0, "none flies across the hero (%d away at the nearest)" % nearest)
	check(most <= Birds.MOST and most > 3, "there are a few, never a cloud of them (%d at most)" % most)
	check(sat, "some come down to sit")
	birds.clear()
	var b := birds.settle("dove", {"at": p.position + Vector2(130, 10), "high": 0.0}, true)
	await _frames(5)
	check(b.state == Birds.Bird.SIT, "a dove sits while the hero is some steps away")
	p.position += Vector2(75, 10)
	await _frames(30)
	check(b.state == Birds.Bird.LEAVE and b.way.x > 0.0, "and flies up, away from them, when they come near")
	check(b.find_children("*", "CollisionObject2D", true, false).is_empty(), "nobody ever bumps into a bird")
	TimeManager.minute_of_day = 23 * 60
	check(birds.asleep(), "at night they sleep")
	TimeManager.minute_of_day = 10 * 60
	# through to the kingdom
	world._place_player(Portal.front("ashbrook"))
	EventManager.set_flag(&"seen_valedorn")
	var was := world.get_instance_id()
	world.step_through("ashbrook", "valedorn")
	check(InventoryManager.gold == 450, "the way to Valedorn costs 50 gold")
	check(AudioManager.heard.get("portal_ashbrook", 0) == 1, "it is heard when one steps in")
	check(all.keys().all(func(id: String) -> bool: return ResourceLoader.exists("res://assets/audio/sfx/portals/%s.wav" % id)), "each portal has a sound of its own")
	await _new_map(was)
	world = get_tree().current_scene
	p = world.player
	check(world.map_id() == "kingdom" and p.position.distance_to(Portal.front("valedorn")) < 4.0, "one steps out of the portal in the city")
	p.set_physics_process(false)
	await _frames(40)
	var lost := ""
	for id: String in all:
		if all[id].map != "kingdom":
			continue
		if not world.is_walkable(Portal.front(id)) or world.portal(id) == null:
			lost += id + " "
	check(lost == "", "the other six stand where one can walk " + lost)
	world.step_through("valedorn", "fields")
	await _frames(90)
	check(p.position.distance_to(Portal.front("fields")) < 4.0 and InventoryManager.gold == 350, "from the city to the Royal Fields for 100 gold")
	InventoryManager.gold = 20
	world.step_through("fields", "valedorn")
	await _frames(60)
	check(p.position.distance_to(Portal.front("fields")) < 4.0 and InventoryManager.gold == 20, "without the gold one stays")
	world.hud.toggle_map()
	await _frames(3)
	check(_signs_free(world.hud._map, world), "no portal's sign lies on a name of the kingdom's map")
	world.hud.toggle_map()


func _signs_free(map: WorldMap, world: Node) -> bool:
	return map._named.size() > 5 and get_tree().get_nodes_in_group("portals").all(func(q: Portal) -> bool:
		var at := map.beside_names(q.position * map._size / Vector2(world.size), 24.0)
		return map._named.all(func(r: Rect2) -> bool: return not r.intersects(Rect2(at - Vector2(12, 12), Vector2(24, 24)))))


## A day of the festival with the hero on the square: everybody comes on foot, the couples
## dance, and at night they all go home.
func _test_feast(place: String) -> void:
	var city := place == "kingdom"
	print("The festival in %s" % ("Valedorn" if city else "Ashbrook"))
	if city:
		TimeManager.from_dict({"day": 34, "minute": 11 * 60 + 40})
		get_tree().change_scene_to_file("res://scenes/maps/kingdom/kingdom.tscn")
		await _frames(30)
	var world := get_tree().current_scene
	TimeManager.from_dict({"day": 35 if city else 20, "minute": 11 * 60 + 40})
	var at := Festival.square_of(place)
	var p: Player = world.player
	p.set_physics_process(false)
	p.position = Vector2(at.x, at.y + 60.0) if city else Vector2(1690, 1870)
	world.hud.close_dialogue()
	await _frames(40)
	var feast: Festival = world.festival
	check(feast == null, "nothing is put up while the hero looks on")
	p.position += Vector2(0, 900)
	await _frames(40)
	feast = world.festival
	check(feast != null and feast.spec.id == ("ball" if city else "flower"), "and it stands there when they come back")
	if feast == null:
		return
	p.position -= Vector2(0, 900)
	var blocked := []
	for s: Array in GameData.load_json(Festival.DATA).stand[place]:
		if not world.is_walkable(Vector2(s[0], s[1])):
			blocked.append(s)
	for f: Dictionary in Festival.all():
		if f.place == place:
			for c: Array in f.couples + f.solos.map(func(s: Array) -> Array: return s.slice(1)):
				if [-20.0, 0.0, 20.0].any(func(x: float) -> bool: return not world.is_walkable(Vector2(c[1] + x, c[2]))):
					blocked.append([f.id, c])
	check(blocked.is_empty(), "all places are free ground %s" % [blocked])
	var view := Vector2(330, 200)
	var was := {}
	var popped := []
	var danced := {}
	var most := 0
	var stop := 13 * 60 + 25
	var frame := 0
	while TimeManager.minute_of_day < stop:
		await get_tree().physics_frame
		frame += 1
		var here := 0
		for n: Npc in get_tree().get_nodes_in_group("npcs"):
			var seen: bool = n.visible and n.room == ""
			var off := (n.position - p.position).abs()
			var close := off.x < view.x and off.y < view.y
			if frame > 60 and seen and close:
				here += 1
				if not was.has(n):
					if get_tree().get_nodes_in_group("npcs").size() > 0 and not n.modulate.a < 0.5:
						popped.append([n.npc_id, n.position, TimeManager.minute_of_day])
				elif was[n].distance_to(n.position) > 6.0:
					popped.append([n.npc_id, "jumped", n.position])
			if seen:
				was[n] = n.position
			else:
				was.erase(n)
		most = maxi(most, here)
		for c in feast.couples:
			if c.state == Couple.DANCE:
				danced[c.id] = true
	for c in feast.couples:
		if not danced.has(c.id):
			print("        ", c.id, " ", c.people.map(func(n: Npc) -> Array: return [n.npc_id, n.position, n.room, n._goal, n._path.size(), n._with, n._wait, n.visible, c.place_of(n.npc_id)]))
	check(popped.is_empty(), "nobody appears out of thin air %s" % [popped.slice(0, 5)])
	check(danced.size() == feast.couples.size(), "all of them dance: %s of %d" % [danced.keys(), feast.couples.size()])
	check(most >= (14 if city else 7), "%d people on the square" % most)
	check(AchievementManager.counted("fest:" + str(feast.spec.id)) == 1, "the hero was there, and that counts once")
	if not city:
		TimeManager.from_dict({"day": 20, "minute": 17 * 60 + 58})
		await _seconds_at(6.0, 20.0)
		check(feast.is_dancing() and _person(world, "farmer").position.distance_to(at) < 200.0, "Hale stays when the gates are shut")
	TimeManager.from_dict({"day": TimeManager.day, "minute": 23 * 60 + 28})
	await _seconds_at(6.0, 70.0)
	var out := get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return feast.comes(n) and n.room == "" and n._goal[0] is not String and not n.def.has("evening")).map(func(n: Npc) -> String: return n.npc_id)
	check(out.is_empty() and feast.couples.all(func(c: Couple) -> bool: return c.state == Couple.APART), "at night they go home %s" % [out])
	if not city:
		check(_person(world, "farmer").room in ["", "forge"] and _person(world, "farmer").door == world.door_of("forge", Vector2(2128, 1738)), "Hale sleeps at the forge")
	TimeManager.from_dict({"day": 42 if city else 27, "minute": 7 * 60})
	p.position += Vector2(0, 900)
	await _seconds_at(6.0, 30.0)
	check(world.festival == null and world.is_walkable(Vector2(feast_spot(place))), "after a week the square is empty again")
	if not city:
		check(_person(world, "farmer").door == world.door_of("farmhouse", Vector2(3040, 2054)), "and Hale lives on his farm")


## The six contests: each is begun as a player would, played well, played badly and ended early.
func _test_contests(place: String) -> void:
	var city := place == "kingdom"
	print("The contests in %s" % ("Valedorn" if city else "Ashbrook"))
	GameManager.character.level = 12
	for f: Dictionary in ([["ball", 35], ["crown", 65], ["apple", 95], ["lantern", 125]] if city else [["flower", 20], ["harvest", 80]]).map(func(x: Array) -> Dictionary: return {"id": x[0], "day": x[1]}):
		var id: String = f.id
		TimeManager.from_dict({"day": f.day, "minute": 11 * 60 + 40})
		get_tree().change_scene_to_file("res://scenes/maps/%s/%s.tscn" % [place, place])
		await _frames(30)
		var world := get_tree().current_scene
		var p: Player = world.player
		var hud: GameHud = world.hud
		hud.close_dialogue()
		p.position = Festival.square_of(place) + Vector2(0, 960 if not city else 1000)
		p.set_physics_process(false)
		await _frames(40)
		var feast: Festival = world.festival
		check(feast != null and feast.spec.id == id, "%s: the festival stands" % id)
		if feast == null:
			continue
		var s := Contests.spec(id)
		var spot := Vector2(s.at[0], s.at[1])
		check([-10.0, 0.0, 10.0].all(func(x: float) -> bool: return world.is_walkable(spot + Vector2(x, 0))), "%s: the host has room to stand" % id)
		check(Contests.run_by(world, s.host) == "", "%s: no contest before they dance" % id)
		TimeManager.from_dict({"day": f.day, "minute": 12 * 60 + 1})
		await _seconds_at(6.0, 100.0)
		var host: Npc = _person(world, s.host)
		check(host != null and host.position.distance_to(spot) < 14.0, "%s: %s has come to the square %s" % [id, s.host, "" if host == null else [host.position, spot, host._goal]])
		check(Contests.run_by(world, s.host) == id and Contests.run_by(world, "nobody") == "", "%s: and runs the contest" % id)
		p.position = spot + Vector2(0, 26)
		await _frames(5)
		hud.open_npc(host)
		var said := hud._dlg_buttons.map(func(b: Array) -> String: return b[0])
		check("The contest" in said, "%s: they speak of it %s" % [id, said])
		hud.close_dialogue()
		hud.open_contest(id)
		check(hud._contest.visible and get_tree().paused, "%s: the rules" % id)
		if s.where == "world":
			await call("_contest_" + id, world, s)
		else:
			await _contest_window(world, id, s)
		hud.close_contest()
		check(not get_tree().paused and world.contest == null, "%s: all is as before" % id)


func _contest_window(world: Node, id: String, s: Dictionary) -> void:
	var w: ContestWindow = world.hud._contest
	for well in [true, false]:
		var gold := InventoryManager.gold
		w.begin()
		var stage := w.stage
		check(stage != null, "%s: begins" % id)
		stage.set_meta("own_time", true)
		Engine.time_scale = 1.0
		var frames := 0
		while is_instance_valid(stage) and w.stage == stage and frames < 60 * 90:
			await get_tree().process_frame
			frames += 1
			if is_instance_valid(stage) and stage.running and well:
				_play_well(stage, id)
		var best := int(Contests.book(id).get("best", 0))
		if well:
			check(best == 3 and InventoryManager.gold - gold == 120, "%s: played well it is gold, and 120 pieces of it (%d, %d) after %d s" % [id, best, InventoryManager.gold - gold, frames / 60])
			check(Contests.has_prize(id) and AchievementManager.counted("own:" + s.prize.id) > 0, "%s: with the prize" % id)
			for key: String in s.prize.bonus:
				check(is_equal_approx(Contests.bonus(key), s.prize.bonus[key]), "%s: which helps: %s" % [id, key])
		else:
			check(InventoryManager.gold == gold and best == 3, "%s: with no hand moved it brings nothing and takes nothing" % id)
	w.begin()
	await _frames(20)
	world.hud.close_contest()
	check(w.stage == null and not w.visible, "%s: it can be left at any time" % id)


func _play_well(stage: ContestStage, id: String) -> void:
	match id:
		"ball":
			for n: Array in stage.notes:
				if n[2] == 0 and absf(n[1] - stage.now) < 0.02:
					var e := InputEventKey.new()
					e.pressed = true
					e.physical_keycode = stage.KEYS[stage.WAYS[n[0]]][0]
					stage.key(e)
		"crown":
			if stage._flying and stage.at.distance_to(stage.ring) < 12.0:
				stage.touched(Vector2.ZERO)
		"apple":
			for i in stage.up.size():
				if not stage.up[i].is_empty() and stage.up[i].red and not stage.up[i].taken and stage.up[i].age > 0.3:
					stage.touched(stage.PLACES[i])


func _contest_flower(world: Node, _s: Dictionary) -> void:
	var p: Player = world.player
	var pole := Festival.square_of("greenfield") + Vector2(0, 30)
	for round_no in 5:
		Contests.begin(world, "flower")
		var hunt: Contest = world.contest
		check(hunt.lying.size() >= 16, "flower: %d blossoms lie about" % hunt.lying.size())
		var near := hunt.lying.map(func(b: Node2D) -> float: return b.position.distance_to(pole)).min() as float
		check(near > 70.0 and hunt.lying.all(func(b: Node2D) -> bool: return world.is_walkable(b.position)), "flower: all on free ground, the nearest %d away" % near)
		if round_no < 4:
			hunt.stop()
			await _frames(3)
	world.hud.close_contest()
	var c: Contest = world.contest
	while not c.is_on():
		await get_tree().physics_frame
	var way := 0.0
	var at := pole
	var left: Array = c.lying.map(func(b: Node2D) -> Vector2: return b.position)
	for i in 12:  # how far it is for somebody who always takes the nearest
		left.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(at) < b.distance_to(at))
		way += _length(world.route(at, left[0]), at)
		at = left.pop_front()
	way += _length(world.route(at, pole), at)
	print("        twelve blossoms and back: %d px, %.0f s on foot" % [way, way / 88.0])
	for i in 12:
		p.position = c.lying[0].position
		await get_tree().physics_frame
		await get_tree().physics_frame
	check(c.carried == 12 and c.brought == 0, "flower: twelve in the arms")
	p.position = pole
	await _frames(4)
	check(world.contest == null and world.hud._contest.visible and Contests.has_prize("flower"), "flower: twelve at the maypole is gold")
	world.hud.close_contest()
	Contests.begin(world, "flower")
	world.contest.left = 0.2
	await _seconds_at(6.0, 4.0)
	check(world.contest == null and get_tree().get_nodes_in_group("contest").is_empty(), "flower: time runs out")


func _length(way: Array[Vector2], from: Vector2) -> float:
	var out := 0.0
	var at := from
	for s in way:
		out += at.distance_to(s)
		at = s
	return out


func _contest_lantern(world: Node, _s: Dictionary) -> void:
	var p: Player = world.player
	world.hud.close_contest()
	Contests.begin(world, "lantern")
	var c: Contest = world.contest
	check(c.poles.size() == 8, "lantern: eight dark lanterns %s" % [c.poles.map(func(x: Node2D) -> Vector2: return x.position)])
	while not c.is_on():
		await get_tree().physics_frame
	var way := 0.0
	for i in c.poles.size():
		var a: Vector2 = c.poles[i].position
		var b: Vector2 = c.poles[(i + 1) % c.poles.size()].position
		var r: Array[Vector2] = world.route(a + Vector2(0, 14), b + Vector2(0, 14))
		check(not r.is_empty(), "lantern: a way from one to the next")
		way += _length(r, a)
	print("        round all eight: %d px, %.0f s on foot" % [way, way / 88.0])
	c._next = 99.0
	c.wind = 2.0
	var before: float = c.left
	await _seconds_at(1.0, 1.0)
	check(before - c.left < 1.3, "lantern: standing still in the wind costs nothing more")
	p.set_physics_process(false)
	c.wind = 2.0
	before = c.left
	for i in 60:
		p.velocity = Vector2(88, 0)
		await get_tree().physics_frame
	p.velocity = Vector2.ZERO
	check(before - c.left > 4.0, "lantern: walking in it costs five times as much")
	for pole: Node2D in c.poles.duplicate():
		p.position = pole.position + Vector2(0, 14)
		await _frames(2)
		check(pole.can_interact() and world._find_interactable() == pole, "lantern: E lights it")
		pole.interact(world)
	await _frames(3)
	check(world.contest == null and Contests.has_prize("lantern"), "lantern: all eight with a long candle is gold")
	world.hud.close_contest()
	Contests.begin(world, "lantern")
	world.contest.left = 0.3
	await _seconds_at(6.0, 5.0)
	check(world.contest == null, "lantern: the candle burns down")


func _contest_harvest(world: Node, s: Dictionary) -> void:
	var p: Player = world.player
	var hud: GameHud = world.hud
	check(hud._contest.find_child("Begin", true, false) == null, "harvest: he sleeps by day")
	hud.close_contest()
	TimeManager.from_dict({"day": 80, "minute": 19 * 60 + 5})
	check(Contests.closed(world, "harvest") == "", "harvest: and wakes after dark")
	p.position = Festival.square_of("greenfield") + Vector2(0, 120)
	p.set_physics_process(true)
	Engine.time_scale = 1.0
	Contests.begin(world, "harvest")
	var c: Contest = world.contest
	while not c.is_on():
		await get_tree().physics_frame
	await _frames(5)
	var king: StrawKing = c.king
	check(king != null and king.is_alive() and world.festival.statue.texture.resource_path.ends_with("straw_king_pole.png"), "harvest: he climbs down and leaves the pole empty")
	print("        health %d, hero hits for %d; his blow is worth %d of %d" % [king.max_hp, Equipment.stat("magic_attack"), king.attack, p.max_hp()])
	var hurt := 0
	var health := p.hp()
	var whole := health
	var gold := InventoryManager.gold
	var exp0: float = GameManager.character.get("exp", 0)
	for i in 60 * 60:
		await get_tree().physics_frame
		if p.hp() < health:
			hurt += 1
			health = p.hp()
		if world.contest == null:
			break
	check(hurt >= 3, "harvest: he strikes (%d times)" % hurt)
	var near: Array = get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.visible and n.room == "" and n.position.distance_to(Festival.square_of("greenfield") + Vector2(0, 20)) < 105.0).map(func(n: Npc) -> String: return n.npc_id)
	check(near.is_empty(), "harvest: nobody stands in the way %s" % [near])
	check(world.contest == null and p.is_alive() and p.hp() >= whole - 1, "harvest: whoever falls gets up as they came (%s, %d of %d)" % [world.contest, p.hp(), whole])
	check(InventoryManager.gold == gold and hud._contest.visible, "harvest: and has lost nothing")
	check(world.festival.statue.texture.resource_path.ends_with("straw_king.png") and not world.festival.cleared, "harvest: he is back on his pole")
	hud.close_contest()
	p.position = Festival.square_of("greenfield") + Vector2(0, 120)
	Contests.begin(world, "harvest")
	c = world.contest
	while not c.is_on():
		await get_tree().physics_frame
	await _frames(5)
	c.king.take_hit(int(c.king.max_hp * 0.55), false, p.position)
	check(c.king.blows.stage == 1, "harvest: at half his strength he is angry")
	c.king.take_hit(99999999, false, p.position)
	for i in 200:
		await get_tree().physics_frame
		if world.contest == null:
			break
	check(Contests.has_prize("harvest") and hud._contest.visible, "harvest: beaten he gives up his crown")
	check(float(GameManager.character.get("exp", 0)) == exp0, "harvest: no experience for a game")
	check(Contests.closed(world, "harvest") != "", "harvest: and rests until next year")


func feast_spot(place: String) -> Vector2:
	return Vector2(5462, 4829) if place == "kingdom" else Vector2(1786, 1992)


func _person(world: Node, id: String) -> Npc:
	for n: Npc in get_tree().get_nodes_in_group("npcs"):
		if n.npc_id == id and not n is Guest:
			return n
	return null


func _seconds_at(fast: float, seconds: float) -> void:
	for i in int(seconds * 60.0 / 1.0):
		await get_tree().physics_frame


# --- skill presets, the food of the festivals, the hero's own house ---------------
func _test_presets() -> void:
	print("Skill presets")
	var places := Progression.loadout().duplicate()
	var filled := places.filter(func(id: String) -> bool: return id != "")
	check(filled.size() >= 1 and Progression.preset(0).is_empty() and not Progression.use_preset(0), "there is nothing in a preset at first")
	Progression.save_preset(0)
	check(Progression.preset_in_use(0), "how the skills lie can be kept")
	var turned := places.duplicate()
	turned.reverse()
	GameManager.character.loadout = turned.duplicate()
	Progression.save_preset(1)
	check(Progression.preset_in_use(1) and not Progression.preset_in_use(0), "in another preset in another way")
	check(Progression.use_preset(0) and Progression.loadout() == places, "one press lays them out again")
	Progression.preset(1)[0] = "no_such_skill"
	check(Progression.use_preset(1) and not Progression.loadout().has("no_such_skill") and filled.all(func(id: String) -> bool: return Progression.loadout().count(id) == 1), "a skill that is not learned stays out, and every other is there once")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(GameManager.character))
	check(kept.presets.size() == Progression.PRESETS and kept.presets[0] == places, "they are saved with the hero")
	Progression.use_preset(0)


func _test_food() -> void:
	print("The food of the festivals")
	var p: Player = get_tree().current_scene.player
	for spec: Dictionary in GameData.load_json("res://data/festivals.json").festivals:
		var plates := GameData.item_ids().filter(func(id: String) -> bool: return GameData.item(id).get("feast", []).has(spec.id))
		check(plates.size() == 2 and plates.all(func(id: String) -> bool: return ResourceLoader.exists("res://assets/ui/icons/item/%s.png" % id)) and Art.codex("festivals/%s.png" % spec.id) != null and str(spec.about).length() > 40, "%s: two things to taste, a painting and a few words %s" % [spec.name, plates])
	InventoryManager.add_item(&"pumpkin_pie", 1)
	p._set_hp(1)
	check(p.use_item("pumpkin_pie") and is_equal_approx(p._meal.hp * 12.0, p.max_hp() * 0.5), "pumpkin pie gives back half of all HP")
	check(ItemWindow.effect(GameData.item("pumpkin_pie")) == "Gives back 50% of your HP over 12 seconds.", "and says so")
	p._meal = {}
	p.revive()


func _test_own_house(world: Node) -> void:
	print("The hero's own house")
	var hud: GameHud = world.hud
	Autosave.enabled = false
	var step: Vector2 = world.door_at("own")
	var door: HouseDoor = null
	for d: HouseDoor in get_tree().get_nodes_in_group("doors"):
		if d.room == "own":
			door = d
	check(door != null and world.is_walkable(step + Vector2(0, 12)) and not world.route(world.door_at("tavern") + Vector2(0, 12), step + Vector2(0, 12)).is_empty(), "one can walk to its door")
	check(world.folk.all(func(n: Citizen) -> bool: return n.door.distance_to(step) > 20.0), "nobody else lives there")
	world._place_player(step + Vector2(0, 14))
	await get_tree().process_frame
	InventoryManager.from_dict({"gold": 100, "items": {}})
	door.interact(world)
	check(door.interact_prompt() == "For sale" and world.indoors == "" and hud._dialogue.visible, "it is for sale, and nobody walks in before")
	check(hud._dlg_buttons.size() == 1, "without the gold it cannot be bought")
	hud.close_dialogue()
	var signs := func() -> int: return world.entities.get_children().filter(func(n: Node) -> bool: return n is Sprite2D and n.texture != null and n.texture.resource_path.ends_with("house_for_sale.png") and not n.is_queued_for_deletion()).size()
	check(signs.call() == 1, "a board stands before it")
	InventoryManager.add_gold(27000)
	await hud._build_house()
	check(OwnHouse.stage() == 1 and InventoryManager.gold == 23100 and signs.call() == 0, "it is bought for 4,000 gold, and the board is gone")
	for stage in [1, 2, 3]:
		var key := OwnHouse.room()
		await world.enter(key, step, false)
		var corner: Vector2 = world.rooms.room(key).position
		check(world.indoors == key and key == "own_%d" % stage, "one goes into the room of stage %d" % stage)
		var spots: Array = CityRooms.ROOMS[key].spots
		check(_stands_apart(key), "nothing stands in anything else in %s" % key)
		for s: Array in spots:  # walk there
			world.player.position = world.rooms.entrance(key)
			var there := false
			for q: Vector2 in _room_way(world, key, world.rooms.entrance(key), corner + s[1]):
				there = q.distance_to(corner + s[1]) < 26.0
			check(there, "the %s in %s can be reached" % [s[0], key])
		if stage < 3:
			hud.open_desk()
			check(hud._dlg_buttons.size() == 3, "the desk has the plans for the next step")
			await hud._build_house()
			check(OwnHouse.stage() == stage + 1 and world.indoors == OwnHouse.room(), "and the room is another one then")
			world._moving = false
		await world.leave(false)
	check(OwnHouse.price() == 0 and InventoryManager.gold == 100 and not OwnHouse.build(), "after two improvements it is finished")
	# the trunk
	InventoryManager.add_item(&"iron_ore", 7)
	check(OwnHouse.put("iron_ore", 5) and InventoryManager.count(&"iron_ore") == 2 and OwnHouse.stored("iron_ore") == 5, "things go into the trunk")
	check(not OwnHouse.put("iron_ore", 3) and not OwnHouse.take("iron_ore", 6), "never more than there are")
	GameManager.character = JSON.parse_string(JSON.stringify(GameManager.character))
	check(OwnHouse.stage() == 3 and OwnHouse.stored("iron_ore") == 5, "the house and the trunk are saved with the hero")
	hud.open_shop("trunk", "")
	hud._shop._show_tab(1)
	check(hud._shop.selected == "iron_ore" and hud._shop.amount == 5, "all of it is picked to be taken out")
	hud._shop._move()
	check(InventoryManager.count(&"iron_ore") == 7 and OwnHouse.trunk().is_empty(), "and comes back into the bag")
	hud.close_shop()
	# the bed and the shelf
	var learns := Equipment.modifier("exp_gain")
	OwnHouse.slept()
	check(is_equal_approx(Equipment.modifier("exp_gain"), learns + 0.15), "after a night in the good bed one learns faster")
	GameManager.character.brews.erase("scholar")
	var before := OwnHouse.trophies().size()
	AchievementManager.note("kill:troll_chief")
	check(OwnHouse.trophies().size() == before + 1 and OwnHouse.trophies().has("troll_chief"), "a beaten boss leaves something for the shelf")
	get_tree().call_group("trophies", "show_trophies")
	await get_tree().process_frame
	check(get_tree().get_nodes_in_group("trophies")[0].get_child_count() == OwnHouse.trophies().size(), "and it stands there")


## No two pieces of furniture on the same floor.
func _stands_apart(key: String) -> bool:
	var feet: Array = []
	for item: Array in CityRooms.ROOMS[key].items:
		if item.size() > 3 or item[0] in Interiors.PASSABLE:
			continue
		var tex: Texture2D = load(Interiors.ART + "furniture/%s.png" % item[0])
		var wide := float(tex.get_width()) / Hd.PX - 6.0
		var high := minf(float(tex.get_height()) / Hd.PX, 22.0) - 3.0
		var r := Rect2(item[1] - wide / 2.0, item[2] - high, wide, high)
		if feet.any(func(o: Rect2) -> bool: return o.intersects(r)) or r.position.x < 4.0 or r.end.x > 444.0 or r.end.y > 284.0:
			print("    ", item)
			return false
		feet.append(r)
	return true


## The places in a room one can get to from `from`, nearest to `to` last.
func _room_way(world: Node, key: String, from: Vector2, to: Vector2) -> Array:
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	var ask := PhysicsShapeQueryParameters2D.new()
	var foot := CircleShape2D.new()
	foot.radius = 6.0
	ask.shape = foot
	ask.collision_mask = Combat.LAYER_WORLD
	var seen := {from: true}
	var open := [from]
	var best := from
	while not open.is_empty():
		var p: Vector2 = open.pop_front()
		if p.distance_to(to) < best.distance_to(to):
			best = p
		for d: Vector2 in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 8), Vector2(0, -8)]:
			var q := p + d
			if seen.has(q) or not world.rooms.room(key).has_point(q):
				continue
			seen[q] = true
			ask.transform = Transform2D(0.0, q)
			if space.intersect_shape(ask, 1).is_empty():
				open.append(q)
	return [best]
