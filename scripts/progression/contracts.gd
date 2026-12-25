class_name Contracts
extends RefCounted
## The hunting contracts of the Adventurers Guild: three new ones each day, for the
## hero's level. They are quests like the others, but written by dice and kept in the
## saved game (QuestManager.contracts). One already taken stays until it is done.

const OPENS := &"k02_a_name_in_the_guild_book"
const MASTER := "guild_master"
const A_DAY := 3
const MANY := {"light": Vector2i(8, 12), "normal": Vector2i(6, 9), "strong": Vector2i(4, 6), "caster": Vector2i(5, 7), "elite": Vector2i(1, 1)}
const ASKED := [
	"%s again. The people out there have stopped going to their own fields. See to it.",
	"Somebody has pinned three complaints about %s to my door. Three! With a knife. Make them stop.",
	"The merchants pay well to get rid of the %s. I take a tenth for the ale.",
	"This one is simple. %s, far too many of them. Come back in one piece.",
	"Two of ours went out for the %s and came back without their boots. Your turn.",
]
const ASKED_GREAT := [
	"This is not one for beginners. %s has been seen again. Take potions. Then take more potions.",
	"Big game today: %s. If you hear it before you see it, you are standing too close.",
]
const DONE := [
	"Good, clean work. I have put a tick in the book. The tick at least stays where I write it.",
	"All of them? I had a bet that you would forget to count. Here is your pay.",
	"The road is quieter already. Here. And eat something, you look like a candle.",
	"Done before supper. The others will hate you. Well earned.",
]


static func are_open() -> bool:
	return QuestManager.state(OPENS) == QuestManager.State.COMPLETED


static func is_due() -> bool:
	return QuestManager.contract_day != TimeManager.day and are_open()


## New ones for today. Those under way stay.
static func renew() -> void:
	QuestManager.drop_contracts()
	QuestManager.contract_day = TimeManager.day
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("contracts %d %s" % [TimeManager.day, GameManager.character.get("name", "")])
	var taken := QuestManager.contracts.values().map(func(d: Dictionary) -> String: return d.objectives[0].target)
	var level := Progression.level()
	var usual := _who(level, taken, false)
	for i in A_DAY:
		var great := _who(level, taken, true) if i == A_DAY - 1 and dice.randf() < 0.4 else []
		var from := great if not great.is_empty() else usual
		if from.is_empty():
			return
		var id: String = from[dice.randi() % from.size()]
		usual.erase(id)
		QuestManager.contracts["contract_%d_%d" % [TimeManager.day, i + 1]] = _write(id, level, dice)


## Whose hunting suits this level: the nearest six kinds.
static func _who(level: int, taken: Array, great: bool) -> Array:
	var out := []
	for z: Dictionary in GameData.load_json("res://data/maps/kingdom_foes.json").zones:
		var kind := GameData.enemy(z.enemy)
		if z.enemy in out or z.enemy in taken or z.get("night", false) or kind.kind == "boss" or (kind.kind == "elite") != great:
			continue
		if int(kind.level[0]) <= level + (0 if great else 3) and (not great or int(kind.level[0]) >= level - 12):
			out.append(z.enemy)
	var off := func(id: String) -> int:
		var l: Array = GameData.enemy(id).level
		return maxi(0, maxi(int(l[0]) - level, level - int(l[1])))
	out.sort_custom(func(a: String, b: String) -> bool: return [off.call(a), a] < [off.call(b), b])
	return out.slice(0, 6)


static func plural(name: String) -> String:
	return name.trim_suffix("f") + "ves" if name.ends_with("olf") else name + "es" if name.ends_with("ch") else name + "s"


static func _write(id: String, hero: int, dice: RandomNumberGenerator) -> Dictionary:
	var kind := GameData.enemy(id)
	var great: bool = kind.kind == "elite"
	var level := clampi(hero, int(kind.level[0]), int(kind.level[1]))
	var span: Vector2i = MANY[kind.kind]
	var count := dice.randi_range(span.x, span.y)
	var who: String = kind.name if great else plural(kind.name)
	var said: String = (ASKED_GREAT if great else ASKED)[dice.randi() % (ASKED_GREAT if great else ASKED).size()] % who
	var land: String = kind.land
	return {"name": "Contract: %s" % who, "category": "Guild", "contract": true, "level": level, "land": land, "giver": MASTER,
		"summary": "A hunting contract of the Adventurers Guild. Tomorrow another one hangs in its place, but once you take it, it is yours until it is done.",
		"objectives": [{"type": "kill", "target": id, "count": count, "label": "Defeat %s" % who}],
		"rewards": {"exp": int(Progression.exp_to_next(level) * (0.22 if great else 0.15)), "gold": level * (30 if great else 18),
			"items": {GateAttack.potion("health" if dice.randf() < 0.5 else "mana"): 2 if great else 1}},
		"offer": [said], "progress": "They live in %s. The place is marked on your map." % land.replace("The ", "the ") if not great else "It was last seen in %s. The place is marked on your map." % land.replace("The ", "the "),
		"complete": [DONE[dice.randi() % DONE.size()]]}
