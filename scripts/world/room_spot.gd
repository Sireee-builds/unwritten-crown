class_name RoomSpot
extends Node2D
## Something to use indoors: the bed, the shop counter, the smith's bench.

var kind := ""  # "rest", "inn", "board", or the shop (Shop)
var keeper := ""


static func create(what: String, at: Vector2, whose := "") -> RoomSpot:
	var s := RoomSpot.new()
	s.kind = what
	s.keeper = whose
	s.position = at
	return s


func _ready() -> void:
	add_to_group("interactable")
	if kind == "board":  # the guild's
		var board := Sprite2D.new()
		board.texture = load("res://assets/environments/greenfield/props/notice_board.png")
		board.offset.y = -board.texture.get_height() / 2.0
		Hd.fit(board)
		add_child(board)
	elif kind == "trophies":
		add_to_group("trophies")
		show_trophies()


## On the two boards of the shelf, in the order of OwnHouse.TROPHIES.
func show_trophies() -> void:
	for c in get_children():
		c.queue_free()
	var beaten := OwnHouse.trophies()
	for i in OwnHouse.TROPHIES.size():
		var who: String = OwnHouse.TROPHIES.keys()[i]
		if who not in beaten:
			continue
		var s := Sprite2D.new()
		s.texture = load("res://assets/codex/furniture/trophy_%s.png" % OwnHouse.TROPHIES[who])
		s.offset.y = -s.texture.get_height() / 2.0
		Hd.fit(s)
		s.scale *= 0.68
		s.position = Vector2(358 - 36 + (i % 4) * 24, 42 if i < 4 else 61) - Vector2(336, 122)
		s.z_index = -9
		add_child(s)


func interact_position() -> Vector2:
	return global_position


func interact_prompt() -> String:
	return {"rest": "Sleep", "inn": "A bed", "board": "Read", "smith": "Forge", "forge": "Forge", "feast": "Taste", "own_bed": "Sleep", "trunk": "Open", "desk": "Sit down", "trophies": "Look"}.get(kind, "Trade")


func can_interact() -> bool:
	return true


func interact(w: Node) -> void:
	if kind == "rest":
		w.hud.open_rest()
	elif kind == "own_bed":
		w.hud.open_own_bed()
	elif kind == "desk":
		w.hud.open_desk()
	elif kind == "trophies":
		w.hud.open_trophies()
	elif kind == "inn":
		w.hud.open_inn()
	elif kind == "board":
		w.hud.open_board()
	else:
		w.hud.open_shop(kind, keeper)
