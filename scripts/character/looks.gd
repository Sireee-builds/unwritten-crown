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


## The painted heroes in their level 1 clothes. Each class has its kind of
## weapon and the picture used for all its weapons until the others are painted.
const BOY := "res://assets/hero/boy_1"
const GIRL := "res://assets/hero/girl_1"
const PAINTED := {"masculine": BOY, "feminine": GIRL}
## The new mages, who cast with bare hands. The girl is still to be painted.
const MAGES := {"masculine": "res://assets/hero/teen_boy"}
const WEAPONS := {"warrior": ["sword", "iron_sword"], "archer": ["bow", "ash_bow"], "mage": ["staff", "oak_staff"],
	"assassin": ["daggers", "iron_daggers"], "paladin": ["mace", "iron_mace"]}


## Draws the hero on `rig` in a look (the current one by default). `trial` shows
## the painted hero with another class's weapon.
static func dress(rig: CharacterRig, look := {}, trial := "") -> void:
	var ch := GameManager.character
	var wearing := look if not look.is_empty() else current()
	var app: Dictionary = ch.get("appearance", GameData.default_appearance()).duplicate()
	app.outfit = wearing.get("outfit", app.get("outfit", ""))
	var worn := Equipment.looks()
	var painted: String = PAINTED.get(str(app.get("presentation", "")), "")
	if wearing.id == "gear" and painted != "":
		var cls := trial if trial != "" else str(ch.get("class", "warrior"))
		var mage: String = MAGES.get(str(app.get("presentation", "")), "")
		if trial == "" and cls == "mage" and mage != "":
			rig.paint_hero(mage, "magic", "")
			return
		var weapon: Array = WEAPONS.get(cls, WEAPONS.warrior)
		var own := str(Equipment.worn().get("weapon", ""))
		var shown: String = weapon[1] if trial != "" or not ResourceLoader.exists("%s/%s_base.png" % [painted, own]) else own
		rig.paint_hero(painted, weapon[0], shown if trial != "" or own != "" else "")
		return
	var gear := worn
	if wearing.id != "gear":
		gear = wearing.get("gear", {}).duplicate()
		if worn.has("weapon"):
			gear.weapon = worn.weapon  # the weapon in hand is always the real one
	rig.build(app, str(ch.get("class", "")), gear, not wearing.has("class_costume"))
