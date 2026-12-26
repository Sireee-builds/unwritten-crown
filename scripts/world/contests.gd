class_name Contests
extends RefCounted
## The contests of the festivals (data/contests.json): one for each, run by somebody on
## the square while people dance. As often as one likes; gold is paid once a day for the
## best medal of that day. The first gold medal also brings the prize, which stands in the
## collection book and gives a small bonus for good.
## What was won is part of the hero: character.contests[id] = {best, day, today, beaten}.

const DATA := "res://data/contests.json"
const ART := "contests/%s.png"  # in assets/codex
const METALS := ["", "Bronze", "Silver", "Gold"]
const IN_THE_WORLD := {"flower": "res://scripts/world/blossom_hunt.gd", "harvest": "res://scripts/world/straw_king_fight.gd", "lantern": "res://scripts/world/lantern_walk.gd"}


static func all() -> Dictionary:
	return GameData.load_json(DATA).contests


static func spec(id: String) -> Dictionary:
	return all()[id]


static func picture(name: String) -> Texture2D:
	return Art.codex(ART % name)


## The contest this one runs today, "" if none.
static func run_by(world: Node, who: String) -> String:
	var f: Festival = world.festival
	return f.spec.id if f != null and f.is_dancing() and world.contest == null and spec(f.spec.id).host == who else ""


## Why it cannot begin now, or "".
static func closed(world: Node, id: String) -> String:
	var s := spec(id)
	if TimeManager.minute_of_day < int(s.get("from", 0)):
		return s.late
	if id == "harvest" and book(id).get("beaten", "") == this_time(world):
		return "The Straw King is beaten. He rests until the next harvest."
	return ""


## Which festival this is, by the day it began.
static func this_time(world: Node) -> String:
	var from := TimeManager.day
	while from > 1 and Festival.on(world.map_id(), from - 1).get("id", "") == Festival.on(world.map_id(), from).get("id", "") and not Festival.on(world.map_id(), from).is_empty():
		from -= 1
	return "day %d" % from


static func book(id: String) -> Dictionary:
	var won: Dictionary = GameManager.character.get("contests", {})
	return won.get(id, {})


## 0 nothing, 1 bronze, 2 silver, 3 gold.
static func medal(id: String, result: int) -> int:
	return spec(id).marks.filter(func(m: float) -> bool: return result >= int(m)).size()


static func pay(metal: int) -> int:
	return int(GameData.load_json(DATA).gold[metal]) * int(GameManager.character.get("level", 1))


static func has_prize(id: String) -> bool:
	return int(book(id).get("best", 0)) >= 3


## Writes down how it went and pays for it: {medal, gold, prize, before}.
static func settle(id: String, result: int) -> Dictionary:
	var metal := medal(id, result)
	var mine: Dictionary = GameManager.character.get_or_add("contests", {}).get_or_add(id, {})
	var paid := int(mine.get("today", 0)) if int(mine.get("day", 0)) == TimeManager.day else 0
	var before := int(mine.get("best", 0))
	var gold := maxi(0, pay(metal) - pay(paid))
	mine.day = TimeManager.day
	mine.today = maxi(paid, metal)
	mine.best = maxi(before, metal)
	if gold > 0:
		InventoryManager.add_gold(gold)
	var first := metal == 3 and before < 3
	if first:
		AchievementManager.note("own:" + str(spec(id).prize.id))
		Equipment.clamp_vitals()
	return {"medal": metal, "gold": gold, "prize": first, "paid": paid}


## What all prizes won add to a number of the hero ("hp") or to a modifier ("gold_gain").
static func bonus(key: String) -> float:
	var total := 0.0
	for id: String in GameManager.character.get("contests", {}):
		if has_prize(id):
			total += float(spec(id).prize.bonus.get(key, 0.0))
	return total


## Begins one that is played out in the world.
static func begin(world: Node, id: String) -> Contest:
	if world.contest != null:
		world.contest.stop()
	var c: Contest = load(IN_THE_WORLD[id]).new()
	c.id = id
	c.spec = spec(id)
	c.world = world
	world.contest = c
	world.add_child(c)
	return c
