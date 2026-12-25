class_name GateChest
extends Node2D
## The thanks of a gate's guards, set down beside them after an attack (gate_attack.gd).

const ART := "res://assets/environments/kingdom/props/chest_%s%s.png"
const WIDE := 30.0

var kind := "fields"
var content := {}  # item -> how many
var _open := false
var _sprite: Sprite2D


static func create(look: String, at: Vector2, what: Dictionary) -> GateChest:
	var c := GateChest.new()
	c.kind = look
	c.position = at
	c.content = what
	return c


func _ready() -> void:
	add_to_group("interactable")
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_sprite)
	_look()


func _look() -> void:
	_sprite.texture = load(ART % [kind, "_open" if _open else ""])
	var shut: Texture2D = load(ART % [kind, ""])
	_sprite.scale = Vector2.ONE * WIDE / shut.get_width()
	_sprite.offset = Vector2(-_sprite.texture.get_width() / 2.0, -_sprite.texture.get_height())


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return "Open"


func can_interact() -> bool:
	return not _open


func interact(w: Node) -> void:
	if _open:
		return
	_open = true
	var found := []
	for id: String in content:
		InventoryManager.add_item(StringName(id), content[id])
		QuestManager.record("gather", id, content[id])
		found.append(GameData.item_name(id) + (" x%d" % content[id] if content[id] > 1 else ""))
	AudioManager.play_sfx(&"chest")
	_look()
	Fx.anim(w.fx_layer, "spark", global_position + Vector2(0, -14), 0, 2.0)
	w.hud.show_area("The guards' thanks", ",  ".join(found), "valedorn", "markers/chest")
	var tw := create_tween()
	tw.tween_interval(14.0)
	tw.tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)
