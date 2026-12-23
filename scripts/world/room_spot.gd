class_name RoomSpot
extends Node2D
## Something to use indoors: the bed, the shop counter, the smith's bench.

var kind := ""  # "rest", "shop" or "smith"


static func create(what: String, at: Vector2) -> RoomSpot:
	var s := RoomSpot.new()
	s.kind = what
	s.position = at
	return s


func _ready() -> void:
	add_to_group("interactable")


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return {"rest": "Rest at home", "shop": "Trade", "smith": "Use the forge"}[kind]


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	if kind == "rest":
		w.hud.open_rest()
	else:
		w.hud.open_shop(kind, "Tansy" if kind == "shop" else "Brannoc")
