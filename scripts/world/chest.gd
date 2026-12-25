class_name Chest
extends Node2D
## A treasure chest. Each opens once per save.

const ROOT := "res://assets/environments/greenfield/props/"
const PATH := "res://data/items/chests.json"

var chest_id := ""
var _sprite: Sprite2D


static func create(id: String, at: Vector2, sprites: Dictionary) -> Chest:
	var c := Chest.new()
	c.chest_id = id
	c.position = at
	c._sprite = Sprite2D.new()
	c._sprite.centered = false
	c._sprite.offset = Vector2(-sprites.chest.ox, -sprites.chest.oy) * Hd.PX
	Hd.fit(c._sprite)
	c.add_child(c._sprite)
	return c


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("chests")
	_refresh()


func is_opened() -> bool:
	return bool(EventManager.get_flag(StringName("chest_" + chest_id)))


func _refresh() -> void:
	_sprite.texture = load(ROOT + ("chest_open.png" if is_opened() else "chest.png"))


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return "Open"


func can_interact() -> bool:
	return not is_opened()


func interact(w: Node) -> Array:
	if is_opened():
		return []
	EventManager.set_flag(StringName("chest_" + chest_id))
	AchievementManager.note("chest:" + chest_id)
	var content: Dictionary = GameData.load_json(PATH).get("chests", {}).get(chest_id, {})
	var found: Array = []
	var gold := Progression.gold_with_bonus(int(content.get("gold", 0)))
	if gold > 0:
		InventoryManager.add_gold(gold)
		found.append("%d gold" % gold)
	for id in content.get("items", {}):
		var n := int(content.items[id])
		InventoryManager.add_item(StringName(id), n)
		QuestManager.record("gather", id, n)
		found.append(GameData.item_name(id) + (" x%d" % n if n > 1 else ""))
	AudioManager.play_sfx(&"chest")
	_refresh()
	if w != null:
		Fx.anim(w.fx_layer, "spark", global_position + Vector2(0, -16), 0, 2.0)
		if w.hud != null:
			w.hud.show_area("Treasure", ",  ".join(found), "", "markers/chest")
	return found
