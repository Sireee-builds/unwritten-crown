class_name OwnHouse
extends RefCounted
## The hero's own house in Valedorn: for sale, then bought and improved twice. What it
## is like and what lies in its trunk is part of the hero (character.house).
## Its rooms: own_1 to own_3 in CityRooms.

const PRICES := [4000, 8000, 15000]  # to buy it, to repair it, to make it a fine house
const PICTURE := "own_house_1"  # its name on the map; scripts/world/kingdom_things.gd shows what it is like now
const RESTED := 600.0  # seconds
## Who was beaten -> what stands on the shelf.
const TROPHIES := {"goblin_lord": "goblin_lord", "ancient_beast": "forest_beast", "bandit_captain": "bandit_captain", "troll_chief": "troll_chief",
	"swamp_wraith": "swamp_wraith", "flame_tyrant": "flame_tyrant", "forgotten_king": "forgotten_king"}


static func _book() -> Dictionary:
	return GameManager.character.get_or_add("house", {"stage": 0, "trunk": {}})


## 0 while it is for sale, then 1 to 3.
static func stage() -> int:
	return int(GameManager.character.get("house", {}).get("stage", 0))


static func room() -> String:
	return "own_%d" % maxi(stage(), 1)


## What the next step costs, 0 when there is none.
static func price() -> int:
	return PRICES[stage()] if stage() < PRICES.size() else 0


static func build() -> bool:
	if price() == 0 or not InventoryManager.spend_gold(price()):
		return false
	_book().stage = stage() + 1
	return true


static func trunk() -> Dictionary:
	return GameManager.character.get("house", {}).get("trunk", {})


static func stored(id: String) -> int:
	return int(trunk().get(id, 0))


## Keepsakes, and what somebody waits for, stay in the bag.
static func may_store(id: String) -> bool:
	if GameData.item(id).get("type", "") == "key":
		return false
	for quest in QuestManager.ids_in_state(QuestManager.State.ACTIVE):
		var def := QuestManager.definition(quest)
		if def.get("consume", false) and def.objectives.any(func(o: Dictionary) -> bool: return o.type == "gather" and str(o.target) == id):
			return false
	return true


static func put(id: String, n: int) -> bool:
	if n <= 0 or not may_store(id) or not InventoryManager.remove_item(StringName(id), n):
		return false
	_book().trunk[id] = stored(id) + n
	return true


static func take(id: String, n: int) -> bool:
	if n <= 0 or stored(id) < n:
		return false
	trunk()[id] = stored(id) - n
	if stored(id) == 0:
		trunk().erase(id)
	InventoryManager.add_item(StringName(id), n)
	return true


## A good bed: one learns more for a while.
static func slept() -> void:
	if stage() >= 2:
		GameManager.character.get_or_add("brews", {}).scholar = {"id": "scholars_elixir", "left": RESTED, "name": "Your good night's sleep"}


static func trophies() -> Array:
	return TROPHIES.keys().filter(func(who: String) -> bool: return AchievementManager.counted("kill:" + who) > 0)
