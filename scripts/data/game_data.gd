class_name GameData
extends RefCounted
## Read-only game data loaded from the JSON files in res://data.
## Files are parsed once and cached. Lookups return copies-by-reference of
## the cached dictionaries, so callers must not modify what they receive.

const CLASSES_PATH := "res://data/classes/classes.json"
const TRAITS_PATH := "res://data/traits/traits.json"
const APPEARANCE_PATH := "res://data/appearance.json"

static var _cache: Dictionary = {}


static func load_json(path: String) -> Dictionary:
	if _cache.has(path):
		return _cache[path]
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("Could not read game data: %s" % path)
		parsed = {}
	_cache[path] = parsed
	return parsed


# --- classes ---------------------------------------------------------------

static func classes() -> Array:
	return load_json(CLASSES_PATH).get("classes", [])


static func class_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for c in classes():
		ids.append(c.id)
	return ids


static func get_class_data(class_id: String) -> Dictionary:
	for c in classes():
		if c.id == class_id:
			return c
	return {}


static func attribute_order() -> Array:
	return load_json(CLASSES_PATH).get("attribute_order", [])


static func attribute_name(attr: String) -> String:
	return load_json(CLASSES_PATH).get("attribute_names", {}).get(attr, attr.capitalize())


## Classes matching a search. Every word must match the name, role, tags,
## description, strengths, weapon or ability names. Best matches come first:
## a name that starts with the query beats a tag, which beats description text.
static func search_classes(query: String) -> Array:
	var words := query.strip_edges().to_lower().split(" ", false)
	if words.is_empty():
		return classes().duplicate()
	var scored: Array = []
	for c in classes():
		var score := 0
		var all_match := true
		for w in words:
			var s := _match_score(c, w)
			if s == 0:
				all_match = false
				break
			score += s
		if all_match:
			scored.append([score, c])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	return scored.map(func(pair): return pair[1])


static func _match_score(c: Dictionary, word: String) -> int:
	var name: String = c.name.to_lower()
	if name.begins_with(word):
		return 100
	if word in name:
		return 60
	for tag: String in c.get("tags", []):
		if tag.begins_with(word):
			return 40
	var abilities := " ".join(c.get("abilities", []).map(func(a): return a.name)).to_lower()
	var details := " ".join([c.role, abilities, c.starting_weapon.name, " ".join(c.strengths)]).to_lower()
	if word in details:
		return 20
	if word in (c.description + " " + c.playstyle + " " + c.characteristics).to_lower():
		return 5
	return 0


# --- traits ----------------------------------------------------------------

static func traits() -> Array:
	return load_json(TRAITS_PATH).get("traits", [])


static func trait_pick_count() -> int:
	return int(load_json(TRAITS_PATH).get("pick_count", 2))


static func get_trait(trait_id: String) -> Dictionary:
	for t in traits():
		if t.id == trait_id:
			return t
	return {}


# --- appearance ------------------------------------------------------------

const APPEARANCE_KEYS := {
	"presentation": "presentations",
	"hairstyle": "hairstyles",
	"hair_color": "hair_colors",
	"skin_tone": "skin_tones",
	"face": "faces",
	"outfit": "outfits",
}


## The choices for one appearance field ("hairstyle", "skin_tone", ...).
static func appearance_options(field: String) -> Array:
	return load_json(APPEARANCE_PATH).get(APPEARANCE_KEYS.get(field, field), [])


static func appearance_option(field: String, option_id: String) -> Dictionary:
	for o in appearance_options(field):
		if o.id == option_id:
			return o
	return {}


## Five colours (outline, dark, shadow, base, light) for a skin tone or hair colour.
static func ramp(field: String, option_id: String) -> PackedColorArray:
	var out := PackedColorArray()
	for hex: String in appearance_option(field, option_id).get("ramp", []):
		out.append(Color(hex))
	return out


static func default_appearance() -> Dictionary:
	var a := {}
	for field in APPEARANCE_KEYS:
		a[field] = appearance_options(field)[0].id
	a.hair_color = "chestnut"
	a.skin_tone = "fair"
	return a


static func random_appearance(rng: RandomNumberGenerator) -> Dictionary:
	var a := {}
	for field in APPEARANCE_KEYS:
		var opts := appearance_options(field)
		a[field] = opts[rng.randi_range(0, opts.size() - 1)].id
	return a


# --- world -----------------------------------------------------------------

const ENEMIES_PATH := "res://data/enemies/enemies.json"
const QUESTS_PATH := "res://data/quests/quests.json"
const NPCS_PATH := "res://data/npcs/npcs.json"
const ITEMS_PATH := "res://data/items/items.json"
const GREENFIELD_PATH := "res://data/maps/greenfield.json"


static func enemy_table() -> Dictionary:
	return load_json(ENEMIES_PATH)


static func enemy(enemy_id: String) -> Dictionary:
	for e in enemy_table().get("enemies", []):
		if e.id == enemy_id:
			return e
	return {}


static func quests() -> Dictionary:
	return load_json(QUESTS_PATH).get("quests", {})


static func quest(quest_id: String) -> Dictionary:
	return quests().get(quest_id, {})


static func npcs() -> Dictionary:
	return load_json(NPCS_PATH).get("npcs", {})


static func npc(npc_id: String) -> Dictionary:
	return npcs().get(npc_id, {})


static func item(item_id: String) -> Dictionary:
	return load_json(ITEMS_PATH).get("items", {}).get(item_id, {})


## Every item id, in the order of the database.
static func item_ids() -> Array:
	return load_json(ITEMS_PATH).get("items", {}).keys()


static func item_name(item_id: String) -> String:
	return str(item(item_id).get("name", item_id.capitalize()))


static func world_map() -> Dictionary:
	return load_json(GREENFIELD_PATH)
