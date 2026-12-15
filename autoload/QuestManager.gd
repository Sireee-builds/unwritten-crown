extends Node
## Quest state tracking. Phase 7 adds the quest database, objectives,
## rewards and the journal UI; this core already saves and loads states.

signal quest_started(quest_id: StringName)
signal quest_completed(quest_id: StringName)
signal quest_failed(quest_id: StringName)

enum State { INACTIVE, ACTIVE, COMPLETED, FAILED }

var _states: Dictionary = {}  # quest_id -> State
var _tracked: Array[StringName] = []


func state(quest_id: StringName) -> State:
	return _states.get(quest_id, State.INACTIVE)


func start(quest_id: StringName) -> bool:
	if state(quest_id) != State.INACTIVE:
		return false
	_states[quest_id] = State.ACTIVE
	quest_started.emit(quest_id)
	return true


func complete(quest_id: StringName) -> bool:
	if state(quest_id) != State.ACTIVE:
		return false
	_states[quest_id] = State.COMPLETED
	_tracked.erase(quest_id)
	quest_completed.emit(quest_id)
	return true


func fail(quest_id: StringName) -> bool:
	if state(quest_id) != State.ACTIVE:
		return false
	_states[quest_id] = State.FAILED
	_tracked.erase(quest_id)
	quest_failed.emit(quest_id)
	return true


func set_tracked(quest_id: StringName, tracked: bool) -> void:
	if tracked and state(quest_id) == State.ACTIVE and not _tracked.has(quest_id):
		_tracked.append(quest_id)
	elif not tracked:
		_tracked.erase(quest_id)


func tracked() -> Array[StringName]:
	return _tracked.duplicate()


func to_dict() -> Dictionary:
	var states := {}
	for id in _states:
		states[String(id)] = _states[id]
	var tracked_ids: Array = []
	for id in _tracked:
		tracked_ids.append(String(id))
	return {"states": states, "tracked": tracked_ids}


func from_dict(data: Dictionary) -> void:
	reset()
	for id in data.get("states", {}):
		var s := int(data.states[id])
		if s >= State.INACTIVE and s <= State.FAILED:
			_states[StringName(id)] = s
	for id in data.get("tracked", []):
		set_tracked(StringName(id), true)


func reset() -> void:
	_states.clear()
	_tracked.clear()
