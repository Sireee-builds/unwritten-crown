class_name Looks
extends RefCounted
## The hero's clothes, changed on the Character screen (GameManager.character.look).
## A mage starts in worn-out clothes and gets a robe at level 5; each path has its
## own clothes from level 10, and from level 20 the hero is grown up. The older classes have a
## few looks made of the outfits and armour the game already has.

## The young mages: assets/hero/<art>_boy and <art>_girl, painted whole. "girl" is
## the name a girl has in those clothes, where it is another one. "once" is the
## level they opened at while the highest level was 50 (see keep_old).
const GROWN_FROM := 20  # the level of the first clothes in the last download (tools/pack_vercel.py)
const MAGE := [
	{"id": "village", "name": "Worn clothes", "level": 1, "art": "village"},
	{"id": "robe", "name": "Blue robe", "level": 5, "art": "teen"},
	{"id": "archmage", "name": "Archmage", "level": 10, "art": "archmage", "path": "archmage"},
	{"id": "necromancer", "name": "Necromancer", "level": 10, "art": "necromancer", "path": "necromancer"},
	{"id": "archmage20", "name": "High Archmage", "level": 20, "art": "archmage20", "path": "archmage"},
	{"id": "necromancer20", "name": "Bone Lord", "girl": "Bone Lady", "level": 20, "art": "necromancer20", "path": "necromancer"},
	{"id": "sage", "name": "Astral Sage", "level": 50, "once": 30, "art": "sage", "path": "archmage"},
	{"id": "sovereign", "name": "Soul Sovereign", "level": 50, "once": 30, "art": "sovereign", "path": "necromancer"},
	{"id": "sage50", "name": "Celestial King", "girl": "Celestial Queen", "level": 80, "once": 50, "art": "sage50", "path": "archmage"},
	{"id": "sovereign50", "name": "Soul Emperor", "girl": "Soul Empress", "level": 80, "once": 50, "art": "sovereign50", "path": "necromancer"},
]
const MAGES := {"masculine": "boy", "feminine": "girl"}

const ALL := [
	{"id": "gear", "name": "Worn gear", "level": 1},
	{"id": "wayfarer", "name": "Wayfarer", "level": 10, "outfit": "traveler", "gear": {"boots": "leather"}},
	{"id": "leathers", "name": "Hunter", "level": 20, "gear": {"armor": "leather", "boots": "hide"}},
	{"id": "ironbound", "name": "Ironbound", "level": 30, "gear": {"armor": "iron", "boots": "iron"}},
	{"id": "guardian", "name": "Guardian", "level": 50, "gear": {"armor": "guardian", "helmet": "guardian", "boots": "iron"}},
	{"id": "legend", "name": "Legend", "level": 80, "class_costume": true},
]


static func is_mage() -> bool:
	var ch := GameManager.character
	return str(ch.get("class", "")) == "mage" and MAGES.has(str(ch.get("appearance", {}).get("presentation", "")))


## Every look this hero has or can get.
static func wardrobe() -> Array:
	if not is_mage():
		return ALL
	var path := Equipment.path()  # the clothes of the path not taken are never seen
	var hers: bool = GameManager.character.appearance.presentation == "feminine"
	var out := []
	for l: Dictionary in MAGE:
		if (not l.has("path") or path == "" or l.path == path) and is_drawn(l):
			out.append(l.merged({"name": l.girl}, true) if hers and l.has("girl") else l)
	return out


## Clothes are hidden until their pictures are in the game: on the web those of
## grown heroes come last.
static func is_drawn(look: Dictionary) -> bool:
	return (int(look.level) < GROWN_FROM or GameParts.grown_there()) and ResourceLoader.exists("res://assets/hero/%s_%s/base.png" % [look.art, MAGES[GameManager.character.appearance.presentation]])


## The last look this hero has opened.
static func best() -> Dictionary:
	return wardrobe().filter(unlocked).back()


## The look by that name; else the first, or a mage's best so far.
static func find(id: String) -> Dictionary:
	var all := wardrobe()
	for l in all:
		if l.id == id:
			return l
	return best() if is_mage() else all[0]


static func current() -> Dictionary:
	var l := find(str(GameManager.character.get("look", "gear")))
	return l if unlocked(l) else find("")


static func unlocked(look: Dictionary) -> bool:
	var ch := GameManager.character
	return (int(ch.get("level", 1)) >= int(look.level) or look.id in ch.get("looks_kept", [])) and look.get("path", Equipment.path()) == Equipment.path()


## Heroes from before level 80 keep the clothes they had already earned.
static func keep_old(ch: Dictionary) -> void:
	if ch.is_empty() or ch.has("looks_kept"):
		return
	ch.looks_kept = MAGE.filter(func(l: Dictionary) -> bool: return l.has("once") and int(ch.get("level", 1)) >= int(l.once)).map(func(l: Dictionary) -> String: return l.id)


static func wear(id: String) -> bool:
	if not unlocked(find(id)):
		return false
	GameManager.character.look = find(id).id
	return true


## The look that opens at exactly this level, or {}.
static func opened_at(level: int) -> Dictionary:
	for l in wardrobe():
		if int(l.level) == level and level > 1 and unlocked(l):
			return l
	return {}


## The painted heroes in their level 1 clothes. Each class has its kind of
## weapon and the picture used for all its weapons until the others are painted.
const BOY := "res://assets/hero/boy_1"
const GIRL := "res://assets/hero/girl_1"
const PAINTED := {"masculine": BOY, "feminine": GIRL}
const WEAPONS := {"warrior": ["sword", "iron_sword"], "archer": ["bow", "ash_bow"], "mage": ["staff", "oak_staff"],
	"assassin": ["daggers", "iron_daggers"], "paladin": ["mace", "iron_mace"]}


## Draws the hero on `rig` in a look (the current one by default). `trial` shows
## the painted hero with another class's weapon. A `still` one only stands there.
static func dress(rig: CharacterRig, look := {}, trial := "", still := false) -> void:
	var ch := GameManager.character
	var wearing := look if not look.is_empty() else current()
	var app: Dictionary = ch.get("appearance", GameData.default_appearance()).duplicate()
	if trial == "" and wearing.has("art"):  # a mage, who casts with bare hands
		rig.paint_hero("res://assets/hero/%s_%s" % [wearing.art, MAGES[app.presentation]], "magic", "", still)
		return
	app.outfit = wearing.get("outfit", app.get("outfit", ""))
	var painted: String = PAINTED.get(str(app.get("presentation", "")), "")
	if wearing.id == "gear" and painted != "":
		var cls := trial if trial != "" else str(ch.get("class", "warrior"))
		var weapon: Array = WEAPONS.get(cls, WEAPONS.warrior)
		rig.paint_hero(painted, weapon[0], weapon[1])
		return
	var gear: Dictionary = wearing.get("gear", {}).duplicate()
	gear.weapon = "iron"
	rig.build(app, str(ch.get("class", "")), gear, not wearing.has("class_costume"))
