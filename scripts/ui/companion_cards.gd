class_name CompanionCards
extends HBoxContainer
## Whom the hero has hired, in the corner of the screen: a face, a name and how they are.
## Whoever has been beaten kneels for a few seconds; the bar then shows how long help can still come.

const FACE := 46.0
const RANKS := {"Bronze": Color("c08a5a"), "Silver": Color("bcc6d0"), "Gold": Color("e2b84c")}

var world: Node
var _cards := {}  # who -> {bar, note, face}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 6)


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
		_cards[id].note.text = "Beaten!" if fallen else GuildLife.name_of(id)
		_cards[id].note.add_theme_color_override("font_color", Color("e0806a") if fallen else Palette.BONE)


func _build(with: Array) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_cards.clear()
	for id: String in with:
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var back := StyleBoxFlat.new()
		back.bg_color = Color(Palette.OBSIDIAN_DEEP, 0.82)
		back.border_color = Color(RANKS[GuildLife.trade(id).rank], 0.85)
		back.set_border_width_all(1)
		back.set_corner_radius_all(4)
		back.set_content_margin_all(5)
		back.content_margin_right = 9
		card.add_theme_stylebox_override("panel", back)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var face := GuildBoard._picture(GuildArt.face(id), FACE)
		row.add_child(face)
		var side := VBoxContainer.new()
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", 3)
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(side)
		var note := GuildBoard._small(GuildLife.name_of(id), Palette.BONE)
		side.add_child(note)
		var bar: ProgressBar = world.hud._bar(GameHud.HP_COLOR, 84.0, 10.0)
		side.add_child(bar)
		add_child(card)
		_cards[id] = {"bar": bar, "note": note, "face": face}
	reset_size()
	world.hud.place_companions()
