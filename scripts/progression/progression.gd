class_name Progression
extends RefCounted
## EXP, levels and the skill tree, applied to GameManager.character.
##   EXP for next level = 100 x level x (1 + 0.08 x (level - 1))

const MAX_LEVEL := 80
const SKILLS_PATH := "res://data/progression/skills.json"
const MAX_RANK := 2            # upgrades after learning a skill; the awakening comes on top
const RANK_POWER := 0.15
const RANK_COOLDOWN := 0.05
const MASTERY_USES := 25       # uses per mastery step
const MAX_MASTERY := 3
const MASTERY_POWER := 0.03
const SIGNATURE_POWER := 0.3
const SIGNATURE_COOLDOWN := 0.2
const SLOTS := 4               # Q, R, F, V; the ultimate has a fifth of its own
const SETS := 3                # the four keys hold this many sets of skills, one at a time
const PRESETS := 4             # arrangements of all the places that can be kept
const RESET_GOLD := 20         # a level, to start the tree over

static var _nodes_of := ""     # the class _nodes was built for
static var _nodes := {}


static func exp_to_next(level: int) -> int:
	return int(round(100.0 * level * (1.0 + 0.08 * (level - 1))))


## Adds EXP (after trait bonuses the caller applied) and levels up as often as
## it fills. Returns how many levels were gained.
static func grant_exp(amount: int) -> int:
	var ch := GameManager.character
	if ch.is_empty() or amount <= 0:
		return 0
	ch.exp = int(ch.get("exp", 0)) + amount
	GameManager.exp_gained.emit(amount)
	var gained := 0
	while int(ch.level) < MAX_LEVEL and int(ch.exp) >= exp_to_next(int(ch.level)):
		ch.exp = int(ch.exp) - exp_to_next(int(ch.level))
		ch.level = int(ch.level) + 1
		_apply_growth(ch)
		gained += 1
		GameManager.leveled_up.emit(int(ch.level))
	return gained


static func _apply_growth(ch: Dictionary) -> void:
	var cls := GameData.get_class_data(str(ch.get("class", "")))
	var attrs: Dictionary = ch.attributes
	for key in cls.get("growth", {}):
		attrs[key] = attrs.get(key, 0) + cls.growth[key]
	# Strength, agility and intelligence feed the derived combat stats a little.
	attrs.attack = attrs.get("attack", 0) + int(cls.growth.get("strength", 0) > 0) + 1
	attrs.magic_attack = attrs.get("magic_attack", 0) + int(cls.growth.get("intelligence", 0) > 0) + (1 if cls.growth.get("intelligence", 0) >= 2 else 0)
	attrs.defense = attrs.get("defense", 0) + (1 if cls.growth.get("vitality", 0) >= 1 else 0)
	attrs.magic_defense = attrs.get("magic_defense", 0) + 1
	ch.hp = int(Equipment.stat("hp"))
	ch.mp = int(Equipment.stat("mp"))


## A modifier from traits, specialisation and the tree (0.0 without).
static func modifier(key: String) -> float:
	var total := float(GameManager.character.get("modifiers", {}).get(key, 0.0))
	return total + float(specialization().get("modifiers", {}).get(key, 0.0)) + tree_bonus("modifier", key) + Equipment.modifier(key) + Contests.bonus(key)


static func gold_with_bonus(amount: int) -> int:
	return int(round(amount * (1.0 + modifier("gold_gain"))))


# --- the skill tree --------------------------------------------------------------
# GameManager.character.tree maps a node to its rank. A node is a skill or one
# step of an attribute line ("attack_1" to "attack_5"). The starting skills are
# known without being in it: their first entry there is already an upgrade.

static func skills() -> Dictionary:
	return GameData.load_json(SKILLS_PATH)


static func level() -> int:
	return int(GameManager.character.get("level", 1))


static func _class() -> String:
	return str(GameManager.character.get("class", ""))


