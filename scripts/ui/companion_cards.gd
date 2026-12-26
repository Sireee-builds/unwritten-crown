class_name CompanionCards
extends VBoxContainer
## Whom the hero has hired, in the corner of the screen: a face, a name and how they are.
## Whoever has been beaten kneels for a few seconds; the bar then shows how long help can still come.

## The painted frame, in its own pixels: where the face, the health and the name are.
const FRAME := Rect2(0, 0, 480, 144)
const FACE := Rect2(20, 20, 104, 104)
const BAR := Rect2(148, 92, 312, 28)
const NAME := Rect2(148, 24, 312, 60)
const SIZE := 0.42
const RANKS := {"Bronze": Color("c08a5a"), "Silver": Color("bcc6d0"), "Gold": Color("e2b84c")}

var world: Node
var _cards := {}  # who -> {bar, note, face}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)


func any() -> bool:
	return not _cards.is_empty()


func _process(_delta: float) -> void:
	var with := GuildLife.hired()
	if with != _cards.keys() and (with.is_empty() or GuildArt.is_there()):
		_build(with)
	for id: String in _cards:
		var a: Adventurer = world.guild.bodies.get(id)
		var part: float = world.guild.share_of(id)
		var fallen := a != null and not a.is_alive()
		if fallen:
			part = 1.0 - a.down / Adventurer.KNEELS
		var bar: ProgressBar = _cards[id].bar
		bar.value = part * 100.0
		bar.modulate = Color(0.75, 0.75, 0.8) if fallen else Color.WHITE
		_cards[id].face.modulate = Color(0.55, 0.45, 0.45) if fallen else Color.WHITE
		_cards[id].mark.visible = fallen
		_cards[id].note.text = "Beaten!" if fallen else GuildLife.name_of(id)
		_cards[id].note.add_theme_color_override("font_color", Color("e0806a") if fallen else Palette.BONE)


func _build(with: Array) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_cards.clear()
	for id: String in with:
		var card := Control.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.custom_minimum_size = FRAME.size * SIZE
		# the picture and the bar lie behind the frame and show through its openings
		var back := ColorRect.new()
		back.color = Palette.OBSIDIAN_DEEP
		_lay(card, back, FACE.merge(BAR))
		var face := GuildBoard._picture(GuildArt.face(id), 0.0)
		_lay(card, face, FACE.grow(3.0))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
		var fill := StyleBoxFlat.new()
		fill.bg_color = GameHud.HP_COLOR
		fill.border_color = GameHud.HP_COLOR.lightened(0.3)
		fill.border_width_top = 2
		bar.add_theme_stylebox_override("fill", fill)
		_lay(card, bar, BAR.grow(2.0))
		var frame := GuildBoard._picture(load("res://assets/guild/ui/companion_frame.png"), 0.0)
		_lay(card, frame, FRAME)
		var note := GuildBoard._small(GuildLife.name_of(id), Palette.BONE)
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.add_theme_constant_override("outline_size", 4)
		note.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
		_lay(card, note, NAME)
		var mark := GuildBoard._picture(load("res://assets/guild/ui/mark_fallen.png"), 0.0)
		mark.visible = false
		_lay(card, mark, FACE.grow(-8.0))
		add_child(card)
		_cards[id] = {"bar": bar, "note": note, "face": face, "mark": mark}
	reset_size()
	world.hud.place_companions()


func _lay(card: Control, piece: Control, at: Rect2) -> void:
	piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(piece)
	piece.position = at.position * SIZE
	piece.size = at.size * SIZE
