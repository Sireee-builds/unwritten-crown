class_name HomeDoor
extends Node2D
## The family cottage's door: rest until morning, fully healed.

func _ready() -> void:
	add_to_group("interactable")


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return "Rest at home"


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	w.hud.open_rest()
