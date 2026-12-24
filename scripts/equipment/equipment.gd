class_name Equipment
extends RefCounted
## What the character wears (GameManager.character.equipment: slot -> item id),
## the numbers and traits it adds, and the blacksmith's improvements
## (GameManager.character.upgrades: item id -> level). The pieces themselves are
## made by tools/make_items.py.

const SLOTS := ["book", "hood", "robe", "gloves", "boots", "ring", "necklace", "bracelet"]
const SLOT_NAMES := {"book": "Spellbook", "hood": "Hood", "robe": "Robe", "gloves": "Gloves", "boots": "Boots", "ring": "Ring", "necklace": "Necklace", "bracelet": "Bracelet"}
const PATH_NAMES := {"archmage": "Archmage", "necromancer": "Necromancer"}
const MAX_UPGRADE := 3
const HP_OF_VITALITY := 4
const START := {"book": "worn_primer"}
## What an improvement adds, at least; better pieces gain 8% of each number.
const UPGRADE_STEP := {"magic_attack": 2, "defense": 1, "magic_defense": 1, "hp": 6, "mp": 5}

## Gear from before the five tiers, and the slot that took its place.
const OLD_SLOTS := {"weapon": "book", "helmet": "hood", "armor": "robe", "boots": "boots", "accessory": "necklace"}
const OLD_ITEMS := {
	"iron_sword": "book", "steel_sword": "book", "knight_blade": "book", "ash_bow": "book", "hunter_bow": "book", "warden_bow": "book",
	"oak_staff": "book", "rune_staff": "book", "star_staff": "book", "iron_daggers": "book", "shadow_daggers": "book", "night_fangs": "book",
	"iron_mace": "book", "temple_hammer": "book", "dawn_hammer": "book", "iron_helm": "hood", "guardian_helm": "hood",
	"padded_vest": "robe", "iron_mail": "robe", "guardian_armor": "robe", "iron_greaves": "boots",
}


static func worn() -> Dictionary:
	var ch := GameManager.character
	if not ch.has("equipment"):
		ch.equipment = START.duplicate()
	return ch.equipment


static func item_in(slot: String) -> String:
	return str(worn().get(slot, ""))


static func upgrade_level(id: String) -> int:
	return int(GameManager.character.get("upgrades", {}).get(id, 0))


static func item_name(id: String) -> String:
	var plus := upgrade_level(id)
	return GameData.item_name(id) + (" +%d" % plus if plus > 0 else "")


## The numbers one piece gives, with its improvements (or `level` of them).
static func stats_of(id: String, level := -1) -> Dictionary:
	var out: Dictionary = GameData.item(id).get("stats", {}).duplicate()
	var plus := upgrade_level(id) if level < 0 else level
	for key in out:
		var step := int(UPGRADE_STEP.get(key, 0))
		out[key] = int(out[key]) + (maxi(step, int(round(int(out[key]) * 0.08))) * plus if step > 0 else 0)
	return out


## Total a stat gains from everything worn.
static func bonus(stat: String) -> int:
	var total := 0
	for slot in worn():
		total += int(stats_of(str(worn()[slot])).get(stat, 0))
	return total


## What the traits of everything worn add to a modifier, and what was drunk.
static func modifier(key: String) -> float:
	var total := 0.0
	var ch := GameManager.character
	for slot in ch.get("equipment", {}):
		total += float(GameData.item(str(ch.equipment[slot])).get("modifiers", {}).get(key, 0.0))
	for kind in ch.get("brews", {}):
		total += float(GameData.item(str(ch.brews[kind].id)).get("buff", {}).get("modifiers", {}).get(key, 0.0))
	return total


static func stat(name: String) -> float:
	var total := float(GameManager.character.get("attributes", {}).get(name, 0)) + bonus(name) + Progression.tree_bonus("stat", name)
	if name == "attack" and str(GameManager.character.get("class", "")) != "mage":
		total += bonus("magic_attack")  # the older classes strike with what a mage would cast
	if name == "hp":
		total += bonus("vitality") * HP_OF_VITALITY
	return total


static func path() -> String:
	return str(GameManager.character.get("specialization", ""))


## Why the item cannot be worn, or "" if it can.
static func refusal(id: String) -> String:
	var item := GameData.item(id)
	if str(item.get("type", "")) != "gear":
		return "Not something you can wear."
	if int(item.get("level", 1)) > int(GameManager.character.get("level", 1)):
		return "Needs level %d." % int(item.level)
	if item.has("path") and item.path != path():
		return "Only for the %s." % PATH_NAMES[item.path]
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


## Back into the bag.
static func unequip(slot: String) -> bool:
	var id := item_in(slot)
	if id == "":
		return false
	worn().erase(slot)
	InventoryManager.add_item(StringName(id))
	clamp_vitals()
	return true


## What no longer fits (the path was given back) goes into the bag.
static func shed() -> void:
	for slot in worn().keys():
		if refusal(item_in(slot)) != "":
			unequip(slot)


static func clamp_vitals() -> void:
	var ch := GameManager.character
	ch.hp = mini(int(ch.get("hp", 1)), int(stat("hp")))
	ch.mp = mini(int(ch.get("mp", 0)), int(stat("mp")))


## The strongest piece of a kind that this character could wear now.
static func best(slot: String, sources: Array) -> String:
	var found := ""
	for id in GameData.item_ids():
		var item := GameData.item(id)
		if item.get("slot", "") == slot and item.source in sources and refusal(id) == "" \
				and (found == "" or int(item.level) > int(GameData.item(found).level)):
			found = id
	return found


## Trades gear saved before the five tiers for the pieces that took its place.
static func migrate(ch: Dictionary) -> void:
	var had: Dictionary = ch.get("equipment", {})
	if had.keys().any(func(s: String) -> bool: return not s in SLOTS) or had.values().any(func(id) -> bool: return OLD_ITEMS.has(str(id))):
		var now := {}
		ch.equipment = now
		for slot in had:
			var id := str(had[slot])
			if GameData.item(id).get("type", "") == "gear":
				now[GameData.item(id).slot] = id
				continue
			var to: String = OLD_ITEMS.get(id, OLD_SLOTS.get(slot, ""))
			var new := best(to, ["craft"] if id.begins_with("guardian") else ["smith"])
			if new == "":
				new = best(to, ["smith"])
			if new != "":
				now[to] = new
		ch.erase("upgrades")
	for id in OLD_ITEMS:
		var n := InventoryManager.count(StringName(id))
		if n > 0:
			InventoryManager.remove_item(StringName(id), n)
			var new := best(OLD_ITEMS[id], ["smith"])
			if new != "":
				InventoryManager.add_item(StringName(new), n)
