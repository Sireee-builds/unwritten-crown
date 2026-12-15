extends Node
## Automated checks for the project foundation.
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
	_test_autoloads()
	_test_input_map()
	_test_time()
	_test_inventory()
	_test_quests()
	_test_save_roundtrip()
	_test_save_validation()
	_test_scenes_instantiate()
	await _test_transitions()
	_clean()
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
	GameManager.character = {"name": "Aren", "class": "warrior", "level": 3}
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
			SceneManager.SETTINGS, SceneManager.CREDITS, "res://scenes/ui/menu_background.tscn"]:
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


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _clean() -> void:
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(slot)
	if FileAccess.file_exists(SettingsManager.path):
		DirAccess.remove_absolute(SettingsManager.path)
