extends Node
## Game-wide state and flow: starting, continuing, loading and quitting,
## and gathering every system's state into one save. Individual systems own
## their own data; this manager only coordinates them.

signal new_game_started
signal game_state_loaded

const TITLE := "The Unwritten Crown"
const TAGLINE := "No bloodline defines you. No throne awaits you. Your legacy is yours to write."

## The created character. Filled in by character creation (Phase 2).
var character: Dictionary = {}


func _ready() -> void:
	get_tree().root.theme = UITheme.build()


func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


func start_new_game() -> void:
	reset_state()
	new_game_started.emit()
	SceneManager.change_scene(SceneManager.CHARACTER_CREATION)


func reset_state() -> void:
	character = {}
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


func save_to_slot(slot: int) -> bool:
	return SaveManager.write_slot(slot, collect_save_data())


## Loads a slot into memory. Returns "" on success or a player-facing error.
## Once the world exists (Phase 3) this also moves the player into it.
func load_from_slot(slot: int) -> String:
	var result := SaveManager.load_slot(slot)
	if not result.ok:
		return result.error
	apply_save_data(result.save.data)
	return ""


func quit_game() -> void:
	AudioManager.stop_music(0.4)
	await SceneManager.fade_out(0.4)
	get_tree().quit()
