extends Node
## Versioned JSON save slots with validation (GDD section 57).
## Phase 12 adds autosave and the full save screen; the format, validation
## and slot handling are in place from the start so every later system
## plugs into the same file.

signal game_saved(slot: int)
signal game_loaded(slot: int)

const SAVE_VERSION := 1
const SLOT_COUNT := 3
const REQUIRED_KEYS := ["version", "game", "saved_at", "data"]

## Tests point this at a scratch folder so they never touch real saves.
var save_dir := "user://saves"


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_dir, slot]


func has_any_save() -> bool:
	for slot in range(1, SLOT_COUNT + 1):
		if read_slot(slot).ok:
			return true
	return false


## The valid slot saved most recently, or 0 if there is none.
func latest_slot() -> int:
	var best := 0
	var best_time := -1
	for slot in range(1, SLOT_COUNT + 1):
		var result := read_slot(slot)
		if result.ok and int(result.save.saved_at) > best_time:
			best_time = int(result.save.saved_at)
			best = slot
	return best


## One entry per slot: {slot, exists, ok, error, summary, saved_at}.
func list_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in range(1, SLOT_COUNT + 1):
		var result := read_slot(slot)
		var entry := {
			"slot": slot,
			"exists": FileAccess.file_exists(slot_path(slot)),
			"ok": result.ok,
			"error": result.error,
			"summary": {},
			"saved_at": 0,
		}
		if result.ok:
			entry.summary = result.save.data.get("summary", {})
			entry.saved_at = int(result.save.saved_at)
		out.append(entry)
	return out


func write_slot(slot: int, data: Dictionary) -> bool:
	if slot < 1 or slot > SLOT_COUNT:
		push_error("Invalid save slot %d" % slot)
		return false
	DirAccess.make_dir_recursive_absolute(save_dir)
	var payload := {
		"version": SAVE_VERSION,
		"game": "the_unwritten_crown",
		"saved_at": int(Time.get_unix_time_from_system()),
		"data": data,
	}
	var tmp_path := slot_path(slot) + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write save: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	# Write to a temporary file first so a crash never leaves half a save.
	DirAccess.remove_absolute(slot_path(slot))
	var err := DirAccess.rename_absolute(tmp_path, slot_path(slot))
	if err != OK:
		push_error("Could not finalise save: %s" % error_string(err))
		return false
	game_saved.emit(slot)
	return true


## Reads and validates a slot. Returns {ok, error, save}. `error` is a
## message suitable for showing to the player.
func read_slot(slot: int) -> Dictionary:
	var path := slot_path(slot)
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Empty slot", "save": {}}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return {"ok": false, "error": "This save is damaged and cannot be loaded.", "save": {}}
	var problem := validate(parsed)
	if problem != "":
		return {"ok": false, "error": problem, "save": {}}
	return {"ok": true, "error": "", "save": _migrate(parsed)}


## Returns "" if the save is usable, otherwise a player-facing reason.
func validate(save: Dictionary) -> String:
	for key in REQUIRED_KEYS:
		if not save.has(key):
			return "This save is damaged and cannot be loaded."
	if save.game != "the_unwritten_crown":
		return "This file is not a save for The Unwritten Crown."
	if not save.data is Dictionary:
		return "This save is damaged and cannot be loaded."
	var version := int(save.version)
	if version > SAVE_VERSION:
		return "This save was made by a newer version of the game."
	if version < 1:
		return "This save is damaged and cannot be loaded."
	return ""


func delete_slot(slot: int) -> void:
	if FileAccess.file_exists(slot_path(slot)):
		DirAccess.remove_absolute(slot_path(slot))


func load_slot(slot: int) -> Dictionary:
	var result := read_slot(slot)
	if result.ok:
		game_loaded.emit(slot)
	return result


## Upgrades older save formats step by step. Version 1 is the first format.
func _migrate(save: Dictionary) -> Dictionary:
	return save