## Every node of this class's tree by id: {id, kind, level, max, needs, ...}.
## Kinds: skill, passive, ultimate, stat.
static func nodes() -> Dictionary:
	if _nodes_of == _class() and not _nodes.is_empty():
		return _nodes
	_nodes_of = _class()
	_nodes = {}
	for a in GameData.get_class_data(_class()).get("abilities", []):
		var n: Dictionary = a.duplicate()
		n.merge({"kind": "skill", "level": 1, "starting": true, "max": 2 + MAX_RANK, "needs": []})
		_nodes[n.id] = n
	var before: Array = []  # what the next skill hangs from: either path will do
	var last_level := 0
	var row: Array = []
	for a in skills().skills.get(_class(), []):
		var n: Dictionary = a.duplicate()
		n.merge({"kind": "skill"})
		n.max = 1 if n.kind == "passive" else 2 + MAX_RANK
		if int(n.level) != last_level:
			before = row
			row = []
			last_level = int(n.level)
		n.needs = before
		row.append(n.id)
		_nodes[n.id] = n
	for line in skills().stats:
		for i in skills().stat_levels.size():
			var n: Dictionary = line.duplicate()
			n.id = "%s_%d" % [line.id, i + 1]
			n.line = line.id
			n.step = i
			n.kind = "stat"
			n.level = int(skills().stat_levels[i])
			n.max = int(skills().stat_ranks)
			n.gives = line.ranks[i]
			n.needs = ["%s_%d" % [line.id, i]] if i > 0 else []
			if line.id == "attack":
				n.merge({"name": "Magic", "icon": "kit/icons/magic.png", "stat": "magic_attack", "text": "+%d magic attack"}, true)
			_nodes[n.id] = n
	return _nodes


static func node(id: String) -> Dictionary:
	return nodes().get(id, {})


static func _tree() -> Dictionary:
	return GameManager.character.get("tree", {})


## 0 = not learned, 1 = learned, more = upgraded.
static func tree_rank(id: String) -> int:
	return int(_tree().get(id, 0)) + (1 if node(id).get("starting", false) else 0)


static func knows(id: String) -> bool:
	return tree_rank(id) > 0


## The last upgrade of a skill: stronger than the others, and it gives the
## skill something new. It opens late, the first skills before the last ones.
static func awakens_at(n: Dictionary) -> int:
	var when: Dictionary = skills().awakening.levels
	return int(when.ultimate if n.kind == "ultimate" else when.early if int(n.level) <= int(skills().awakening.early_until) else when.late)


static func is_awake(id: String) -> bool:
	return tree_rank(id) > 1 + MAX_RANK


## What a skill can do once it is awake ("" if it only gets stronger).
static func awakening(id: String) -> String:
	return str(skills().awakening.gives.get(id, ""))


static func points_earned() -> int:
	return int(skills().points_per_level) * (level() - 1)


## Points left to spend. Worked out from the level, so nothing can be lost.
static func points() -> int:
	var spent := 0
	for r in _tree().values():
		spent += int(r)
	return points_earned() - spent


## Why a node cannot be bought now, or "" if it can.
static func refusal(id: String) -> String:
	var n := node(id)
	if n.is_empty():
		return "No such skill."
	if tree_rank(id) >= int(n.max):
		return "Fully learned." if int(n.max) == 1 else "As strong as it gets."
	if level() < int(n.level):
		return "Opens at level %d." % int(n.level)
	if n.kind != "stat" and tree_rank(id) > MAX_RANK and level() < awakens_at(n):
		return "Awakens at level %d." % awakens_at(n)
	if n.has("path") and str(specialization().get("id", "")) != n.path:
		return "Belongs to the %s path." % _path_name(n.path)
	if not n.needs.is_empty() and not n.needs.any(knows):
		var first: Dictionary = node(n.needs[0])
		return "Learn the step before it first." if n.kind == "stat" or n.needs.size() > 1 else "Learn %s first." % first.name
	if points() <= 0:
		return "No points left. Each level gives %d." % int(skills().points_per_level)
	return ""


