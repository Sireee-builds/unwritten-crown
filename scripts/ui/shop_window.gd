class_name ShopWindow
extends ItemWindow
## Buying and selling at the village shop. The blacksmith sells his own plain
## gear, makes better pieces from materials, improves what you wear and takes
## apart what you no longer need.

const MOST := 20  # at once

var amount := 1
var kind := "shop"
var keeper := ""


func _ready() -> void:
	super._ready()
	_panel.custom_minimum_size = Vector2.ZERO  # no larger than what it holds
	_title_width = 170.0
	_tab_width = 92.0
	_info_width = 330.0


func open(which: String, keeper_name: String) -> void:
	kind = which
	keeper = keeper_name
	tab = 0
	selected = ""
	_focus_key = ""
	visible = true
	_rebuild()


## A forge, or a shop that also makes things.
func _makes() -> bool:
	return kind == "smith" or Shop.CITY.get(kind, {}).has("slots")


## Wares stand in rows of one set.
func _columns() -> int:
	if kind in ["smith", "forge"]:
		return 8
	return Shop.CITY[kind].slots.size() if _makes() and mode() == "Buy" and Shop.CITY[kind].slots.size() > 1 else 6


func _tabs() -> Array:
	if kind == "trunk":  # the hero's own (OwnHouse)
		return ["Put in", "Take out"]
	if Shop.CITY.has(kind) and not Shop.CITY[kind].has("improves"):
		return ["Buy", "Make", "Sell"] if _makes() else ["Buy", "Sell"]
	return ["Buy", "Make", "Improve", "Sell"] if _makes() else ["Buy", "Sell"]


func mode() -> String:
	return _tabs()[tab]


func _rebuild() -> void:
	_clear()
	_title("Your Trunk" if kind == "trunk" else Shop.CITY[kind].title if Shop.CITY.has(kind) else "The Forge" if kind == "smith" else "Village Shop", _tabs())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_box.add_child(row)
	row.add_child(_keeper())
	var grid := _grid(_columns())  # his wares stand in rows of one set
	(grid.get_parent() as ScrollContainer).custom_minimum_size.y = 198  # three rows
	var list: Array = []
	match mode():
		"Buy":
			list = Shop.stock(kind)
		"Make":
			list = Shop.craftable(kind)
		"Sell":
			list = InventoryManager.items().keys().map(func(k): return String(k)).filter(func(id): return Shop.sell_price(id, kind) > 0)
		"Put in":
			list = InventoryManager.items().keys().map(func(k): return String(k))
		"Take out":
			list = OwnHouse.trunk().keys()
		"Improve":
			for slot in Equipment.SLOTS:
				if not Shop.upgrade_cost(Equipment.item_in(slot)).is_empty():
					list.append(Equipment.item_in(slot))
	if not list.has(selected):  # something is always picked, so nothing sits empty
		selected = list[0] if not list.is_empty() else ""
		amount = 1 << 20 if kind == "trunk" else 1  # all there are
		_focus_key = "item0" if _focus_key == "" else _focus_key
	for i in list.size():
		var id: String = list[i]
		var corner := ""
		var dim := false
		match mode():
			"Buy":
				corner = "%dg" % Shop.buy_price(id, kind)
				dim = Shop.buy_price(id, kind) > InventoryManager.gold
				if Shop.locked(id) != "":
					corner = "Lv %d" % int(GameData.item(id).level)
					dim = true
			"Make":
				corner = "Lv %d" % int(GameData.item(id).level)
				dim = not Shop.can_craft(id)
			"Sell":
				corner = "x%d" % InventoryManager.count(StringName(id))
			"Put in":
				corner = "x%d" % InventoryManager.count(StringName(id))
				dim = not OwnHouse.may_store(id)
			"Take out":
				corner = "x%d" % OwnHouse.stored(id)
			"Improve":
				corner = "+%d" % Equipment.upgrade_level(id)
				dim = not Shop.can_upgrade(id)
		grid.add_child(_slot(id, "item%d" % i, corner, _pick.bind(id), dim))
	row.add_child(grid.get_parent())
	_build_details(list)
	_focus_saved()


