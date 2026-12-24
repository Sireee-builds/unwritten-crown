class_name QuestCard
extends RefCounted
## A quest's goals and rewards, drawn the same way in the quest window and in
## conversations.

const GAINS := {"hp": "HP", "mp": "MP"}


## One line for each goal, with how far along it is once the quest has begun.
static func goals(id: StringName) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var counts := QuestManager.progress(id)
	var objectives: Array = QuestManager.definition(id).get("objectives", [])
	for i in objectives.size():
		var need := int(objectives[i].count)
		var met := QuestManager.is_met(id, i)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.add_child(_small("◆", Palette.GOLD if not met else Palette.ASHEN))
		var text := _small(str(objectives[i].label), Palette.MUTED_TEXT if met else Palette.BONE)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(text)
		var count := "Done" if met else "%d / %d" % [counts[i] if i < counts.size() else 0, need]
		line.add_child(_small(count, Palette.SILVER if met else Palette.GOLD))
		box.add_child(line)
	return box


## EXP, gold and things, as pictures with their number. `pay` replaces what the
## quest promises by what was really given.
static func rewards(id: StringName, pay := {}) -> HFlowContainer:
	var r: Dictionary = QuestManager.definition(id).get("rewards", {})
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 4)
	for kind in [["exp", "%d EXP"], ["gold", "%d gold"]]:
		row.add_child(_with_icon(Art.codex("kit/icons/%s.png" % kind[0]), 20, kind[1] % int(pay.get(kind[0], r.get(kind[0], 0)))))
	for item_id: String in r.get("items", {}):
		var n := int(r.items[item_id])
		row.add_child(_with_icon(Art.item_icon(item_id), 28, GameData.item_name(item_id) + (" x%d" % n if n > 1 else "")))
	return row


## What the reward adds to the hero for good, or "".
static func gains(id: StringName) -> String:
	var out: Array[String] = []
	var add: Dictionary = QuestManager.definition(id).get("rewards", {}).get("attributes", {})
	for key: String in add:
		out.append("+%d %s" % [int(add[key]), GAINS.get(key, key.capitalize())])
	return ", ".join(out)


## Goals on the left, rewards on the right: the last page of an offer.
static func card(id: StringName, pay := {}) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	if pay.is_empty():
		row.add_child(_column("What to do", goals(id)))
	var gift := _column("You receive" if not pay.is_empty() else "Your reward", rewards(id, pay))
	var more := gains(id)
	if more != "":
		gift.add_child(_small("For good: " + more, Palette.SILVER))
	row.add_child(gift)
	return row


static func _column(head: String, body: Control) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	var title := UIBuild.label(head, &"GoldLabel")
	title.add_theme_font_size_override("font_size", 15)
	box.add_child(title)
	box.add_child(body)
	return box


static func _with_icon(picture: Texture2D, side: float, text: String) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	var icon := TextureRect.new()
	icon.texture = picture
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.custom_minimum_size = Vector2(side, side)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	box.add_child(_small(text, Palette.BONE))
	return box


static func _small(text: String, color: Color) -> Label:
	var l := UIBuild.label(text)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", color)
	return l
