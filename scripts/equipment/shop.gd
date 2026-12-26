class_name Shop
extends RefCounted
## Prices, buying and selling; and the blacksmith's work: his own plain pieces
## for gold, better ones from materials, improvements, and taking things apart.
## Pieces above level 30 are sold and made in Valedorn ("where": "valedorn"),
## not by Brannoc; tools/make_items.py puts the kingdom's prices on them.

const STOCK := ["bread", "apple", "meat_pie", "hunters_stew", "honey_cake", "minor_health_potion", "health_potion", "greater_health_potion",
	"supreme_health_potion", "mana_potion", "greater_mana_potion", "supreme_mana_potion", "elixir_of_power", "stoneskin_elixir",
	"swift_elixir", "scholars_elixir", "lucky_coin", "scroll_of_return", "phoenix_feather"]
## Materials the trader may have with him, for whoever does not find enough of them.
const RARE := ["silver_ore", "moonstone", "guardian_fragment", "arcane_dust", "soul_ember", "mythril_ore", "ember_core", "flame_crystal", "dark_crystal", "star_shard", "mountain_herb", "ash_root"]
const TIERS := ["common", "uncommon", "rare", "epic", "legendary"]
const DUST := {"common": 1, "uncommon": 3, "rare": 6, "epic": 14, "legendary": 30}
## The shops of Valedorn: whose they are, and what they have. "slots": pieces of gear,
## plain ones to buy and better ones made to order.
const CITY := {
	"forge": {"title": "The Great Forge", "keeper": "master_smith", "slots": ["book", "hood", "robe", "gloves", "boots", "ring", "necklace", "bracelet"], "improves": true},
	"robes": {"title": "Duvall's Robes", "keeper": "robe_maker", "slots": ["robe", "hood", "gloves", "boots"]},
	"jewels": {"title": "Bellandi's Jewels", "keeper": "jeweller", "slots": ["ring", "necklace", "bracelet"]},
	"books": {"title": "Quill's Spellbooks", "keeper": "spellbook_keeper", "slots": ["book"]},
	"potions": {"title": "Fenwick's Potions", "keeper": "potion_seller", "types": ["potion", "elixir"], "also": ["greater_health_potion", "supreme_health_potion", "greater_mana_potion", "supreme_mana_potion", "scroll_of_return"]},
	"wagon": {"title": "The Travelling Wagon", "keeper": "trader"},
	"feast": {"title": "The Festival Table", "keeper": ""},
	"tavern": {"title": "The Gilded Goose", "keeper": "tavern_keeper", "types": ["food"], "also": ["bread", "meat_pie", "hunters_stew", "honey_cake"]},
}
const DEARER := 1.5  # what Ashbrook sells too costs half as much again in the city
const BED := 40
const FOR_DROPS := 1.4  # the trader sells them farther away, so he pays more for them
## What the three improvements ask for, by the level of the piece.
const UPGRADE_COSTS := [
	[0, [["copper_ore", 3], ["iron_ore", 3], ["iron_scrap", 4]]],
	[10, [["iron_ore", 3], ["iron_scrap", 4], ["silver_ore", 3]]],
	[20, [["silver_ore", 3], ["silver_ore", 5], ["moonstone", 2]]],
	[30, [["silver_ore", 5], ["moonstone", 3], ["moonstone", 5]]],
]


static func _level() -> int:
	return int(GameManager.character.get("level", 1))


## What can be bought here. The smith shows his last pieces of each kind and the
## next, kind by kind, so that his wares stand in rows of eight.
static func stock(kind: String) -> Array:
	if kind == "wagon":
		return _on_the_wagon()
	if kind == "feast":  # what belongs to the festival of today
		return GameData.item_ids().filter(func(id: String) -> bool: return GameData.item(id).get("feast", []).has(Festival.here()))
	if CITY.has(kind):
		return _city_stock(CITY[kind])
	if kind != "smith":
		return STOCK.filter(func(id: String) -> bool: return int(GameData.item(id).get("level", 1)) <= _level())
	return _around(_steps())


## The last pieces the hero could wear and the next, of all these rows.
static func _around(steps: Array) -> Array:
	var now := 0
	for i in steps.size():
		if int(GameData.item(steps[i][0]).level) <= _level():
			now = i
	var out: Array = []
	for i in range(clampi(now - 1, 0, steps.size() - 3), mini(steps.size(), maxi(3, now + 2))):
		out.append_array(steps[i])
	return out


## What the trader has with him: other things on every journey. Potions and dishes from the
## city, ore and dust, and three pieces of gear for heroes of this level.
static func _on_the_wagon() -> Array:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("wagon %d" % ((TimeManager.day + 1) / TradeWagon.EVERY))
	var out: Array = []
	var pick := func(from: Array, many: int) -> void:
		for i in mini(many, from.size()):
			out.append(from.pop_at(dice.randi() % from.size()))
	var wares := func(fits: Callable) -> Array:
		var found: Array = GameData.item_ids().filter(func(id: String) -> bool: return fits.call(GameData.item(id)))
		found.sort()
		return found
	pick.call(wares.call(func(item: Dictionary) -> bool: return item.has("where") and item.get("type", "") in ["potion", "elixir", "food"] and int(item.get("level", 1)) <= maxi(50, _level() + 10)), 5)
	pick.call(RARE.filter(func(id: String) -> bool: return int(GameData.item(id).price) <= 60 + _level() * 6), 4)
	pick.call(wares.call(func(item: Dictionary) -> bool: return item.get("source", "") == "smith" and absi(int(item.get("level", 1)) - _level()) <= 6), 3)
	return out


