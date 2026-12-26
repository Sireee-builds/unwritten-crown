class_name BagWindow
extends ItemWindow
## The bag (I): the character as they look now, what they wear, and
## everything they carry.

const FILTERS := ["All", "Gear", "Potions", "Materials"]
const TYPES := [[], ["gear"], ["potion", "food", "elixir", "special"], ["material", "key"]]

const LOCK := "*lock"  # selected instead of a thing: a slot that is still locked

var selected_slot := ""  # set when a worn item is selected

# Where each worn slot sits around the hero.
const SLOT_AT := {"hood": Vector2(0, 0), "robe": Vector2(0, 66), "gloves": Vector2(0, 132), "boots": Vector2(0, 198),
	"book": Vector2(200, 0), "necklace": Vector2(200, 66), "bracelet": Vector2(200, 132), "ring": Vector2(200, 198)}


func _ready() -> void:
	super._ready()
	_panel.custom_minimum_size = Vector2.ZERO  # no taller than what it holds
	_info_width = 370.0
	_title_width = 110.0
	_tab_width = 108.0
	_show_count = true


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
	for id: String in InventoryManager.in_order():
		var type := str(GameData.item(String(id)).get("type", "material"))
		if TYPES[tab].is_empty() or type in TYPES[tab]:
			out.append(id)
	return out


func _rebuild() -> void:
	_clear()
	_title("Bag", FILTERS)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 22)
	_box.add_child(columns)
	columns.add_child(_worn_column())
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	var grid := _grid(8)
	(grid.get_parent() as ScrollContainer).custom_minimum_size.y = 270  # four rows, no scroll bar
	var list := entries()
	var locked := InventoryManager.locked_away()
	var open := InventoryManager.open_slots()
	for i in maxi(InventoryManager.SLOTS, list.size()):
		if i >= open and i >= list.size():
			grid.add_child(_locked_slot(i, i == maxi(open, list.size())))
			continue
		var id: String = list[i] if i < list.size() else ""
		var n := InventoryManager.count(StringName(id)) if id != "" else 0
		grid.add_child(_slot(id, "bag%d" % i, str(n) if n > 1 else "", _pick.bind(id, ""),
			id != "" and (id in locked or (GameData.item(id).get("type", "") == "gear" and Equipment.refusal(id) != ""))))
		if id in locked:
			(grid.get_child(-1) as Control).add_child(_lock(26.0))
	right.add_child(grid.get_parent())
	columns.add_child(right)
	_detail_host = right
	if selected == LOCK or selected in locked:
		var price := InventoryManager.slot_price()
		var after := " The one after it costs %s." % BookPage._number(InventoryManager.slot_price(1)) if open + 1 < InventoryManager.SLOTS else " It is the last one."
		var what := "Opens the next slot of your bag for %s gold.%s" % [BookPage._number(price), after]
		if selected != LOCK:
			what = "It is safe here, but it lies behind a lock: open another slot to use it, or sell something. " + what
		if InventoryManager.gold < price:
			_warning = "You need %s more gold." % BookPage._number(price - InventoryManager.gold)
		_details("Locked slot" if selected == LOCK else Equipment.item_name(selected), what, Palette.GOLD if selected == LOCK else color_of(selected), "Unlock  %s" % BookPage._number(price), _unlock, InventoryManager.gold >= price)
	elif selected == "":
		_details("Pick something", "Gear makes you stronger. Better pieces need a higher level." + ("" if InputManager.touch else " I or Esc to close."), Palette.MUTED_TEXT)
	elif selected_slot != "":
		_details(Equipment.item_name(selected), describe(selected), color_of(selected), "Take off", _unequip)
	else:
		var type := str(GameData.item(selected).get("type", ""))
		var action := "Wear" if type == "gear" else "Use" if type in ["potion", "food", "elixir"] or GameData.item(selected).get("use", "") == "return" else ""
		_warning = Equipment.refusal(selected) if type == "gear" else ""
		var call := _wear if type == "gear" else _use
		_details(Equipment.item_name(selected), describe(selected), color_of(selected), action, call,
			type != "gear" or Equipment.refusal(selected) == "")
	_focus_saved()


