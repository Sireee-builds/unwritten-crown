class_name Loot
extends RefCounted
## What the fallen leave behind besides the plain things in enemies.json: pieces
## of the sets that suit their level, one piece of its own from each named
## creature (its item says "boss"), and the better materials.

## Named creatures by the tag quests know them by, or by their id.
const NAMED := {
	"ancient_beast": "The Ancient Forest Beast", "goblin_lord": "The Goblin Lord", "ploughbreaker": "The Ploughbreaker",
	"mushroom_mother": "The Mushroom Mother", "black_howler": "The Black Howler", "heartwood_warden": "The Heartwood Warden",
	"red_warlord": "The Red Warlord", "pale_beast": "The Pale Beast",
}
const PIECE_CHANCE := 0.02
const TIER_FROM := {"uncommon": 10, "rare": 20, "epic": 30, "legendary": 40}


static func roll(e: Enemy, rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	var luck := 1.0 + Progression.modifier("luck")
	var who: String = NAMED.get(e.tag, NAMED.get(e.id, ""))
	if who != "":
		for id in GameData.item_ids():
			if GameData.item(id).get("boss", "") == who:
				out.append(id)
	if who != "" or e.tag == "old_greyfang":
		if e.level >= 10:
			out.append_array(["moonstone", "moonstone"] if e.level >= 16 else ["silver_ore", "silver_ore", "silver_ore"])
			out.append(piece(e.level, rng))
		if e.level >= 19:
			out.append("soul_ember")
	elif e.level >= 8:
		if rng.randf() < PIECE_CHANCE * luck:
			out.append(piece(e.level, rng))
		if e.level >= 10 and rng.randf() < 0.07 * luck:
			out.append("arcane_dust")
		if e.level >= 14 and rng.randf() < 0.05 * luck:
			out.append("silver_ore")
		if e.level >= 17 and rng.randf() < 0.045 * luck:
			out.append("moonstone")
	return out.filter(func(id: String) -> bool: return id != "")


## A piece of the best set that a creature of this level may carry; mostly one
## the hero can use.
static func piece(level: int, rng: RandomNumberGenerator) -> String:
	var fit: Array = []
	for id in GameData.item_ids():
		var item := GameData.item(id)
		if item.get("source", "") == "craft" and item.rarity != "legendary" and int(item.level) <= maxi(10, level) \
				and int(item.level) > level - 12 and item.get("path", Equipment.path()) == Equipment.path():
			fit.append(id)
	if fit.is_empty() and level > 30:  # the last sets are made only by masters: one of the best below them
		return piece(level - 6, rng)
	return "" if fit.is_empty() else fit[rng.randi() % fit.size()]
