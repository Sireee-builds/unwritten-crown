extends Node
## Walks through every screen that comes before the world. Two uses:
## with --verbose the engine names all it loads, from which tools/pack_vercel.py
## learns what the first download must hold; and run on that first download
## alone (--main-pack) it shows that nothing is missing from it.


func _ready() -> void:
	Autosave.enabled = false
	SaveManager.save_dir = "user://tour_saves"
	var stand_in := Node.new()
	get_tree().root.add_child.call_deferred(stand_in)
	await get_tree().process_frame
	get_tree().current_scene = stand_in
	GameManager.character = CharacterFactory.create("Rowan", GameData.hero_look("boy"), "mage", ["agile", "resourceful"])
	CharacterFactory.grant_starting_kit()
	SaveManager.write_slot(1, GameManager.collect_save_data())
	if "--world" in OS.get_cmdline_user_args():  # only the world, for the other list
		await SceneManager.change_scene(SceneManager.WORLD, 0.01)
		print("TOUR DONE")
		get_tree().quit()
		return
	for touch in [false, true]:
		InputManager.set_touch(touch)
		for path in [SceneManager.MAIN_MENU, SceneManager.CREDITS, SceneManager.SETTINGS, SceneManager.LOAD_GAME, SceneManager.CHARACTER_CREATION]:
			await SceneManager.change_scene(path, 0.01)
			await _look(get_tree().current_scene)
	print("TOUR DONE")
	get_tree().quit()


func _look(scene: Node) -> void:
	for tabs: TabContainer in scene.find_children("*", "TabContainer", true, false):
		for i in tabs.get_tab_count():
			tabs.current_tab = i
			await get_tree().process_frame
	if scene.has_method("_choose_hero"):
		for who in ["girl", "boy"]:
			scene._choose_hero(who)
			await get_tree().create_timer(0.3).timeout
		scene._name_edit.text = "Rowan"
		for id in scene._trait_buttons:
			scene._show_trait(id)
		for id in scene._trait_buttons.keys().slice(0, GameData.trait_pick_count()):
			scene._trait_buttons[id].button_pressed = true
		for i in 3:
			scene._show_step(i)
			await get_tree().create_timer(0.2).timeout
	await get_tree().create_timer(0.3).timeout
