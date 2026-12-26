extends Node
## Counts what the hero does and hands out the achievements. The list is
## data/progression/achievements.json (written by tools/make_achievements.py). What was
## counted and earned is part of the character, so it is saved with them.

signal earned(ids: Array, gold: int)

const PATH := "res://data/progression/achievements.json"
const EVERY := 1.0  # seconds between two looks
const ABOVE := 4  # levels

var enabled := true  # tests that count gold turn it off
var _wait := 0.0


func _ready() -> void:
	QuestManager.recorded.connect(_on_recorded)
	InventoryManager.item_changed.connect(_on_item_changed)


func groups() -> Array:
	return GameData.load_json(PATH).get("groups", [])


func all() -> Array:
	return GameData.load_json(PATH).get("achievements", []).filter(func(a: Dictionary) -> bool: return Festival.OPEN or not str(a.id).begins_with("fest_"))


func in_group(group: String) -> Array:
	return all().filter(func(a: Dictionary) -> bool: return a.group == group)


func _book() -> Dictionary:
	var ch := GameManager.character
	if not ch.has("deeds"):
		ch.deeds = {"counts": {}, "done": {}}
		_remember()
	return ch.deeds


## Somebody who has played before this was counted: what can still be told.
func _remember() -> void:
	for id in QuestManager.ids_in_state(QuestManager.State.COMPLETED):
		var def := QuestManager.definition(id)
		if def.has("contract"):
			note("contract")
		for o: Dictionary in def.get("objectives", []):
			match str(o.type):
				"kill":
					note("kill:" + str(o.target), int(o.count))
					if o.target != "tax_collectors":
						note("kill", int(o.count))
				"visit":
					note("visit:" + str(o.target))
		for item: String in def.get("rewards", {}).get("items", {}):
			_have(StringName(item))
	for foe: String in ["ancient_beast", "goblin_lord"]:
		var flag: String = GameData.enemy(foe).get("flag", "")
		if flag != "" and EventManager.get_flag(StringName(flag)) and counted("kill:" + foe) == 0:
			note("kill:" + foe)
			note("kill")
	for e: Dictionary in CollectionBook.entries():
		if e.has("from") and counted("kill:" + str(e.from)) > 0:  # bosses always leave it
			_have(StringName(e.id))
	for a: Dictionary in all():
		for key: String in a.get("of", []):
			if key.begins_with("chest:") and EventManager.get_flag(StringName("chest_" + key.trim_prefix("chest:"))):
				_book().counts[key] = 1
	var held: Dictionary = GameManager.character.get("gates", {}).get("held", {})
	for side: String in held:
		note("gate", int(held[side]))
	# contracts are forgotten the day after, but the city's thanks for them are not: about
	# 12 for a gate, 5 for a contract
	var thanks := int(GameManager.character.get("renown", {}).get("more", 0)) - 12 * counted("gate")
	note("contract", thanks / Renown.CONTRACT - counted("contract"))
	if EventManager.get_flag(&"seen_valedorn"):
		note("visit:Valedorn")
	for id in InventoryManager.items():
		_have(id)
	for slot: String in Equipment.worn():
		_have(StringName(Equipment.item_in(slot)))


## Something happened, `more` times.
func note(what: String, more := 1) -> void:
	if GameManager.character.is_empty() or more <= 0:
		return
	var counts: Dictionary = _book().counts
	counts[what] = int(counts.get(what, 0)) + more


func counted(what: String) -> int:
	return int(_book().counts.get(what, 0))


func is_earned(id: String) -> bool:
	return _book().done.has(id)


## The day it was earned.
func day_of(id: String) -> int:
	return int(_book().done.get(id, 0))


func how_many(group := "") -> int:
	return all().filter(func(a: Dictionary) -> bool: return (group == "" or a.group == group) and is_earned(a.id)).size()


## How far it has come, up to what it needs.
func progress(a: Dictionary) -> int:
	return int(a.need) if is_earned(a.id) else mini(int(a.need), _reach(a))


func _reach(a: Dictionary) -> int:
	if a.has("count"):
		return counted(a.count)
	if a.has("of"):
		var counts: Dictionary = _book().counts
		return a.of.filter(func(key: String) -> bool: return counts.has(key)).size()
	if a.has("quests"):
		return a.quests.filter(func(id: String) -> bool: return QuestManager.state(StringName(id)) == QuestManager.State.COMPLETED).size()
	return _fact(a.fact)


func _fact(what: String) -> int:
	match what:
		"level":
			return Progression.level()
		"path":
			return int(not Progression.specialization().is_empty())
		"ultimate":
			return int(Progression.knows(str(Progression.ultimate().get("id", ""))))
		"gold":
			return InventoryManager.gold
		"worn":
			return Equipment.worn().size()
		"worn_legendary":
			return Equipment.worn().values().filter(func(id: String) -> bool: return GameData.item(id).get("rarity", "") == "legendary").size()
		"finished":
			return Equipment.worn().values().filter(func(id: String) -> bool: return Equipment.upgrade_level(id) >= Equipment.MAX_UPGRADE).size()
		"renown":
			return Renown.rank()
	push_error("No such fact: " + what)
	return 0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or not enabled or GameManager.character.is_empty():
		return
	_wait = EVERY
	var world := get_tree().current_scene
	if world == null or not world.has_method("map_id") or world.get("hud") == null or world.hud.is_modal() or SceneManager.is_dark():
		return
	if world.indoors != "":
		var room := "room:%s@%s" % [world.indoors, world.map_id()]
		if counted(room) == 0:
			note(room)
	look()


## Gives what has been earned since the last look. Returns the ids.
func look() -> Array:
	var new: Array = []
	var gold := 0
	for a: Dictionary in all():
		if not is_earned(a.id) and _reach(a) >= int(a.need):
			_book().done[a.id] = TimeManager.day
			gold += int(a.gold)
			new.append(a.id)
	if not new.is_empty():
		InventoryManager.add_gold(gold)
		earned.emit(new, gold)
	return new


## A creature the hero has defeated.
func slain(e: Enemy) -> void:
	note("kill")
	note("kill:" + e.id)
	if e.tag != "" and e.tag != e.id:
		note("kill:" + e.tag)
	if e.level >= Progression.level() + ABOVE:
		note("kill_above")


## Kills come from slain(), but the tax collectors are beaten all together.
func _on_recorded(kind: String, target: String, amount: int) -> void:
	if kind == "visit" or (kind == "kill" and target == "tax_collectors"):
		note("%s:%s" % [kind, target], amount)


func _on_item_changed(id: StringName, left: int) -> void:
	if left > 0 and not GameManager.character.is_empty():
		_have(id)


## What has been in the bag once: gear, materials and rare things, for the collection too.
func _have(id: StringName) -> void:
	if GameData.item(String(id)).get("type", "") in ["gear", "material", "key", "special"]:
		_book().counts["own:" + String(id)] = 1
