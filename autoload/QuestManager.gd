extends Node
## Quest state and progress. Definitions live in data/quests/quests.json;
## this manager tracks which quests are active, counts objective progress
## from game events (record), and hands out rewards on turn-in.

signal quest_started(quest_id: StringName)
signal quest_completed(quest_id: StringName)
signal quest_failed(quest_id: StringName)
signal quest_progressed(quest_id: StringName)
signal recorded(kind: String, target: String, amount: int)  # whether a quest wants it or not

enum State { INACTIVE, ACTIVE, COMPLETED, FAILED }

const TOO_HIGH := 5  # a quest this many levels above the hero is not given to them yet

var _states: Dictionary = {}  # quest_id -> State
var _tracked: Array[StringName] = []
var _of_person := {}
var _chosen: Dictionary = {}  # quest_id -> the answer given at its end
var _progress: Dictionary = {}  # quest_id -> Array[int], one count per objective
var contracts: Dictionary = {}  # the guild's, of today or under way (Contracts)
var contract_day := 0


func _ready() -> void:
	InventoryManager.item_changed.connect(_on_item_changed)


func state(quest_id: StringName) -> State:
	return _states.get(quest_id, State.INACTIVE)


func definition(quest_id: StringName) -> Dictionary:
	var kept: Dictionary = contracts.get(String(quest_id), {})
	if kept.has("objectives"):  # a trial
		return kept
	var def := GameData.quest(String(quest_id))
	return def if not def.is_empty() else Contracts.sheet(String(quest_id))


## Inactive, every prerequisite quest completed and not too far above the hero.
func is_available(quest_id: StringName) -> bool:
	return state(quest_id) == State.INACTIVE and not definition(quest_id).is_empty() and missing(quest_id) == ""


## The level a quest is meant for.
func level_of(quest_id: StringName) -> int:
	return int(definition(quest_id).get("level", 1))


## What still keeps a quest from being offered, or "" when nothing does.
func missing(quest_id: StringName) -> String:
	var def := definition(quest_id)
	for req in def.get("requires", []):
		if state(StringName(req)) != State.COMPLETED:
			return "Finish \"%s\" first." % definition(StringName(req)).get("name", req)
	if Contracts.taken_by(String(quest_id)) != "":
		return "%s has taken this one." % GuildLife.name_of(Contracts.taken_by(String(quest_id)))
	if int(def.get("needs", 0)) > GuildRank.rank():
		return "Only for %s members of the guild and above." % GuildRank.RANKS[int(def.needs)][0]
	if level_of(quest_id) - int(GameManager.character.get("level", 1)) >= TOO_HIGH:
		return "This is far above you. Reach level %d first." % (level_of(quest_id) - TOO_HIGH + 1)
	return ""


## The end of the story is not told before the hero could know it.
func is_secret(quest_id: StringName) -> bool:
	var until: String = definition(quest_id).get("secret_until", "")
	return until != "" and state(StringName(until)) != State.COMPLETED and state(quest_id) == State.INACTIVE


## Whoever takes the finished quest: mostly the one who gave it.
func ender(quest_id: StringName) -> String:
	var def := definition(quest_id)
	return str(def.get("ender", def.get("giver", "")))


## The quests somebody gives or takes back, in the order of the story.
func of_person(npc_id: String) -> Array:
	if _of_person.is_empty():
		for id: String in GameData.quests():
			for who: String in [str(definition(StringName(id)).get("giver", "")), ender(StringName(id))]:
				if who != "" and not id in _of_person.get(who, []):
					_of_person[who] = _of_person.get(who, []) + [id]
	return _of_person.get(npc_id, []) + contracts.keys().filter(func(id: String) -> bool: return definition(StringName(id)).get("giver", "") == npc_id)


## The map a person lives on, and the one a goal is met on.
func map_of_person(npc_id: String) -> String:
	return "kingdom" if GameData.npc(npc_id).get("royal", false) else "greenfield"


func map_of(def: Dictionary, goal := {}) -> String:
	if goal.get("type", "") == "talk":
		return map_of_person(str(goal.target))
	return str(goal.get("map", "kingdom" if def.has("land") else "greenfield"))


## Whether this goal can be met now. In some quests one thing comes after the other.
func is_open(quest_id: StringName, objective: int) -> bool:
	if state(quest_id) != State.ACTIVE or is_met(quest_id, objective):
		return false
	if definition(quest_id).get("ordered", false):
		for i in objective:
			if not is_met(quest_id, i):
				return false
	return true


## What was chosen at the end of a quest, "" before that.
func choice(quest_id: StringName) -> String:
	return str(_chosen.get(quest_id, ""))


## The guild's contracts that nobody has taken yet.
func open_contracts() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: String in contracts:
		if state(StringName(id)) == State.INACTIVE and Contracts.taken_by(id) == "":
			out.append(StringName(id))
	return out


## Away with all of them but those under way.
func drop_contracts() -> void:
	for id: String in contracts.keys():
		if state(StringName(id)) != State.ACTIVE and not (contracts[id].has("trial") and state(StringName(id)) == State.INACTIVE):
			contracts.erase(id)
			_states.erase(StringName(id))
			_progress.erase(StringName(id))


