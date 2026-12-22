class_name Progression
extends RefCounted
## EXP, levels and stat growth (GDD section 21), applied to GameManager.character.
##   EXP for next level = 100 x level x (1 + 0.08 x (level - 1))

const MAX_LEVEL := 60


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
	ch.hp = attrs.hp
	ch.mp = attrs.mp


## A modifier from the character's traits (0.0 when they have none of it).
static func modifier(key: String) -> float:
	return float(GameManager.character.get("modifiers", {}).get(key, 0.0))


static func gold_with_bonus(amount: int) -> int:
	return int(round(amount * (1.0 + modifier("gold_gain"))))