static func _city_stock(shop: Dictionary) -> Array:
	if shop.has("slots"):
		return _around(_steps(shop.slots, true))
	var out: Array = shop.also.duplicate()
	for id: String in GameData.item_ids():
		var item := GameData.item(id)
		if item.has("where") and item.get("type", "") in shop.types:
			out.append(id)
	out = out.filter(func(id: String) -> bool: return int(GameData.item(id).get("level", 1)) <= maxi(_level(), 40))
	out.sort_custom(func(a: String, b: String) -> bool:
		var one := [GameData.item(a).type != "potion", int(GameData.item(a).get("level", 1)), a]
		return one < [GameData.item(b).type != "potion", int(GameData.item(b).get("level", 1)), b])
	return out


## The smith's own pieces: rows of one of each kind, from weak to strong.
static func _steps(slots: Array = Equipment.SLOTS, city := false) -> Array:
	var rows: Array = []
	for slot: String in slots:
		var his: Array = GameData.item_ids().filter(func(id: String) -> bool:
			var item := GameData.item(id)
			return item.get("source", "") == "smith" and item.slot == slot and item.has("where") == city)
		his.sort_custom(func(a: String, b: String) -> bool: return int(GameData.item(a).level) < int(GameData.item(b).level))
		for i in his.size():
			if rows.size() <= i:
				rows.append([])
			rows[i].append(his[i])
	return rows


## What the smith can make from materials, in rows of eight by tier. Before a
## path is chosen the Archmage's pieces stand for both.
static func craftable(kind := "smith") -> Array:
	var city := CITY.has(kind)
	var slots: Array = CITY[kind].slots if city else Equipment.SLOTS
	var path := Equipment.path() if Equipment.PATH_NAMES.has(Equipment.path()) else "archmage"
	var out: Array = []
	for tier in TIERS:
		for slot in slots:
			for id in GameData.item_ids():
				var item := GameData.item(id)
				if item.has("recipe") and item.has("where") == city and item.rarity == tier and item.slot == slot and item.get("path", path) == path:
					out.append(id)
	return out


## Why it cannot be bought or made now, or "".
static func locked(id: String) -> String:
	return Equipment.refusal(id) if str(GameData.item(id).get("type", "")) == "gear" else ""


static func can_craft(id: String) -> bool:
	var recipe: Dictionary = GameData.item(id).get("recipe", {})
	return not recipe.is_empty() and locked(id) == "" and InventoryManager.gold >= int(recipe.gold) \
		and recipe["items"].keys().all(func(m: String) -> bool: return InventoryManager.count(StringName(m)) >= int(recipe["items"][m]))


static func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var recipe: Dictionary = GameData.item(id).recipe
	InventoryManager.spend_gold(int(recipe.gold))
	for m in recipe["items"]:
		InventoryManager.remove_item(StringName(m), int(recipe["items"][m]))
	InventoryManager.add_item(StringName(id))
	AchievementManager.note("craft")
	return true


## Takes a carried piece apart. Returns how much Arcane Dust it left.
static func take_apart(id: String) -> int:
	var item := GameData.item(id)
	if item.get("type", "") != "gear" or not InventoryManager.remove_item(StringName(id)):
		return 0
	var dust := int(DUST[item.rarity])
	InventoryManager.add_item(&"arcane_dust", dust)
	return dust


static func buy_price(id: String, kind := "shop") -> int:
	var price := float(GameData.item(id).get("price", 0))
	if CITY.has(kind) and kind != "feast" and not GameData.item(id).has("where"):
		price *= DEARER if GameData.item(id).get("type", "") != "material" else 2.0
	return maxi(1, int(round(price * (1.0 - Progression.modifier("shop_discount") - (Renown.discount() if CITY.has(kind) else 0.0)))))


## Half what it cost; materials fetch their full worth. 0: not for sale.
static func sell_price(id: String, kind := "shop") -> int:
	var item := GameData.item(id)
	var price := int(item.get("price", 0))
	if price <= 0:
		return 0
	if item.get("type", "") == "material":
		return int(ceil(price * FOR_DROPS)) if kind == "wagon" else price
	return maxi(1, price / 2)


static func buy(id: String, kind := "shop") -> bool:
	if locked(id) != "" or not InventoryManager.spend_gold(buy_price(id, kind)):
		return false
	InventoryManager.add_item(StringName(id))
	return true


static func sell(id: String, kind := "shop") -> bool:
	var price := sell_price(id, kind)
	if price <= 0 or not InventoryManager.remove_item(StringName(id)):
		return false
	InventoryManager.add_gold(price)
	return true


## The cost of the next improvement of a worn item, or {} if it takes none.
static func upgrade_cost(id: String) -> Dictionary:
	var plus := Equipment.upgrade_level(id)
	var item := GameData.item(id)
	if item.get("type", "") != "gear" or plus >= Equipment.MAX_UPGRADE:
		return {}
	var level := int(item.level)
	var asks: Array = []
	for row in UPGRADE_COSTS:
		if level >= int(row[0]):
			asks = row[1]
	return {"gold": int(round([25, 55, 110][plus] * (1.0 + level / 8.0) / 5.0)) * 5, "item": asks[plus][0], "count": asks[plus][1]}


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