static func _path_name(id: String) -> String:
	for s in specialization_choices():
		if s.id == id:
			return s.name
	return id


## Spends one point on a node. A newly learned skill takes the first free key.
static func learn(id: String) -> bool:
	if refusal(id) != "":
		return false
	var tree := _tree()
	tree[id] = int(tree.get(id, 0)) + 1
	GameManager.character.tree = tree
	if node(id).kind == "skill" and tree_rank(id) == 1:
		_place_skills()
	return true


## What the attribute lines add to a stat ("stat", "hp") or a modifier
## ("modifier", "crit_bonus").
static func tree_bonus(what: String, key: String) -> float:
	var total := 0.0
	var tree := _tree()
	for id in tree:
		var n := node(id)
		if n.get(what, "") == key:
			total += float(n.gives) * int(tree[id])
	return total


static func reset_cost() -> int:
	return RESET_GOLD * level()


## Every point and the path back, for gold.
static func reset_tree() -> bool:
	if not InventoryManager.spend_gold(reset_cost()):
		return false
	var ch := GameManager.character
	ch.tree = {}
	ch.erase("specialization")
	ch.erase("signature")
	ch.erase("loadout")
	ch.erase("skill_set")
	Equipment.shed()
	Equipment.clamp_vitals()
	return true


# --- paths and the signature skill -------------------------------------------------
static func specialization_choices() -> Array:
	return skills().specializations.get(_class(), [])


static func specialization() -> Dictionary:
	var id := str(GameManager.character.get("specialization", ""))
	if id == "":
		return {}
	for s in specialization_choices():
		if s.id == id:
			return s
	return {}


static func can_specialize() -> bool:
	return specialization().is_empty() and level() >= int(skills().specialization_level)


static func choose_specialization(id: String) -> bool:
	if not can_specialize():
		return false
	for s in specialization_choices():
		if s.id == id:
			GameManager.character.specialization = id
			_change_skills(GameManager.character)
			return true
	return false


## Skills that every mage could learn before the two paths had their own.
## Points spent on them move to what the path has at that place, and so do
## their keys, their practice and the signature.
const MOVED := {
	"archmage": {"mana_well": "astral_sage"},
	"necromancer": {"meteor": "raise_skeleton", "chain_lightning": "life_drain", "frozen_ring": "bone_spear", "arcane_surge": "curse_of_decay",
		"mana_well": "soul_sovereign", "wall_of_fire": "corpse_explosion", "arcane_beam": "wraith_form", "starfall": "army_of_the_dead"},
}


static func _change_skills(ch: Dictionary) -> void:
	var tree: Dictionary = ch.get("tree", {})
	var keys: Array = ch.get("loadout", [])
	var uses: Dictionary = ch.get("skill_uses", {})
	var moved: Dictionary = MOVED.get(ch.get("specialization", ""), {})
	for old: String in moved:
		var now: String = moved[old]
		if tree.has(old):
			tree[now] = maxi(int(tree[old]), int(tree.get(now, 0)))
			tree.erase(old)
		if uses.has(old):
			uses[now] = maxf(float(uses[old]), float(uses.get(now, 0.0)))
			uses.erase(old)
		for places: Array in [keys] + ch.get("presets", []):
			if places.has(old):
				places[places.find(old)] = now
		if ch.get("signature", "") == old:
			ch.signature = now


static func signature() -> String:
	return str(GameManager.character.get("signature", ""))


static func choose_signature(id: String) -> bool:
	if level() < int(skills().signature_level) or not known_skills().has(id):
		return false
	GameManager.character.signature = id
	return true


# --- skills in use -----------------------------------------------------------------
## The learned skills that can go on Q, R, F and V.
static func known_skills() -> Array:
	return nodes().keys().filter(func(id): return node(id).kind == "skill" and knows(id))