func _keeper() -> Control:
	var box := VBoxContainer.new()
	var portrait: Texture2D = Art.codex("furniture/storage_trunk_open.png") if kind == "trunk" else Art.codex("festivals/%s.png" % Festival.here()) if kind == "feast" else load(Citizen.FACES % Shop.CITY[kind].keeper) if Shop.CITY.has(kind) else Art.codex("portraits/%s.png" % ("blacksmith" if kind == "smith" else "shopkeeper"))
	if portrait != null:
		var pic := TextureRect.new()
		pic.texture = portrait
		pic.texture_filter = Art.filter_for(portrait)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if kind == "trunk" else TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.custom_minimum_size = Vector2(150, 150)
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
		if kind == "trunk":
			hint = "The trunk is empty." if mode() == "Take out" else "Your bag is empty."
		_details("Nothing here", hint, Palette.MUTED_TEXT)
		return
	match mode():
		"Buy":
			var price := Shop.buy_price(selected, kind)
			var gear := str(GameData.item(selected).get("type", "")) == "gear"
			amount = clampi(amount, 1, 1 if gear else maxi(1, mini(MOST, InventoryManager.gold / price)))
			_warning = Shop.locked(selected)
			_details("%s  ·  %d gold" % [GameData.item_name(selected), price * amount],
				describe(selected) + "\nYou have %d." % InventoryManager.count(StringName(selected)),
				color_of(selected), "Buy", _buy, price <= InventoryManager.gold and Shop.locked(selected) == "", null if gear else _amount_row(mini(MOST, InventoryManager.gold / price)))
		"Make":
			var recipe: Dictionary = GameData.item(selected).recipe
			_warning = Shop.locked(selected)
			_details("%s  ·  %d gold" % [GameData.item_name(selected), int(recipe.gold)], describe(selected),
				color_of(selected), "Make", _make, Shop.can_craft(selected), _needs(recipe["items"]))
		"Sell":
			var have := InventoryManager.count(StringName(selected))
			amount = clampi(amount, 1, mini(MOST, have))
			_details("%s  ·  sells for %d" % [GameData.item_name(selected), Shop.sell_price(selected, kind) * amount],
				describe(selected), color_of(selected), "Sell", _sell, true,
				_apart_button() if kind in ["smith", "forge"] and GameData.item(selected).type == "gear" else _amount_row(mini(MOST, have)) if have > 1 else null)
		"Put in", "Take out":
			var here := mode() == "Put in"
			var all := InventoryManager.count(StringName(selected)) if here else OwnHouse.stored(selected)
			amount = clampi(amount, 1, all)
			var may := not here or OwnHouse.may_store(selected)
			_warning = "" if may else "You still need this: it stays in the bag."
			_details(GameData.item_name(selected) + ("  ·  %d of %d" % [amount, all] if all > 1 else ""), describe(selected), color_of(selected), mode(), _move, may, _amount_row(all) if all > 1 else null)
		"Improve":
			var cost := Shop.upgrade_cost(selected)
			var next := Equipment.stats_of(selected, Equipment.upgrade_level(selected) + 1)
			_details(Equipment.item_name(selected),
				"Now: %s\nImproved: %s\nCost: %d gold and %d %s (you have %d)." % [stat_text(Equipment.stats_of(selected)), stat_text(next),
					int(cost.gold), int(cost.count), GameData.item_name(cost.item), InventoryManager.count(StringName(cost.item))],
				color_of(selected), "Improve", _improve, Shop.can_upgrade(selected))


## What a piece is made of: each material with how many you have.
func _needs(what: Dictionary) -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for id in what:
		var row := HBoxContainer.new()
		row.tooltip_text = GameData.item_name(id)
		var pic := TextureRect.new()
		pic.texture = Art.item_icon(id)
		pic.texture_filter = Art.filter_for(pic.texture)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(30, 30)
		row.add_child(pic)
		var have := InventoryManager.count(StringName(id))
		var text := UIBuild.label("%s  %d/%d" % [GameData.item_name(id), have, int(what[id])], &"MutedLabel")
		text.add_theme_font_size_override("font_size", 13)
		text.add_theme_color_override("font_color", Color("8fd07a") if have >= int(what[id]) else WARNING)
		row.add_child(text)
		grid.add_child(row)
	return grid


func _apart_button() -> Control:
	var b := _button("Take apart (%d dust)" % Shop.DUST[GameData.item(selected).rarity], "apart", _take_apart, 170)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _take_apart() -> void:
	if Shop.take_apart(selected) > 0:
		AudioManager.play_sfx(&"anvil")
		changed.emit()
	_rebuild()


func _make() -> void:
	if Shop.craft(selected):
		AudioManager.play_sfx(&"anvil")
		world.hud.toast("Made: %s" % GameData.item_name(selected), color_of(selected))
		changed.emit()
	_rebuild()


## Minus, the number, plus: how many to buy or sell at once.
func _amount_row(most: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for step in [-1, 1]:
		var b := UIBuild.icon_button("plus" if step > 0 else "minus", 30, "More" if step > 0 else "Fewer")
		_keyed(b, "plus" if step > 0 else "minus", func() -> void:
			amount += step
			_rebuild())
		b.disabled = amount <= 1 if step < 0 else amount >= most
		row.add_child(b)
		if step < 0:
			var n := UIBuild.label(str(amount), &"GoldLabel")
			n.custom_minimum_size.x = 26
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(n)
	return row


func _move() -> void:
	if (OwnHouse.put if mode() == "Put in" else OwnHouse.take).call(selected, amount):
		AudioManager.play_sfx(&"bag")
		changed.emit()
	amount = 1 << 20  # of the next one all, too
	_rebuild()


func _pick(id: String) -> void:
	amount = 1 << 20 if kind == "trunk" else 1
	selected = id
	_rebuild()


func _buy() -> void:
	var done := 0
	while done < amount and Shop.buy(selected, kind):
		done += 1
	if done > 0:
		AudioManager.play_sfx(&"coin")
		changed.emit()
	_rebuild()


func _sell() -> void:
	var done := 0
	while done < amount and Shop.sell(selected, kind):
		done += 1
	if done > 0:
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