## A slot that is not open yet. The next one to be bought shows its price.
func _locked_slot(i: int, next: bool) -> Button:
	var b := _slot("", "bag%d" % i, "", _pick.bind(LOCK, ""), false, BookPage._number(InventoryManager.slot_price()) if next else "")
	b.self_modulate = Color(1, 1, 1, 0.75) if next else Color(0.6, 0.6, 0.65, 0.6)
	var lock := _lock(26.0 if next else 22.0)
	lock.modulate = Color.WHITE if next else Color(0.6, 0.6, 0.65, 0.55)
	b.add_child(lock)
	b.tooltip_text = "Locked"
	for c in b.get_children():
		if c is Label:
			c.add_theme_color_override("font_color", Palette.GOLD)
	return b


func _lock(side: float) -> TextureRect:
	var lock := UIBuild.icon("icons/lock", side)
	lock.position = Vector2(31.0 - side / 2.0, 25.0 - side / 2.0)
	lock.size = Vector2(side, side)
	return lock


func _unlock() -> void:
	if InventoryManager.buy_slot():
		AudioManager.play_sfx(&"coin")
		if selected == LOCK and InventoryManager.slot_price() == 0:
			selected = ""
		changed.emit()
	_rebuild()


func _worn_column() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	var doll := Control.new()
	doll.custom_minimum_size = Vector2(262, 260)
	column.add_child(doll)
	var view := Control.new()
	view.position = Vector2(68, 0)
	view.size = Vector2(126, 260)
	view.clip_contents = true
	var floor_rect := ColorRect.new()
	floor_rect.color = Color(Palette.OBSIDIAN_DEEP, 0.7)
	floor_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.add_child(floor_rect)
	var rig := CharacterRig.new()
	var c := GameManager.character
	Looks.dress(rig, {}, true)
	rig.position = Vector2(63, 205)
	rig.scale = Vector2(3, 3)
	rig.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.add_child(rig)
	doll.add_child(view)
	for slot in Equipment.SLOTS:
		var id := Equipment.item_in(slot)
		var plus := Equipment.upgrade_level(id)
		var b := _slot(id, "worn_" + slot, "+%d" % plus if plus > 0 else "", _pick.bind(id, slot), false, Equipment.SLOT_NAMES[slot])
		b.position = SLOT_AT[slot]
		b.size = Vector2(62, 62)
		doll.add_child(b)
	column.add_child(_stats_card())
	return column


## The numbers, in two neat columns.
func _stats_card() -> Control:
	var card := PanelContainer.new()
	var frame := Art.frame("tooltip", 10.0, 14.0, 9.0)
	if frame != null:
		card.add_theme_stylebox_override("panel", frame)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 2)
	card.add_child(grid)
	var power := ["Magic", "magic_attack", "magic"]
	var stats := [["HP", "hp", "hp"], ["Defence", "defense", "defence"], ["MP", "mp", "mp"], ["Ward", "magic_defense", "ward"], power]
	for i in stats.size():
		grid.add_child(UIBuild.icon("icons/" + stats[i][2], 19))
		var name := UIBuild.label(stats[i][0], &"MutedLabel")
		name.add_theme_font_size_override("font_size", 14)
		grid.add_child(name)
		var value := UIBuild.label(str(int(Equipment.stat(stats[i][1]))), &"GoldLabel")
		value.add_theme_font_size_override("font_size", 15)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.custom_minimum_size.x = 30
		grid.add_child(value)
		if i % 2 == 0:  # the gap between the two columns
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(gap)
	return card


func _worn_selected() -> bool:
	return selected_slot != ""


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
		if not visible:  # it took the hero elsewhere
			return
		if InventoryManager.count(StringName(selected)) == 0:
			selected = ""
		changed.emit()
	_rebuild()
