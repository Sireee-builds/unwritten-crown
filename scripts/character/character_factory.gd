class_name CharacterFactory
extends RefCounted
## Builds and checks the starting character: the dictionary that
## GameManager.character holds and every save stores.

const NAME_MIN := 2
const NAME_MAX := 16
const STARTING_GOLD := 15
const STARTING_ITEMS := {&"bread": 3, &"minor_health_potion": 2}


## Returns "" if the name is acceptable, otherwise a reason for the player.
static func name_error(name: String) -> String:
	var n := clean_name(name)
	if n.length() < NAME_MIN:
		return "A name needs at least %d letters." % NAME_MIN
	if n.length() > NAME_MAX:
		return "A name can be at most %d characters." % NAME_MAX
	var re := RegEx.create_from_string("^[\\p{L}][\\p{L}' -]*$")
	if re.search(n) == null:
		return "Use letters, spaces, apostrophes or hyphens, starting with a letter."
	return ""


## Trims the ends and collapses repeated spaces.
static func clean_name(name: String) -> String:
	var parts := name.strip_edges().split(" ", false)
	return " ".join(parts)


## Returns "" if the choices make a valid character, otherwise the first problem.
static func validate(name: String, appearance: Dictionary, class_id: String, trait_ids: Array) -> String:
	var err := name_error(name)
	if err != "":
		return err
	for field in GameData.APPEARANCE_KEYS:
		if GameData.appearance_option(field, str(appearance.get(field, ""))).is_empty():
			return "Choose a %s." % field.replace("_", " ")
	if GameData.get_class_data(class_id).is_empty():
		return "Choose a class."
	var picks := GameData.trait_pick_count()
	if trait_ids.size() != picks:
		return "Choose %d traits." % picks
	var seen := {}
	for t in trait_ids:
		if GameData.get_trait(str(t)).is_empty() or seen.has(t):
			return "Choose %d different traits." % picks
		seen[t] = true
	return ""


## The level-1 character for the given choices. Call validate() first.
static func create(name: String, appearance: Dictionary, class_id: String, trait_ids: Array) -> Dictionary:
	var cls := GameData.get_class_data(class_id)
	var attributes: Dictionary = cls.attributes.duplicate()
	var app := {}
	for field in GameData.APPEARANCE_KEYS:
		app[field] = str(appearance[field])
	var out := {
		"name": clean_name(name),
		"appearance": app,
		"class": class_id,
		"traits": trait_ids.map(func(t): return str(t)),
		"level": 1,
		"exp": 0,
		"tree": {},
		"attributes": attributes,
		"hp": attributes.hp,
		"mp": attributes.mp,
		"move_speed": cls.move_speed,
		"modifiers": trait_modifiers(trait_ids),
		"weapon": cls.get("starting_weapon", {}).get("id", ""),
		"abilities": cls.abilities.map(func(a): return a.id),
		"location": "hometown",
		"looks_kept": [],
	}
	if out.weapon == "":  # bare hands
		out.equipment = {}
	return out


## All traits' modifiers summed by name.
static func trait_modifiers(trait_ids: Array) -> Dictionary:
	var out := {}
	for t in trait_ids:
		for key: String in GameData.get_trait(str(t)).get("modifiers", {}):
			out[key] = out.get(key, 0.0) + float(GameData.get_trait(str(t)).modifiers[key])
	return out


## Puts the starting gold and items into the inventory.
static func grant_starting_kit() -> void:
	InventoryManager.add_gold(STARTING_GOLD)
	for item: StringName in STARTING_ITEMS:
		InventoryManager.add_item(item, STARTING_ITEMS[item])
