extends Node
## Quest state and progress. Definitions live in data/quests/quests.json;
## this manager tracks which quests are active, counts objective progress
## from game events (record), and hands out rewards on turn-in.

signal quest_started(quest_id: StringName)
signal quest_completed(quest_id: StringName)
signal quest_failed(quest_id: StringName)
signal quest_progressed(quest_id: StringName)

enum State { INACTIVE, ACTIVE, COMPLETED, FAILED }

var _states: Dictionary = {}  # quest_id -> State
var _tracked: Array[StringName] = []
var _progress: Dictionary = {}  # quest_id -> Array[int], one count per objective


func state(quest_id: StringName) -> State:
	return _states.get(quest_id, State.INACTIVE)


func definition(quest_id: StringName) -> Dictionary:
	return GameData.quest(String(quest_id))


## Inactive and every prerequisite quest completed.
func is_available(quest_id: StringName) -> bool:
	if state(quest_id) != State.INACTIVE or definition(quest_id).is_empty():
		return false
	for req in definition(quest_id).get("requires", []):
		if state(StringName(req)) != State.COMPLETED:
			return false
	return true


func start(quest_id: StringName) -> bool:
	if state(quest_id) != State.INACTIVE:
		return false
	_states[quest_id] = State.ACTIVE
	var objectives: Array = definition(quest_id).get("objectives", [])
	var counts: Array = []
	counts.resize(objectives.size())
	counts.fill(0)
	_progress[quest_id] = counts
	# a regional boss slain before the quest was given still counts
	for i in objectives.size():
		if objectives[i].type == "kill" and objectives[i].target == "ancient_beast" and EventManager.get_flag(&"boss_beast_defeated"):
			counts[i] = int(objectives[i].count)
	# as do materials already carried
	for i in objectives.size():
		if objectives[i].type == "gather":
			counts[i] = mini(int(objectives[i].count), InventoryManager.count(StringName(objectives[i].target)))
	set_tracked(quest_id, true)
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


## Counts an event toward every active quest that wants it.
## kind is "gather", "kill" or "visit"; target an item, enemy or area id.
func record(kind: String, target: String, amount := 1) -> void:
	for id in _states:
		if _states[id] != State.ACTIVE:
			continue
		var objectives: Array = definition(id).get("objectives", [])
		var counts: Array = _progress.get(id, [])
		var changed := false
		for i in objectives.size():
			var o: Dictionary = objectives[i]
			if o.type == kind and o.target == target and i < counts.size() and counts[i] < int(o.count):
				counts[i] = mini(int(o.count), counts[i] + amount)
				changed = true
		if changed:
			quest_progressed.emit(id)


func progress(quest_id: StringName) -> Array:
	return _progress.get(quest_id, [])


func is_ready(quest_id: StringName) -> bool:
	if state(quest_id) != State.ACTIVE:
		return false
	var objectives: Array = definition(quest_id).get("objectives", [])
	var counts := progress(quest_id)
	for i in objectives.size():
		if i >= counts.size() or counts[i] < int(objectives[i].count):
			return false
	return true


## Completes a finished quest and grants its rewards. Returns the rewards
## actually given (EXP and gold after trait bonuses), or {} if not ready.
func turn_in(quest_id: StringName) -> Dictionary:
	if not is_ready(quest_id):
		return {}
	var def := definition(quest_id)
	if def.get("consume", false):
		for o in def.objectives:
			if o.type == "gather":
				InventoryManager.remove_item(StringName(o.target), mini(int(o.count), InventoryManager.count(StringName(o.target))))
	complete(quest_id)
	var r: Dictionary = def.get("rewards", {})
	var exp := int(round(int(r.get("exp", 0)) * (1.0 + Progression.modifier("quest_exp"))))
	var gold := Progression.gold_with_bonus(int(r.get("gold", 0)))
	InventoryManager.add_gold(gold)
	for item_id in r.get("items", {}):
		InventoryManager.add_item(StringName(item_id), int(r.items[item_id]))
	var attrs: Dictionary = GameManager.character.get("attributes", {})
	for key in r.get("attributes", {}):
		attrs[key] = attrs.get(key, 0) + r.attributes[key]
	Progression.grant_exp(exp)
	return {"exp": exp, "gold": gold, "items": r.get("items", {})}


func set_tracked(quest_id: StringName, tracked: bool) -> void:
	if tracked and state(quest_id) == State.ACTIVE and not _tracked.has(quest_id):
		_tracked.append(quest_id)
	elif not tracked:
		_tracked.erase(quest_id)


func tracked() -> Array[StringName]:
	return _tracked.duplicate()


func ids_in_state(s: State) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _states:
		if _states[id] == s:
			out.append(id)
	return out


func to_dict() -> Dictionary:
	var states := {}
	for id in _states:
		states[String(id)] = _states[id]
	var tracked_ids: Array = []
	for id in _tracked:
		tracked_ids.append(String(id))
	var prog := {}
	for id in _progress:
		prog[String(id)] = _progress[id].duplicate()
	return {"states": states, "tracked": tracked_ids, "progress": prog}


func from_dict(data: Dictionary) -> void:
	reset()
	for id in data.get("states", {}):
		var s := int(data.states[id])
		if s >= State.INACTIVE and s <= State.FAILED:
			_states[StringName(id)] = s
	for id in data.get("progress", {}):
		var counts: Array = []
		for c in data.progress[id]:
			counts.append(int(c))
		_progress[StringName(id)] = counts
	for id in data.get("tracked", []):
		set_tracked(StringName(id), true)


func reset() -> void:
	_states.clear()
	_tracked.clear()
	_progress.clear()
