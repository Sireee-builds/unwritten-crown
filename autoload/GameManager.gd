extends Node
## Game-wide state and flow: starting, continuing, loading and quitting,
## and gathering every system's state into one save. Individual systems own
## their own data; this manager only coordinates them.

signal new_game_started
signal story_started
signal game_state_loaded
signal exp_gained(amount: int)
signal leveled_up(level: int)

const TITLE := "The Unwritten Crown"
const TAGLINE := "No bloodline defines you. No throne awaits you. Your legacy is yours to write."

## The created character (see CharacterFactory.create for its fields).
var character: Dictionary = {}
## The save slot this game was last loaded from or saved to; 0 for none yet.
var slot := 0


func _ready() -> void:
	get_tree().root.theme = UITheme.build()


func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


func start_new_game() -> void:
	reset_state()
	new_game_started.emit()
	SceneManager.change_scene(SceneManager.CHARACTER_CREATION)


## Called by character creation once the player confirms: stores the new
## character, hands out the starting kit and enters the world.
func begin_story(new_character: Dictionary) -> void:
	reset_state()
	character = new_character
	CharacterFactory.grant_starting_kit()
	if TestHero.on():
		TestHero.grow()
	EventManager.set_flag(&"prologue_started")
	story_started.emit()
	SceneManager.change_scene(SceneManager.world_path())


## Loads a slot and enters the world. Returns "" or a player-facing error.
func continue_from_slot(from: int) -> String:
	var error := load_from_slot(from)
	if error == "":
		SceneManager.change_scene(SceneManager.world_path())
	return error


func has_character() -> bool:
	return not character.is_empty()


func reset_state() -> void:
	character = {}
	slot = 0
	TimeManager.reset()
	InventoryManager.reset()
	QuestManager.reset()
	EventManager.reset()


## Every system's state as one dictionary, ready for SaveManager.
func collect_save_data() -> Dictionary:
	return {
		"summary": {
			"name": character.get("name", "Unnamed"),
			"class": character.get("class", ""),
			"level": character.get("level", 1),
			"day": TimeManager.day,
		},
		"character": character.duplicate(true),
		"time": TimeManager.to_dict(),
		"inventory": InventoryManager.to_dict(),
		"quests": QuestManager.to_dict(),
		"story": EventManager.to_dict(),
	}


func apply_save_data(data: Dictionary) -> void:
	reset_state()
	character = data.get("character", {})
	TimeManager.from_dict(data.get("time", {}))
	InventoryManager.from_dict(data.get("inventory", {}))
	QuestManager.from_dict(data.get("quests", {}))
	EventManager.from_dict(data.get("story", {}))
	game_state_loaded.emit()


func save_to_slot(to: int) -> bool:
	var ok := SaveManager.write_slot(to, collect_save_data())
	if ok:
		slot = to
	return ok


## Loads a slot into memory. Returns "" on success or a player-facing error.
func load_from_slot(from: int) -> String:
	var result := SaveManager.load_slot(from)
	if not result.ok:
		return result.error
	var data: Dictionary = result.save.data
	if GameData.get_class_data(str(data.get("character", {}).get("class", ""))).is_empty():
		return "This save has no character in it."
	apply_save_data(data)
	slot = from
	Progression.migrate(character)
	Looks.keep_old(character)
	Equipment.migrate(character)
	if float(character.get("hp", 1)) < 1.0:  # older games could be saved in the moment of falling
		character.hp = int(Equipment.stat("hp"))
		character.erase("position")
	return ""


const FAREWELL := """
(function () {
	const page = document.createElement('div');
	page.style.cssText = 'position:fixed;inset:0;z-index:9;background:#0c0b10;color:#e8dfcc;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;font-family:Georgia,serif;text-align:center;padding:24px';
	const title = document.createElement('h1');
	title.textContent = 'The game is closed';
	title.style.cssText = 'margin:0;font-size:34px;font-weight:normal;color:#d8b36a';
	const words = document.createElement('p');
	words.textContent = 'Thank you for playing. You can close this tab now.';
	words.style.cssText = 'margin:0;font-size:18px';
	const again = document.createElement('button');
	again.textContent = 'Play again';
	again.style.cssText = 'font:18px Georgia,serif;padding:10px 26px;color:#fff3d8;background:#7a4a22;border:2px solid #b98a4e;border-radius:8px;cursor:pointer';
	again.onclick = function () { window.location.reload(); };
	page.append(title, words, again);
	document.body.appendChild(page);
	window.setTimeout(function () { window.close(); }, 3500);
})();
"""


func quit_game() -> void:
	AudioManager.stop_music(0.4)
	await SceneManager.fade_out(0.4)
	if OS.has_feature("web"):  # a page may not close its own tab: leave a last page behind
		JavaScriptBridge.eval(FAREWELL, true)
		# the browser stores saves a moment after they are written: closing at once loses them
		JavaScriptBridge.force_fs_sync()
		await get_tree().create_timer(2.5).timeout
	get_tree().quit()
