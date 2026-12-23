class_name Equipment
extends RefCounted
## What the character wears (GameManager.character.equipment: slot -> item id),
## the stats it adds and the blacksmith's improvements
## (GameManager.character.upgrades: item id -> level).

const SLOTS := ["weapon", "helmet", "armor", "boots", "accessory"]
const SLOT_NAMES := {"weapon": "Weapon", "helmet": "Helmet", "armor": "Armour", "boots": "Boots", "accessory": "Charm"}
const MAX_UPGRADE := 3
const STARTING_WEAPONS := {"warrior": "iron_sword", "archer": "ash_bow", "mage": "oak_staff", "assassin": "iron_daggers", "paladin": "iron_mace"}
## Stats that a smith's upgrade improves, and by how much per level.
const UPGRADE_STEP := {"attack": 2, "magic_attack": 2, "defense": 1}


static func worn() -> Dictionary:
	var ch := GameManager.character
	if not ch.has("equipment"):
		# new characters and saves from before Phase 5
		ch.equipment = {"weapon": STARTING_WEAPONS.get(str(ch.get("class", "")), "iron_sword")}
	return ch.equipment


static func item_in(slot: String) -> String:
	return str(worn().get(slot, ""))


static func upgrade_level(id: String) -> int:
	return int(GameManager.character.get("upgrades", {}).get(id, 0))


static func item_name(id: String) -> String:
	var plus := upgrade_level(id)
	return GameData.item_name(id) + (" +%d" % plus if plus > 0 else "")


## The stats one item gives, with its upgrades.
static func stats_of(id: String) -> Dictionary:
	var out: Dictionary = GameData.item(id).get("stats", {}).duplicate()
	for key in out:
		out[key] = int(out[key]) + int(UPGRADE_STEP.get(key, 0)) * upgrade_level(id)
	return out


## Total a stat gains from everything worn.
static func bonus(stat: String) -> int:
	var total := 0
	for slot in worn():
		total += int(stats_of(str(worn()[slot])).get(stat, 0))
	return total


static func stat(name: String) -> float:
	return float(GameManager.character.get("attributes", {}).get(name, 0)) + bonus(name) + Progression.tree_bonus("stat", name)


## Why the item cannot be worn, or "" if it can.
static func refusal(id: String) -> String:
	var item := GameData.item(id)
	if str(item.get("type", "")) != "gear":
		return "Not something you can wear."
	if item.has("class") and item["class"] != GameManager.character.get("class", ""):
		return "Only a %s can use this." % item["class"]
	if int(item.get("level", 1)) > int(GameManager.character.get("level", 1)):
		return "Needs level %d." % int(item.level)
	return ""


static func equip(id: String) -> bool:
	if refusal(id) != "" or InventoryManager.count(StringName(id)) <= 0:
		return false
	var slot: String = GameData.item(id).slot
	var old := item_in(slot)
	InventoryManager.remove_item(StringName(id))
	worn()[slot] = id
	if old != "":
		InventoryManager.add_item(StringName(old))
	clamp_vitals()
	return true


## Back into the bag. The weapon can only be swapped, never taken off.
static func unequip(slot: String) -> bool:
	var id := item_in(slot)
	if id == "" or slot == "weapon":
		return false
	worn().erase(slot)
	InventoryManager.add_item(StringName(id))
	clamp_vitals()
	return true


static func clamp_vitals() -> void:
	var ch := GameManager.character
	ch.hp = mini(int(ch.get("hp", 1)), int(stat("hp")))
	ch.mp = mini(int(ch.get("mp", 0)), int(stat("mp")))


## slot -> look, for drawing the character.
static func looks() -> Dictionary:
	var out := {}
	for slot in worn():
		out[slot] = str(GameData.item(str(worn()[slot])).get("look", ""))
	return out
