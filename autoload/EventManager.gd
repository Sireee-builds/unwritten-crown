extends Node
## Two jobs:
## 1. A global signal bus, so systems can react to each other without direct
##    references (combat emits enemy_defeated, quests listen for it).
## 2. A registry of scheduled story events (GDD section 32). Events are plain
##    dictionaries for now; Phase 9 moves them into data/story_events/.

signal enemy_defeated(enemy_id: StringName, level: int)
signal item_gathered(item_id: StringName, amount: int)
signal npc_talked(npc_id: StringName)
signal location_discovered(location_id: StringName)
signal story_flag_set(flag: StringName, value: Variant)
signal story_event_triggered(event_id: StringName)

## event_id -> {"day": int, "minute": int, "location": String, "conditions": Array, "completed": bool}
var _events: Dictionary = {}
var _flags: Dictionary = {}


func _ready() -> void:
	TimeManager.time_changed.connect(_on_time_changed)


func set_flag(flag: StringName, value: Variant = true) -> void:
	_flags[flag] = value
	story_flag_set.emit(flag, value)


func get_flag(flag: StringName, default: Variant = false) -> Variant:
	return _flags.get(flag, default)


func register_event(event_id: StringName, definition: Dictionary) -> void:
	var entry := {"day": 1, "minute": 0, "location": "", "conditions": [], "completed": false}
	entry.merge(definition, true)
	_events[event_id] = entry


func is_event_completed(event_id: StringName) -> bool:
	return _events.get(event_id, {}).get("completed", false)


func complete_event(event_id: StringName) -> void:
	if _events.has(event_id):
		_events[event_id].completed = true


## Events whose start time has arrived, whose flag conditions hold, and that
## are not yet completed.
func due_events() -> Array[StringName]:
	var due: Array[StringName] = []
	var now := TimeManager.absolute_minutes()
	for id in _events:
		var e: Dictionary = _events[id]
		if e.completed:
			continue
		if (int(e.day) - 1) * TimeManager.MINUTES_PER_DAY + int(e.minute) > now:
			continue
		var ok := true
		for flag in e.conditions:
			if not get_flag(flag):
				ok = false
				break
		if ok:
			due.append(id)
	return due


func to_dict() -> Dictionary:
	var completed: Array = []
	for id in _events:
		if _events[id].completed:
			completed.append(String(id))
	var flags := {}
	for f in _flags:
		flags[String(f)] = _flags[f]
	return {"flags": flags, "completed_events": completed}


func from_dict(data: Dictionary) -> void:
	_flags.clear()
	for f in data.get("flags", {}):
		_flags[StringName(f)] = data.flags[f]
	for id in data.get("completed_events", []):
		if _events.has(StringName(id)):
			_events[StringName(id)].completed = true


func reset() -> void:
	_flags.clear()
	for id in _events:
		_events[id].completed = false


func _on_time_changed(_day: int, _minute: int) -> void:
	for id in due_events():
		story_event_triggered.emit(id)