## The ultimate of this class, or of the path taken.
static func ultimate() -> Dictionary:
	var first := {}
	for n in nodes().values():
		if n.kind != "ultimate":
			continue
		if not n.has("path") or n.path == str(specialization().get("id", "")):
			return n
		if first.is_empty():
			first = n
	return first


## The skill in every place: four keys, SETS times ("" for none). A learned skill
## that has no place yet takes the first free one, so none is ever out of reach.
static func loadout() -> Array:
	var saved: Array = GameManager.character.get("loadout", [])
	return _places(saved) if saved.size() == SLOTS * SETS else _place_skills()


static func _places(saved: Array) -> Array:
	var out := []
	for i in SLOTS * SETS:
		var id := str(saved[i]) if i < saved.size() else ""
		out.append(id if id != "" and knows(id) and not out.has(id) else "")
	return out


static func _place_skills() -> Array:
	var out := _places(GameManager.character.get("loadout", []))
	for id: String in known_skills():
		if not out.has(id) and out.has(""):
			out[out.find("")] = id
	GameManager.character.loadout = out
	return out


## Which set the keys hold now.
static func skill_set() -> int:
	var at := int(GameManager.character.get("skill_set", 0))
	return at if at in sets_in_use() else 0


static func sets_in_use() -> Array:
	var slots := loadout()
	return range(SETS).filter(func(s: int) -> bool: return s == 0 or slots.slice(s * SLOTS, (s + 1) * SLOTS).any(func(id: String) -> bool: return id != ""))


## The next set that has a skill in it. False if there is only one.
static func turn_skills() -> bool:
	var used := sets_in_use()
	if used.size() < 2:
		return false
	GameManager.character.skill_set = used[(used.find(skill_set()) + 1) % used.size()]
	return true


## Puts a skill on a key. If it had another key, the two swap.
static func set_slot(slot: int, id: String) -> bool:
	if slot < 0 or slot >= SLOTS * SETS or not known_skills().has(id):
		return false
	var slots := loadout()
	var had := slots.find(id)
	if had >= 0:
		slots[had] = slots[slot]
	slots[slot] = id
	GameManager.character.loadout = slots
	return true


## A kept arrangement: the skill in every place, or [] while nothing is kept there.
static func preset(i: int) -> Array:
	var kept: Array = GameManager.character.get("presets", [])
	return kept[i] if i >= 0 and i < kept.size() and kept[i].size() == SLOTS * SETS else []


static func save_preset(i: int) -> void:
	if i < 0 or i >= PRESETS:
		return
	var kept: Array = GameManager.character.get("presets", [])
	while kept.size() < PRESETS:
		kept.append([])
	kept[i] = loadout().duplicate()
	GameManager.character.presets = kept


## Puts every skill where this preset has it. What is not learned (any more) leaves its
## place empty, and what was learned since takes the first free ones.
static func use_preset(i: int) -> bool:
	if preset(i).is_empty():
		return false
	GameManager.character.loadout = preset(i).duplicate()
	_place_skills()
	GameManager.character.skill_set = 0
	return true


## Whether the skills lie as in this preset now.
static func preset_in_use(i: int) -> bool:
	return not preset(i).is_empty() and _places(preset(i)) == loadout()


## Is there something to spend or choose?
static func waiting() -> bool:
	return points() > 0 or can_specialize() or (level() >= int(skills().signature_level) and signature() == "")


## What a level opens in the tree, or "".
static func news(at: int) -> String:
	if at == int(skills().specialization_level):
		return "Choose your path"
	if at == int(skills().signature_level):
		return "Choose your signature skill"
	if skills().awakening.levels.values().any(func(l: float) -> bool: return int(l) == at):
		return "Your ultimate can awaken" if at == int(skills().awakening.levels.ultimate) else "Skills can awaken"
	var names := []
	for n in nodes().values():
		if n.kind != "stat" and int(n.level) == at and (not n.has("path") or specialization().get("id", "") == n.path):
			names.append(n.name)
	return "" if names.is_empty() or at <= 1 else "Now in the tree: " + " or ".join(names)


