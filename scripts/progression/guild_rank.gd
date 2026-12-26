class_name GuildRank
extends RefCounted
## The hero's rank in the Adventurers Guild. Points come from its contracts and from
## defending the gates (AchievementManager counts both). Silver and gold also ask for a
## trial: a sheet on the board, to be hunted alone. A rank makes the hero a little
## stronger and contracts pay more.

## The name, the points, and what is added to health, mana, attack and defence.
const RANKS := [["", 0, 0.0], ["Iron", 0, 0.02], ["Bronze", 100, 0.04], ["Silver", 300, 0.07], ["Gold", 700, 0.10]]
const BADGES := ["", "guild_1_iron", "guild_2_bronze", "guild_3_silver", "guild_4_gold"]
const CONTRACT := 10  # those from before there were ranks of quests; now each has its own
const GREAT := 15
const GATE := 15
const ALL_STANDING := 10  # more, if no guard fell
const PAY := 0.1  # more gold for a contract, for each rank above iron
const TRIALS := {3: 1, 4: 2}  # rank -> how many great ones
const STRONGER := ["hp", "mp", "attack", "magic_attack", "defense", "magic_defense"]


static func points() -> int:
	var am := AchievementManager
	return (am.counted("contract") - am.counted("contract_ranked")) * CONTRACT + am.counted("contract_points") + am.counted("contract_great") * GREAT + am.counted("gate") * GATE + am.counted("gate_all") * ALL_STANDING


static func rank() -> int:
	return int(GameManager.character.get("guild_rank", 0)) if Contracts.are_open() else 0


static func title() -> String:
	return RANKS[rank()][0]


static func bonus(stat: String) -> float:
	return RANKS[rank()][2] if stat in STRONGER and GameManager.character.has("guild_rank") else 0.0


## Points it takes for the next rank, or 0 at the top.
static func next() -> int:
	return int(RANKS[rank() + 1][1]) if rank() + 1 < RANKS.size() else 0


## The rank whose trial waits for the hero, or 0.
static func trial() -> int:
	var to := rank() + 1
	return to if TRIALS.has(to) and points() >= int(RANKS[to][1]) and not _passed(to) else 0


## Has the hero earned a rank? Then it is said aloud.
static func look(hud: Node = null) -> void:
	if not Contracts.are_open():
		return
	var before := rank()
	while rank() + 1 < RANKS.size() and points() >= int(RANKS[rank() + 1][1]) and _passed(rank() + 1):
		GameManager.character.guild_rank = rank() + 1
	if rank() > before and hud != null:
		hud.show_area("Guild rank: %s" % title(), "+%d%% health, mana, attack and defence%s" % [roundi(RANKS[rank()][2] * 100), "  ·  contracts pay %d%% more" % roundi(PAY * (rank() - 1) * 100) if rank() > 1 else ""], "valedorn", "kingdom/" + BADGES[rank()])


static func _passed(to: int) -> bool:
	return not TRIALS.has(to) or int(GameManager.character.get("guild_trial", 0)) >= to


## What stands on the first page of the board.
static func words() -> String:
	var now := "Your rank in the guild: %s, with %d points." % [title(), points()]
	if next() == 0:
		return now + " There is no higher one."
	if trial() > 0:
		return now + " The trial for %s hangs on the board." % RANKS[rank() + 1][0]
	return now + " %s takes %d%s." % [RANKS[rank() + 1][0], next(), " and a trial" if TRIALS.has(rank() + 1) else ""]
