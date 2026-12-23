class_name BagWindow
extends ItemWindow
## The bag (I): the character as they look now, what they wear, and
## everything they carry.

const FILTERS := ["All", "Gear", "Potions", "Materials"]
const TYPES := [[], ["gear"], ["potion", "food"], ["material", "key"]]

var selected_slot := ""  # set when a worn item is selected


func open() -> void:
	tab = 0
	selected = ""
	selected_slot = ""
	_focus_key = ""
	visible = true
	_rebuild()


func _show_tab(i: int) -> void:
	selected_slot = ""
	super._show_tab(i)


func entries() -> Array:
	var out: Array = []
	for id in InventoryManager.items():
		var type := str(GameData.item(String(id)).get("type", "material"))
		if TYPES[tab].is_empty() or type in TYPES[tab]:
			out.append(String(id))
	out.sort_custom(func(a: String, b: String) -> bool:
		return GameData.item_ids().find(a) < GameData.item_ids().find(b))
	return out


func _rebuild() -> void:
	_clear()
	_title("Bag", FILTERS)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	_box.add_child(columns)
	columns.add_child(_worn_column())
	var grid := _grid(7)
	var list := entries()
	for i in maxi(28, list.size()):
		var id: String = list[i] if i < list.size() else ""
		var n := InventoryManager.count(StringName(id)) if id != "" else 0
		grid.add_child(_slot(id, "bag%d" % i, str(n) if n > 1 else "", _pick.bind(id, ""),
			id != "" and GameData.item(id).get("type", "") == "gear" and Equipment.refusal(id) != ""))
	columns.add_child(grid.get_parent())
	if selected == "":
		_details("Pick something", "Gear you wear shows on your character. I or Esc to close.", Palette.MUTED_TEXT)
	elif selected_slot != "":
		var can := selected_slot != "weapon"
		_details(Equipment.item_name(selected), "%s\n%s" % [GameData.item(selected).description, stat_text(Equipment.stats_of(selected))],
			color_of(selected), "Take off" if can else "", _unequip, can)
	else:
		var type := str(GameData.item(selected).get("type", ""))
		var action := "Wear" if type == "gear" else "Use" if type in ["potion", "food"] else ""
		var call := _wear if type == "gear" else _use
		_details(Equipment.item_name(selected), describe(selected), color_of(selected), action, call,
			type != "gear" or Equipment.refusal(selected) == "")
	_focus_saved()


func _worn_column() -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var slots := VBoxContainer.new()
	slots.add_theme_constant_override("separation", 4)
	for slot in Equipment.SLOTS:
		var id := Equipment.item_in(slot)
		var plus := Equipment.upgrade_level(id)
		var b := _slot(id, "worn_" + slot, "+%d" % plus if plus > 0 else "", _pick.bind(id, slot), false, Equipment.SLOT_NAMES[slot])
		b.custom_minimum_size = Vector2(58, 54)
		slots.add_child(b)
	box.add_child(slots)
	var doll := VBoxContainer.new()
	var view := Control.new()
	view.custom_minimum_size = Vector2(160, 230)
	view.clip_contents = true
	var floor_rect := ColorRect.new()
	floor_rect.color = Color(Palette.OBSIDIAN_DEEP, 0.7)
	floor_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(floor_rect)
	var rig := CharacterRig.new()
	var c := GameManager.character
	rig.build(c.get("appearance", GameData.default_appearance()), str(c.get("class", "")), Equipment.looks())
	rig.position = Vector2(80, 205)
	rig.scale = Vector2(4, 4)
	rig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.add_child(rig)
	doll.add_child(view)
	var stats := UIBuild.label("HP %d   MP %d\nAttack %d   Magic %d\nDefence %d" % [int(Equipment.stat("hp")), int(Equipment.stat("mp")),
		int(Equipment.stat("attack")), int(Equipment.stat("magic_attack")), int(Equipment.stat("defense"))])
	stats.add_theme_font_size_override("font_size", 14)
	doll.add_child(stats)
	box.add_child(doll)
	return box


func _pick(id: String, slot: String) -> void:
	selected = id
	selected_slot = slot if id != "" else ""
	_rebuild()


func _wear() -> void:
	if Equipment.equip(selected):
		AudioManager.play_sfx(&"equip")
		selected = ""
		world.player.refresh_gear()
		changed.emit()
	_rebuild()


func _unequip() -> void:
	if Equipment.unequip(selected_slot):
		AudioManager.play_sfx(&"equip")
		selected = ""
		selected_slot = ""
		world.player.refresh_gear()
		changed.emit()
	_rebuild()


func _use() -> void:
	if world.player.use_item(selected):
		if InventoryManager.count(StringName(selected)) == 0:
			selected = ""
		changed.emit()
	_rebuild()
