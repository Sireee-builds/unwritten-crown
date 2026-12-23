class_name Progression
extends RefCounted
## EXP, levels and stat growth (GDD section 21), applied to GameManager.character.
##   EXP for next level = 100 x level x (1 + 0.08 x (level - 1))

const MAX_LEVEL := 50
const SKILLS_PATH := "res://data/progression/skills.json"
## Attribute points may go into these four (GDD section 8).
const ALLOCATABLE := ["strength", "agility", "intelligence", "vitality"]
const MAX_RANK := 2            # upgrades bought with skill points
const RANK_POWER := 0.15
const RANK_COOLDOWN := 0.05
const MASTERY_USES := 25       # uses per mastery step
const MAX_MASTERY := 3
const MASTERY_POWER := 0.03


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
	ch.attribute_points = int(ch.get("attribute_points", 0)) + 3
	ch.hp = int(Equipment.stat("hp"))
	ch.mp = int(Equipment.stat("mp"))


## A modifier from the character's traits and specialisation (0.0 without).
static func modifier(key: String) -> float:
	var total := float(GameManager.character.get("modifiers", {}).get(key, 0.0))
	return total + float(specialization().get("modifiers", {}).get(key, 0.0))


static func gold_with_bonus(amount: int) -> int:
	return int(round(amount * (1.0 + modifier("gold_gain"))))


# --- attributes ----------------------------------------------------------------
static func attribute_points() -> int:
	return int(GameManager.character.get("attribute_points", 0))


static func allocated(attribute: String) -> int:
	return int(GameManager.character.get("allocated", {}).get(attribute, 0))


## Spends one attribute point. Each also nudges the matching combat stats.
static func allocate(attribute: String) -> bool:
	var ch := GameManager.character
	if attribute_points() <= 0 or not ALLOCATABLE.has(attribute):
		return false
	var a: Dictionary = ch.attributes
	var spent: Dictionary = ch.get("allocated", {})
	spent[attribute] = int(spent.get(attribute, 0)) + 1
	ch.allocated = spent
	ch.attribute_points = attribute_points() - 1
	a[attribute] = int(a.get(attribute, 0)) + 1
	match attribute:
		"strength":
			a.attack = int(a.get("attack", 0)) + 1
		"agility":
			a.crit_rate = float(a.get("crit_rate", 0.05)) + 0.003
		"intelligence":
			a.magic_attack = int(a.get("magic_attack", 0)) + 1
			a.mp = int(a.get("mp", 0)) + 3
			ch.mp = int(ch.get("mp", 0)) + 3
		"vitality":
			a.hp = int(a.get("hp", 0)) + 6
			ch.hp = int(ch.get("hp", 0)) + 6
			if int(spent[attribute]) % 2 == 0:
				a.defense = int(a.get("defense", 0)) + 1
	return true


# --- skills --------------------------------------------------------------------
static func skills() -> Dictionary:
	return GameData.load_json(SKILLS_PATH)


static func advanced_ability() -> Dictionary:
	return skills().advanced.get(str(GameManager.character.get("class", "")), {})


static func advanced_unlocked() -> bool:
	return int(GameManager.character.get("level", 1)) >= int(skills().advanced_level)


static func specialization_choices() -> Array:
	return skills().specializations.get(str(GameManager.character.get("class", "")), [])


static func specialization() -> Dictionary:
	var id := str(GameManager.character.get("specialization", ""))
	if id == "":
		return {}
	for s in specialization_choices():
		if s.id == id:
			return s
	return {}


static func can_specialize() -> bool:
	return specialization().is_empty() and int(GameManager.character.get("level", 1)) >= int(skills().specialization_level)


static func choose_specialization(id: String) -> bool:
	if not can_specialize():
		return false
	for s in specialization_choices():
		if s.id == id:
			GameManager.character.specialization = id
			return true
	return false


## One skill point per even level, less those already spent. Worked out from
## the level, so older saves get theirs too.
static func skill_points() -> int:
	var spent := 0
	for r in GameManager.character.get("skill_ranks", {}).values():
		spent += int(r)
	return int(GameManager.character.get("level", 1)) / 2 - spent


static func rank(ability_id: String) -> int:
	return int(GameManager.character.get("skill_ranks", {}).get(ability_id, 0))


static func upgrade(ability_id: String) -> bool:
	if skill_points() <= 0 or rank(ability_id) >= MAX_RANK:
		return false
	var ranks: Dictionary = GameManager.character.get("skill_ranks", {})
	ranks[ability_id] = rank(ability_id) + 1
	GameManager.character.skill_ranks = ranks
	return true


## Practice: every use counts (Disciplined characters learn 10% faster).
static func record_use(ability_id: String) -> void:
	var uses: Dictionary = GameManager.character.get("skill_uses", {})
	uses[ability_id] = float(uses.get(ability_id, 0.0)) + 1.0 + modifier("skill_exp")
	GameManager.character.skill_uses = uses


static func mastery(ability_id: String) -> int:
	return mini(MAX_MASTERY, int(float(GameManager.character.get("skill_uses", {}).get(ability_id, 0.0)) / MASTERY_USES))


static func ability_power(ability_id: String) -> float:
	return 1.0 + RANK_POWER * rank(ability_id) + MASTERY_POWER * mastery(ability_id)


static func ability_cooldown(ability: Dictionary) -> float:
	var cut := modifier("cooldown_reduction") + RANK_COOLDOWN * rank(str(ability.get("id", "")))
	return float(ability.get("cooldown", 1.0)) * (1.0 - cut)
