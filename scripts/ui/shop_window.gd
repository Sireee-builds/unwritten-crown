class_name ShopWindow
extends ItemWindow
## Buying and selling at the village shop, and at the blacksmith also the
## improvement of what you wear.

var kind := "shop"
var keeper := ""


func open(which: String, keeper_name: String) -> void:
	kind = which
	keeper = keeper_name
	tab = 0
	selected = ""
	_focus_key = ""
	visible = true
	_rebuild()


func _tabs() -> Array:
	return ["Buy", "Improve", "Sell"] if kind == "smith" else ["Buy", "Sell"]


func mode() -> String:
	return _tabs()[tab]


func _rebuild() -> void:
	_clear()
	_title("The Forge" if kind == "smith" else "Village Shop", _tabs())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)
	row.add_child(_keeper())
	var grid := _grid(8)
	var list: Array = []
	match mode():
		"Buy":
			list = Shop.stock(kind)
		"Sell":
			list = InventoryManager.items().keys().map(func(k): return String(k)).filter(func(id): return Shop.sell_price(id) > 0)
		"Improve":
			for slot in Equipment.SLOTS:
				if not Shop.upgrade_cost(Equipment.item_in(slot)).is_empty():
					list.append(Equipment.item_in(slot))
	for i in list.size():
		var id: String = list[i]
		var corner := ""
		var dim := false
		match mode():
			"Buy":
				corner = "%dg" % Shop.buy_price(id)
				dim = Shop.buy_price(id) > InventoryManager.gold
			"Sell":
				corner = "x%d" % InventoryManager.count(StringName(id))
			"Improve":
				corner = "+%d" % Equipment.upgrade_level(id)
				dim = not Shop.can_upgrade(id)
		grid.add_child(_slot(id, "item%d" % i, corner, _pick.bind(id), dim))
	row.add_child(grid.get_parent())
	_build_details(list)
	_focus_saved()


func _keeper() -> Control:
	var box := VBoxContainer.new()
	var portrait := Art.codex("portraits/%s.png" % ("blacksmith" if kind == "smith" else "shopkeeper"))
	if portrait != null:
		var pic := TextureRect.new()
		pic.texture = portrait
		pic.texture_filter = Art.filter_for(portrait)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(180, 180)
		box.add_child(pic)
	else:
		var view := CharacterView.new()
		view.pixel_scale = 2
		var def: Dictionary = GameData.npc("blacksmith" if kind == "smith" else "shopkeeper")
		var app: Dictionary = GameData.default_appearance()
		app.merge(def.get("appearance", {}), true)
		view.show_character(app, str(def.get("class", "")))
		view.custom_minimum_size = Vector2(192, 288)
		box.add_child(view)
	var name := UIBuild.label(keeper, &"GoldLabel")
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name)
	return box


func _build_details(list: Array) -> void:
	if selected == "" or not list.has(selected):
		var hint := "Pick something to see it."
		if mode() == "Improve":
			hint = "Pick something you wear. The smith needs gold and ore: mine it in the hills, or take scrap from goblins."
		if mode() == "Sell" and list.is_empty():
			hint = "You have nothing to sell yet."
		_details("Esc to leave", hint, Palette.MUTED_TEXT)
		return
	match mode():
		"Buy":
			_details("%s  ·  %d gold" % [GameData.item_name(selected), Shop.buy_price(selected)],
				describe(selected) + "\nYou have %d." % InventoryManager.count(StringName(selected)),
				color_of(selected), "Buy", _buy, Shop.buy_price(selected) <= InventoryManager.gold)
		"Sell":
			_details("%s  ·  sells for %d" % [GameData.item_name(selected), Shop.sell_price(selected)],
				describe(selected), color_of(selected), "Sell one", _sell)
		"Improve":
			var cost := Shop.upgrade_cost(selected)
			var next := Equipment.stats_of(selected)
			for k in next:
				next[k] += int(Equipment.UPGRADE_STEP.get(k, 0))
			_details(Equipment.item_name(selected),
				"Now: %s\nImproved: %s\nCost: %d gold and %d %s (you have %d)." % [stat_text(Equipment.stats_of(selected)), stat_text(next),
					int(cost.gold), int(cost.count), GameData.item_name(cost.item), InventoryManager.count(StringName(cost.item))],
				color_of(selected), "Improve", _improve, Shop.can_upgrade(selected))


func _pick(id: String) -> void:
	selected = id
	_rebuild()


func _buy() -> void:
	if Shop.buy(selected):
		AudioManager.play_sfx(&"coin")
		changed.emit()
	_rebuild()


func _sell() -> void:
	if Shop.sell(selected):
		AudioManager.play_sfx(&"coin")
		changed.emit()
	_rebuild()


func _improve() -> void:
	if Shop.upgrade(selected):
		AudioManager.play_sfx(&"anvil")
		if Equipment.upgrade_level(selected) >= Equipment.MAX_UPGRADE:
			selected = ""
		Equipment.clamp_vitals()
		changed.emit()
	_rebuild()
