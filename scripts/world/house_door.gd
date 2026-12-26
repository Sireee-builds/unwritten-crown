class_name HouseDoor
extends Node2D
## A front door on the map: E takes the player inside. A mark over it shows that
## someone with a quest is in.

var room := ""
var label := ""
var _mark: Label


static func create(key: String, name_shown: String, at: Vector2) -> HouseDoor:
	var d := HouseDoor.new()
	d.room = key
	d.label = name_shown
	d.position = at
	return d


func _ready() -> void:
	add_to_group("interactable")
	add_to_group("doors")
	_mark = Label.new()
	_mark.add_theme_font_size_override("font_size", 24)
	_mark.add_theme_color_override("font_color", Palette.GOLD)
	_mark.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.04))
	_mark.add_theme_constant_override("outline_size", 6)
	_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mark.size = Vector2(40, 32)
	_mark.scale = Vector2(0.5, 0.5)
	_mark.z_index = 30
	add_child(_mark)
	var timer := Timer.new()
	timer.wait_time = 0.4
	timer.autostart = true
	timer.timeout.connect(_look)
	add_child(timer)


func _look() -> void:
	_mark.text = ""
	_mark.position = Vector2(-10, -62)
	for n in get_tree().get_nodes_in_group("npcs"):
		if n.room != "" and n.inside.distance_to(position) < 2.0 and n.marker() in ["!", "?"]:
			_mark.text = n.marker()


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return "For sale" if room == "own" and OwnHouse.stage() == 0 else "Enter"


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	if room == "own" and OwnHouse.stage() == 0:
		w.hud.open_sale()
		return
	w.enter(OwnHouse.room() if room == "own" else room, global_position)
