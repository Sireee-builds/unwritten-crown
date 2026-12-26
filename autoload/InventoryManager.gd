extends Node
## Gold and item stacks. Phase 6 adds the item database, categories,
## equipment slots, rarity, sorting and search on top of this core.

signal gold_changed(amount: int)
signal item_changed(item_id: StringName, count: int)

var gold := 0
var _items: Dictionary = {}  # item_id -> count


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)
	gold_changed.emit(gold)


func spend_gold(amount: int) -> bool:
	if amount < 0 or amount > gold:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true


func add_item(item_id: StringName, amount := 1) -> void:
	if amount <= 0:
		return
	_items[item_id] = count(item_id) + amount
	item_changed.emit(item_id, _items[item_id])


## Removes `amount` of an item. Returns false and changes nothing if the
## player does not have enough.
func remove_item(item_id: StringName, amount := 1) -> bool:
	if amount <= 0 or count(item_id) < amount:
		return false
	_items[item_id] -= amount
	if _items[item_id] == 0:
		_items.erase(item_id)
	item_changed.emit(item_id, count(item_id))
	return true


func count(item_id: StringName) -> int:
	return _items.get(item_id, 0)


func items() -> Dictionary:
	return _items.duplicate()


# --- the slots of the bag -----------------------------------------------------------
const SLOTS := 32
const FREE_SLOTS := 16  # open from the start; the others are bought one after the other
const FIRST_PRICE := 10  # and each costs twice as much as the one before
const TOP_PRICE := 5000  # but never more than this


## How many slots are open. Whoever carried more before there were locks keeps that many.
func open_slots() -> int:
	var ch := GameManager.character
	if not ch.has("bag_slots"):
		if ch.is_empty():
			return FREE_SLOTS
		ch.bag_slots = clampi(_items.size(), FREE_SLOTS, SLOTS)
	return int(ch.bag_slots)


## What the next slot costs (or the one `ahead` of it), or 0 when all are open.
func slot_price(ahead := 0) -> int:
	var open := open_slots() + ahead
	return 0 if open >= SLOTS else mini(TOP_PRICE, FIRST_PRICE << (open - FREE_SLOTS))


func buy_slot() -> bool:
	var price := slot_price()
	if price == 0 or not spend_gold(price):
		return false
	GameManager.character.bag_slots = open_slots() + 1
	return true


## Everything carried in the order of the bag: what is used or worn first, then materials
## and keepsakes. So these are the ones that wait behind the locks when the bag is full.
func in_order() -> Array:
	var place := GameData.item_ids()
	var out: Array = _items.keys().map(func(id: StringName) -> String: return String(id))
	var later := func(id: String) -> int: return int(str(GameData.item(id).get("type", "material")) in ["material", "key"])
	out.sort_custom(func(a: String, b: String) -> bool: return [later.call(a), place.find(a)] < [later.call(b), place.find(b)])
	return out


## What is carried but lies behind a lock: it counts and can be sold, but not used or worn.
func locked_away() -> Array:
	var open := open_slots()
	return [] if open >= SLOTS else in_order().slice(open)


func to_dict() -> Dictionary:
	var stacks := {}
	for id in _items:
		stacks[String(id)] = _items[id]
	return {"gold": gold, "items": stacks}


func from_dict(data: Dictionary) -> void:
	reset()
	gold = maxi(0, int(data.get("gold", 0)))
	for id in data.get("items", {}):
		var n := int(data.items[id])
		if n > 0:
			_items[StringName(id)] = n
	gold_changed.emit(gold)


func reset() -> void:
	gold = 0
	_items.clear()