## Every quest not taken up yet, the ones for the lowest level first.
func upcoming() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in GameData.quests():
		if state(StringName(id)) == State.INACTIVE:
			out.append(StringName(id))
	out.sort_custom(func(a: StringName, b: StringName) -> bool:
		var rank := func(id: StringName) -> int: return 0 if is_available(id) else 1
		return [rank.call(a), level_of(a), String(a)] < [rank.call(b), level_of(b), String(b)])
	return out


## An objective of an active quest still open for this target ({} for none):
## the "talk" of someone, the "find" of a place.
func wanted(kind: String, target: String) -> Dictionary:
	for id in ids_in_state(State.ACTIVE):
		var objectives: Array = definition(id).get("objectives", [])
		for i in objectives.size():
			if objectives[i].type == kind and objectives[i].target == target and is_open(id, i):
				return objectives[i]
	return {}


func is_met(quest_id: StringName, objective: int) -> bool:
	if state(quest_id) == State.COMPLETED:
		return true
	var counts := progress(quest_id)
	return objective < counts.size() and counts[objective] >= int(definition(quest_id).objectives[objective].count)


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
		var flag: String = GameData.enemy(objectives[i].target).get("flag", "") if objectives[i].type == "kill" else ""
		if flag != "" and EventManager.get_flag(StringName(flag)):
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


## What a quest will take away has to be in the bag still: selling it, or handing
## it to somebody else, takes it off the count.
func _on_item_changed(item: StringName, left: int) -> void:
	for id in ids_in_state(State.ACTIVE):
		var def := definition(id)
		if not def.get("consume", false):
			continue
		var counts: Array = _progress.get(id, [])
		for i in mini(counts.size(), def.objectives.size()):
			if def.objectives[i].type == "gather" and StringName(def.objectives[i].target) == item and counts[i] > left:
				counts[i] = left
				quest_progressed.emit(id)


## Counts an event toward every active quest that wants it.
## kind is "gather", "kill", "visit", "talk", "find" or "pick"; target an item, enemy,
## area, villager or hidden place.
func record(kind: String, target: String, amount := 1) -> void:
	recorded.emit(kind, target, amount)
	for id in _states:
		if _states[id] != State.ACTIVE:
			continue
		var objectives: Array = definition(id).get("objectives", [])
		var counts: Array = _progress.get(id, [])
		var changed := false
		for i in objectives.size():
			var o: Dictionary = objectives[i]
			if o.type == kind and o.target == target and i < counts.size() and is_open(id, i):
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
func turn_in(quest_id: StringName, answer := "") -> Dictionary:
	if not is_ready(quest_id):
		return {}
	var def := definition(quest_id)
	if answer != "":
		_chosen[quest_id] = answer
	if def.get("consume", false):
		for o in def.objectives:
			if o.type == "gather":
				InventoryManager.remove_item(StringName(o.target), mini(int(o.count), InventoryManager.count(StringName(o.target))))
	complete(quest_id)
	var r: Dictionary = def.get("rewards", {})
	var exp := int(round(int(r.get("exp", 0)) * (1.0 + Progression.modifier("quest_exp") + Progression.modifier("exp_gain"))))
	var gold := Progression.gold_with_bonus(int(r.get("gold", 0)))
	InventoryManager.add_gold(gold)
	for item_id in r.get("items", {}):
		InventoryManager.add_item(StringName(item_id), int(r.items[item_id]))
	var attrs: Dictionary = GameManager.character.get("attributes", {})
	for key in r.get("attributes", {}):
		attrs[key] = attrs.get(key, 0) + r.attributes[key]
	Progression.grant_exp(exp)
	if def.has("contract"):
		Renown.add(Renown.CONTRACT)
		if def.has("trial"):
			GameManager.character.guild_trial = int(def.trial)
		else:
			AchievementManager.note("contract")
			AchievementManager.note("contract_ranked")
			AchievementManager.note("contract_points", int(def.get("points", GuildRank.CONTRACT)))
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
	var chosen := {}
	for id in _chosen:
		chosen[String(id)] = _chosen[id]
	return {"states": states, "tracked": tracked_ids, "progress": prog, "chosen": chosen, "contracts": contracts.duplicate(true), "contract_day": contract_day}


func from_dict(data: Dictionary) -> void:
	reset()
	contracts = data.get("contracts", {}).duplicate(true)
	contract_day = int(data.get("contract_day", 0))
	for id in data.get("states", {}):
		var s := int(data.states[id])
		if s >= State.INACTIVE and s <= State.FAILED:
			_states[StringName(id)] = s
	for id in data.get("progress", {}):
		var counts: Array = []
		for c in data.progress[id]:
			counts.append(int(c))
		_progress[StringName(id)] = counts
	for id in data.get("chosen", {}):
		_chosen[StringName(id)] = str(data.chosen[id])
	for id in data.get("tracked", []):
		set_tracked(StringName(id), true)


func reset() -> void:
	contracts.clear()
	contract_day = 0
	_states.clear()
	_tracked.clear()
	_progress.clear()
	_chosen.clear()
