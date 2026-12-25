class_name RoomSpot
extends Node2D
## Something to use indoors: the bed, the shop counter, the smith's bench.

var kind := ""  # "rest", "inn", or the shop (Shop)
var keeper := ""


static func create(what: String, at: Vector2, whose := "") -> RoomSpot:
	var s := RoomSpot.new()
	s.kind = what
	s.keeper = whose
	s.position = at
	return s


func _ready() -> void:
	add_to_group("interactable")


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return {"rest": "Sleep", "inn": "A bed", "smith": "Forge", "forge": "Forge"}.get(kind, "Trade")


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	if kind == "rest":
		w.hud.open_rest()
	elif kind == "inn":
		w.hud.open_inn()
	else:
		w.hud.open_shop(kind, keeper)
