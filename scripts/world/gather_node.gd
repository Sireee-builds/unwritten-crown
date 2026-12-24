class_name GatherNode
extends Node2D
## A spot to gather from: fallen wood, medicinal herbs or ore. Taking from it
## spends ten minutes of game time; it grows back after a while.

const RESPAWN := 75.0
const KINDS := {
	"wood": {"item": "wood", "sprite": "log_pile", "verb": "Gather wood", "sound": &"gather"},
	"herb": {"item": "medicinal_herb", "sprite": "herb", "verb": "Pick herbs", "sound": &"gather"},
	"copper": {"item": "copper_ore", "sprite": "ore_copper", "verb": "Mine copper", "sound": &"mine"},
	"iron": {"item": "iron_ore", "sprite": "ore_iron", "verb": "Mine iron", "sound": &"mine"},
}

var kind := "wood"
var available := true
var _sprite: Sprite2D
var _full: Texture2D
var _empty: Texture2D
var _regrow := 0.0
var _rng := RandomNumberGenerator.new()


static func create(node_kind: String, at: Vector2, sprites: Dictionary) -> GatherNode:
	var g := GatherNode.new()
	g.kind = node_kind
	g.position = at
	var name: String = KINDS[node_kind].sprite
	g._full = load("res://assets/environments/greenfield/props/%s.png" % name)
	g._empty = load("res://assets/environments/greenfield/props/%s_empty.png" % name)
	g._sprite = Sprite2D.new()
	g._sprite.texture = g._full
	g._sprite.centered = false
	var spec: Dictionary = sprites[name]
	g._sprite.offset = Vector2(-spec.ox, -spec.oy) * Hd.PX
	Hd.fit(g._sprite)
	g.add_child(g._sprite)
	return g


func _ready() -> void:
	_rng.randomize()
	add_to_group("interactable")
	add_to_group("gather")


func item_id() -> String:
	return KINDS[kind].item


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return KINDS[kind].verb


func can_interact() -> bool:
	return available


## Takes from the spot. Returns how many items were gathered (0 if spent).
func interact(w: Node) -> int:
	if not available:
		return 0
	var amount := 1
	if _rng.randf() < Progression.modifier("gather_bonus_chance"):
		amount += 1
	InventoryManager.add_item(StringName(item_id()), amount)
	QuestManager.record("gather", item_id(), amount)
	var lucky := ""  # richer hills for those who have seen some of the world
	if kind == "iron" and int(GameManager.character.get("level", 1)) >= 10:
		var r := _rng.randf()
		lucky = "moonstone" if r < 0.05 and int(GameManager.character.level) >= 18 else "silver_ore" if r < 0.3 else ""
	if lucky != "":
		InventoryManager.add_item(StringName(lucky))
		if w != null and w.hud != null:
			w.hud.toast("+1 %s" % GameData.item_name(lucky), Palette.GOLD)
	TimeManager.advance_activity(&"gather")
	AudioManager.play_sfx(KINDS[kind].sound, 0.1)
	available = false
	_sprite.texture = _empty
	_regrow = RESPAWN
	if w != null and w.hud != null:
		w.hud.toast("+%d %s" % [amount, GameData.item_name(item_id())] + ("  (Resourceful)" if amount > 1 else ""))
	if w != null:
		Fx.anim(w.fx_layer, "puff", global_position + Vector2(0, -6), 0, 1.2)
	return amount


func _process(delta: float) -> void:
	if available:
		_sprite.modulate = Color(1.0, 1.0, 1.0) * (1.0 + 0.12 * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 300.0)))
		return
	_regrow -= delta
	if _regrow <= 0.0:
		available = true
		_sprite.texture = _full
