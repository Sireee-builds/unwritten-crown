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
