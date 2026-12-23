class_name HouseDoor
extends Node2D
## A front door on the map: E takes the player inside.

var room := ""
var label := ""


static func create(key: String, name_shown: String, at: Vector2) -> HouseDoor:
	var d := HouseDoor.new()
	d.room = key
	d.label = name_shown
	d.position = at
	return d


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("doors")


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return "Enter %s" % label


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	w.enter(room, global_position)