## Practice: every use counts (Disciplined characters learn 10% faster).
static func record_use(ability_id: String) -> void:
	var uses: Dictionary = GameManager.character.get("skill_uses", {})
	uses[ability_id] = float(uses.get(ability_id, 0.0)) + 1.0 + modifier("skill_exp")
	GameManager.character.skill_uses = uses


static func mastery(ability_id: String) -> int:
	return mini(MAX_MASTERY, int(float(GameManager.character.get("skill_uses", {}).get(ability_id, 0.0)) / MASTERY_USES))


static func ability_power(ability_id: String) -> float:
	return 1.0 + RANK_POWER * clampi(tree_rank(ability_id) - 1, 0, MAX_RANK) + (float(skills().awakening.power) if is_awake(ability_id) else 0.0) + MASTERY_POWER * mastery(ability_id) \
		+ (SIGNATURE_POWER if signature() == ability_id else 0.0)


static func ability_cooldown(ability: Dictionary) -> float:
	var id := str(ability.get("id", ""))
	var cut := modifier("cooldown_reduction") + modifier("haste") + RANK_COOLDOWN * maxi(0, tree_rank(id) - 1) \
		+ (SIGNATURE_COOLDOWN if signature() == id else 0.0)
	return float(ability.get("cooldown", 1.0)) * (1.0 - minf(0.6, cut))


## Brings a character saved before the tree up to date: attribute points already
## spent are taken back out, so all of them can be spent again in the tree.
static func migrate(ch: Dictionary) -> void:
	_to_mage(ch)
	ch.merge({"specialization": {"pyromancer": "archmage", "arcanist": "necromancer"}.get(ch.get("specialization", ""), ch.get("specialization", ""))}, true)
	if ch.has("tree"):
		_change_skills(ch)
	if ch.is_empty() or ch.has("tree"):
		return
	var tree := {}
	for id in ch.get("skill_ranks", {}):
		tree[id] = int(ch.skill_ranks[id])
	var first: Dictionary = skills().skills.get(str(ch.get("class", "")), [{}])[0]
	if int(ch.get("level", 1)) >= int(first.get("level", 5)) and first.has("id"):
		tree[first.id] = int(tree.get(first.id, 0)) + 1
	ch.tree = tree
	var a: Dictionary = ch.get("attributes", {})
	var spent: Dictionary = ch.get("allocated", {})
	var take := func(stat: String, amount: float) -> void:
		if a.has(stat):
			a[stat] = a[stat] - amount
	for key in spent:
		var n := int(spent[key])
		take.call(key, n)
		match key:
			"strength":
				take.call("attack", n)
			"agility":
				take.call("crit_rate", 0.003 * n)
			"intelligence":
				take.call("magic_attack", n)
				take.call("mp", 3 * n)
			"vitality":
				take.call("hp", 6 * n)
				take.call("defense", n / 2)
	for old in ["allocated", "attribute_points", "skill_ranks"]:
		ch.erase(old)


## Every hero is a mage now. Those of the older classes keep their level, bag and
## quests, get a mage's body for that level, and have all their points to spend.
static func _to_mage(ch: Dictionary) -> void:
	if ch.is_empty() or ch.get("class", "") == "mage":
		return
	var mage := GameData.get_class_data("mage")
	var at := int(ch.get("level", 1))
	ch["class"] = "mage"
	ch.attributes = mage.attributes.duplicate()
	ch.move_speed = mage.move_speed
	ch.abilities = mage.abilities.map(func(a: Dictionary) -> String: return a.id)
	ch.tree = {}
	for old in ["specialization", "signature", "loadout", "skill_set", "skill_uses", "skill_ranks", "allocated", "attribute_points", "look"]:
		ch.erase(old)
	if not Looks.MAGES.has(str(ch.get("appearance", {}).get("presentation", ""))):
		ch.appearance = GameData.hero_look("girl")
	for i in at - 1:
		_apply_growth(ch)
