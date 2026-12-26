class_name Contracts
extends RefCounted
## The board of the Adventurers Guild: quests of seven ranks, F (the easiest) to S, written
## by tools/guild_quests.py. Three new sheets for each rank hang there every morning and a
## fourth at noon; within three days each of a rank's twelve has had its turn, and then they
## come again. The board of today and the quests under way are kept in the saved game
## (QuestManager.contracts: quest -> {"by": the guild member who took it}).
## The trial for a rank hangs beside them, written here.

const OPENS := &"k02_a_name_in_the_guild_book"
const MASTER := "guild_quests"  # Elspeth Marlow, for quests and ranks
const RANKS := ["F", "E", "D", "C", "B", "A", "S"]
const LEVELS := {"F": [30, 36], "E": [37, 43], "D": [44, 50], "C": [51, 57], "B": [58, 64], "A": [65, 72], "S": [73, 80]}
const COLORS := {"F": Color("a9a79f"), "E": Color("9fc08a"), "D": Color("6fb7c9"), "C": Color("7f9be8"), "B": Color("b58be6"), "A": Color("e6a14f"), "S": Color("e8665c")}
const KINDS := {"hunt": "Hunt", "great": "Great hunt", "gather": "Gather", "deliver": "Deliver", "lost": "Lost item", "patrol": "Patrol", "rescue": "Rescue", "camp": "Clear a camp", "defend": "Defend"}
const MARKS := ["open", "taken", "done", "trial"]  # the last row of the picture
const PATH := "res://data/quests/guild_quests.json"
const ICONS := "res://assets/ui/guild/quests.png"
const ICON := 96.0
const NOON := 12 * 60
const FREE := 2  # of each rank are always left for the hero

static var _sheets := {}
static var _paid_for := -1  # the hero's rank they were written for


static func are_open() -> bool:
	return QuestManager.state(OPENS) == QuestManager.State.COMPLETED


## The board changes twice a day.
static func _turn() -> int:
	return TimeManager.day * 2 + int(TimeManager.minute_of_day >= NOON)


static func is_due() -> bool:
	return are_open() and (QuestManager.contract_day != _turn() or GuildRank.trial() > 0 and not QuestManager.contracts.has(_trial_id()))


## The sheets of today. Those under way stay, whatever day it is.
static func renew() -> void:
	if GuildRank.trial() > 0 and not QuestManager.contracts.has(_trial_id()):
		QuestManager.contracts[_trial_id()] = _write_trial(GuildRank.trial())
	if QuestManager.contract_day == _turn():
		return
	if QuestManager.contract_day / 2 != TimeManager.day:
		QuestManager.drop_contracts()
	QuestManager.contract_day = _turn()
	for rank: String in RANKS:
		for id in today(rank):
			if not QuestManager.contracts.has(id):
				QuestManager.contracts[id] = {}


## What hangs on the board for a rank now.
static func today(rank: String) -> Array:
	return of_day(rank, TimeManager.day).slice(0, 4 if TimeManager.minute_of_day >= NOON else 3)


static func of_day(rank: String, day: int) -> Array:
	var all := all_of(rank)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("board %s %d %s" % [rank, day / 3, GameManager.character.get("name", "")])
	for i in range(all.size() - 1, 0, -1):
		var k := dice.randi_range(0, i)
		var kept: String = all[i]
		all[i] = all[k]
		all[k] = kept
	return all.slice(day % 3 * 4, day % 3 * 4 + 4)


static func all_of(rank: String) -> Array:
	var book: Dictionary = GameData.load_json(PATH).quests
	return book.keys().filter(func(id: String) -> bool: return book[id].rank == rank)


## A quest of the guild as a definition like all others, with today's pay.
static func sheet(id: String) -> Dictionary:
	if GuildRank.rank() != _paid_for:
		_paid_for = GuildRank.rank()
		_sheets.clear()
	if not _sheets.has(id):
		var def: Dictionary = GameData.load_json(PATH).quests.get(id, {}).duplicate(true)
		if not def.is_empty():
			def.rewards.gold = roundi(float(def.rewards.gold) * (1.0 + GuildRank.PAY * maxi(0, GuildRank.rank() - 1)))
		_sheets[id] = def
	return _sheets[id]


# --- the others in the guild ------------------------------------------------------
## Who has taken it from the board, "" for nobody (or the hero).
static func taken_by(id: String) -> String:
	return str(QuestManager.contracts.get(id, {}).get("by", ""))


## What somebody of the guild may take: enough always stays for the hero.
static func left_for_others(rank: String) -> Array:
	var free := today(rank).filter(func(id: String) -> bool: return QuestManager.state(StringName(id)) == QuestManager.State.INACTIVE and QuestManager.contracts.has(id) and taken_by(id) == "")
	return free if free.size() > FREE else []


static func take(id: String, who: String) -> void:
	QuestManager.contracts[id] = {"by": who}


# --- pictures ---------------------------------------------------------------------
static func picture(at: Array) -> AtlasTexture:
	var t := AtlasTexture.new()
	t.atlas = load(ICONS)
	t.region = Rect2(float(at[0]) * ICON, float(at[1]) * ICON, ICON, ICON)
	t.filter_clip = true
	return t


static func icon(id: StringName) -> Texture2D:
	var def := QuestManager.definition(id)
	return picture(def.icon) if def.has("icon") else mark("trial")


static func mark(which: String) -> Texture2D:
	return picture([MARKS.find(which), RANKS.size()])


# --- the trials -------------------------------------------------------------------
static func _trial_id() -> String:
	return "trial_%s" % str(GuildRank.RANKS[GuildRank.trial()][0]).to_lower()


## One or two great ones near the hero's level, alone.
static func _write_trial(to: int) -> Dictionary:
	var level := Progression.level()
	var great := []
	for z: Dictionary in GameData.load_json("res://data/maps/kingdom_foes.json").zones:
		if GameData.enemy(z.enemy).kind == "elite" and not z.enemy in great:
			great.append(z.enemy)
	var off := func(id: String) -> int: return absi(int(GameData.enemy(id).level[0]) - level)
	great.sort_custom(func(a: String, b: String) -> bool: return off.call(a) < off.call(b))
	great = great.slice(0, GuildRank.TRIALS[to])
	var names := " and ".join(great.map(func(id: String) -> String: return str(GameData.enemy(id).name).replace("The ", "the ")))
	var rank: String = GuildRank.RANKS[to][0]
	return {"name": "The Trial for %s" % rank, "category": "Guild", "contract": true, "trial": to, "level": level, "land": GameData.enemy(great[0]).land, "giver": MASTER,
		"summary": "Whoever wants to be %s in the Adventurers Guild shows that they can stand alone. This sheet stays on the board until it is done." % rank,
		"objectives": great.map(func(id: String) -> Dictionary: return {"type": "kill", "target": id, "count": 1, "label": "Defeat %s" % str(GameData.enemy(id).name).replace("The ", "the ")}),
		"rewards": {"exp": int(Progression.exp_to_next(level) * 0.25 * great.size()), "gold": level * 40 * great.size(), "items": {GateAttack.potion("health"): 3, GateAttack.potion("mana"): 3}},
		"offer": ["So you want to be %s. Then it's %s, and nobody goes with you. The Marshal always knows if somebody did. I don't know how. She just does." % [rank.to_lower(), names]],
		"progress": "The place is marked on your map. Take your time. The badge does not rust.",
		"complete": ["Alone! The Marshal has nodded. She doesn't nod often. Give me your badge, please. No, the old one. Here is the %s one. I've polished it. Twice." % rank.to_lower()]}
