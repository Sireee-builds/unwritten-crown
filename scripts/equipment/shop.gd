class_name Shop
extends RefCounted
## Prices, buying, selling and the blacksmith's improvements.

const STOCK := {
	"shop": ["bread", "minor_health_potion", "health_potion", "mana_potion", "leather_cap", "padded_vest", "worn_boots", "tusk_charm"],
	"smith": ["iron_sword", "steel_sword", "knight_blade", "ash_bow", "hunter_bow", "warden_bow", "oak_staff", "rune_staff", "star_staff",
		"iron_daggers", "shadow_daggers", "night_fangs", "iron_mace", "temple_hammer", "dawn_hammer", "iron_helm", "iron_mail", "hide_boots", "iron_greaves"],
}
const UPGRADE_COSTS := [
	{"gold": 40, "item": "copper_ore", "count": 3},
	{"gold": 90, "item": "iron_ore", "count": 3},
	{"gold": 180, "item": "iron_scrap", "count": 4},
]


## What this character can buy here (other classes' weapons are not offered).
static func stock(kind: String) -> Array:
	var cls := str(GameManager.character.get("class", ""))
	return STOCK.get(kind, []).filter(func(id: String) -> bool:
		return str(GameData.item(id).get("class", cls)) == cls)


static func buy_price(id: String) -> int:
	var price := int(GameData.item(id).get("price", 0))
	return maxi(1, int(round(price * (1.0 - Progression.modifier("shop_discount")))))


## Half what it cost; materials fetch their full worth. 0: not for sale.
static func sell_price(id: String) -> int:
	var item := GameData.item(id)
	var price := int(item.get("price", 0))
	if price <= 0:
		return 0
	return price if item.get("type", "") == "material" else maxi(1, price / 2)


static func buy(id: String) -> bool:
	if not InventoryManager.spend_gold(buy_price(id)):
		return false
	InventoryManager.add_item(StringName(id))
	return true


static func sell(id: String) -> bool:
	var price := sell_price(id)
	if price <= 0 or not InventoryManager.remove_item(StringName(id)):
		return false
	InventoryManager.add_gold(price)
	return true


## The cost of the next improvement of a worn item, or {} if it takes none.
static func upgrade_cost(id: String) -> Dictionary:
	var level := Equipment.upgrade_level(id)
	var improvable: bool = GameData.item(id).get("stats", {}).keys().any(func(k): return Equipment.UPGRADE_STEP.has(k))
	return UPGRADE_COSTS[level] if improvable and level < Equipment.MAX_UPGRADE else {}


static func can_upgrade(id: String) -> bool:
	var cost := upgrade_cost(id)
	return not cost.is_empty() and InventoryManager.gold >= int(cost.gold) \
		and InventoryManager.count(StringName(cost.item)) >= int(cost.count)


static func upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	var cost := upgrade_cost(id)
	InventoryManager.spend_gold(int(cost.gold))
	InventoryManager.remove_item(StringName(cost.item), int(cost.count))
	var upgrades: Dictionary = GameManager.character.get("upgrades", {})
	upgrades[id] = Equipment.upgrade_level(id) + 1
	GameManager.character.upgrades = upgrades
	return true
