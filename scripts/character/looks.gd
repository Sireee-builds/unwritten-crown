class_name Looks
extends RefCounted
## The hero's clothes. A new look opens every ten levels and can be changed at
## any time on the Character screen (GameManager.character.look). The first one
## shows whatever armour is worn. Until the final art is drawn, the looks use
## the outfits and armour the game already has.

const ALL := [
	{"id": "gear", "name": "Worn gear", "level": 1},
	{"id": "wayfarer", "name": "Wayfarer", "level": 10, "outfit": "traveler", "gear": {"boots": "leather"}},
	{"id": "leathers", "name": "Hunter", "level": 20, "gear": {"armor": "leather", "boots": "hide"}},
	{"id": "ironbound", "name": "Ironbound", "level": 30, "gear": {"armor": "iron", "boots": "iron"}},
	{"id": "guardian", "name": "Guardian", "level": 40, "gear": {"armor": "guardian", "helmet": "guardian", "boots": "iron"}},
	{"id": "legend", "name": "Legend", "level": 50, "class_costume": true},
]


static func find(id: String) -> Dictionary:
	for l in ALL:
		if l.id == id:
			return l
	return ALL[0]


static func current() -> Dictionary:
	var l := find(str(GameManager.character.get("look", "gear")))
	return l if unlocked(l) else ALL[0]


static func unlocked(look: Dictionary) -> bool:
	return int(GameManager.character.get("level", 1)) >= int(look.level)


static func wear(id: String) -> bool:
	if not unlocked(find(id)):
		return false
	GameManager.character.look = find(id).id
	return true


## The look that opens at exactly this level, or {}.
static func opened_at(level: int) -> Dictionary:
	for l in ALL:
		if int(l.level) == level and level > 1:
			return l
	return {}


## Draws the hero on `rig` in a look (the current one by default).
static func dress(rig: CharacterRig, look := {}) -> void:
	var ch := GameManager.character
	var wearing := look if not look.is_empty() else current()
	var app: Dictionary = ch.get("appearance", GameData.default_appearance()).duplicate()
	app.outfit = wearing.get("outfit", app.get("outfit", ""))
	var worn := Equipment.looks()
	var gear := worn
	if wearing.id != "gear":
		gear = wearing.get("gear", {}).duplicate()
		if worn.has("weapon"):
			gear.weapon = worn.weapon  # the weapon in hand is always the real one
	rig.build(app, str(ch.get("class", "")), gear, not wearing.has("class_costume"))
