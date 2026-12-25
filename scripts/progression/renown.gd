class_name Renown
extends RefCounted
## The hero's name in the city of Valedorn. It grows with every quest done for its people,
## every contract of the guild and every gate defended. Each step brings a gift, better
## prices in the city's shops, and other words from the people in the street.

## The name, the points it takes, how much less the city's shops ask, and the gift.
const NAMES := [
	["Stranger", 0, 0.0, {}],
	["Known", 100, 0.03, {"supreme_health_potion": 5, "supreme_mana_potion": 5}],
	["Trusted", 300, 0.06, {"grand_health_potion": 5, "grand_mana_potion": 5, "lucky_coin": 2}],
	["Friend of the Crown", 600, 0.10, {"royal_health_potion": 5, "royal_mana_potion": 5, "phoenix_feather": 2}],
	["Hero of Valedorn", 900, 0.15, {"royal_health_potion": 10, "royal_mana_potion": 10, "phoenix_feather": 3, "star_shard": 3}],
]
const BADGES := ["rep_1_stranger", "rep_2_known", "rep_3_trusted", "rep_4_friend", "rep_5_hero"]
const GOLD := 1500  # with every gift, times the step
const STORY := 30
const FAVOUR := 15
const CONTRACT := 5


static func points() -> int:
	var sum := int(GameManager.character.get("renown", {}).get("more", 0))
	for id in QuestManager.ids_in_state(QuestManager.State.COMPLETED):
		var def := QuestManager.definition(id)
		if def.has("land") and not def.has("contract"):
			sum += STORY if def.get("category", "") == "Main Story" else FAVOUR
	return sum


static func rank() -> int:
	var has := points()
	var at := 0
	for i in NAMES.size():
		if has >= int(NAMES[i][1]):
			at = i
	return at


static func title() -> String:
	return NAMES[rank()][0]


static func discount() -> float:
	return NAMES[rank()][2]


## Points it takes for the next name, or 0 at the top.
static func next() -> int:
	return int(NAMES[rank() + 1][1]) if rank() + 1 < NAMES.size() else 0


static func _book() -> Dictionary:
	var ch := GameManager.character
	if not ch.has("renown"):
		ch.renown = {"more": 0, "named": 0}
	return ch.renown


static func add(more: int, hud: Node = null) -> void:
	var b := _book()
	b.more = int(b.more) + more
	look(hud)


## Has the name grown? Then the city says thank you.
static func look(hud: Node = null) -> void:
	var b := _book()
	var now := rank()
	if now <= int(b.named):
		return
	var gold := 0
	for i in range(int(b.named) + 1, now + 1):
		for id: String in NAMES[i][3]:
			InventoryManager.add_item(StringName(id), NAMES[i][3][id])
		gold += GOLD * i
	b.named = now
	InventoryManager.add_gold(gold)
	if hud != null:
		hud.show_area("Valedorn calls you: %s" % NAMES[now][0], "A gift from the city is in your bag  ·  +%d gold  ·  the city's shops ask %d%% less" % [gold, roundi(discount() * 100)], "valedorn", "kingdom/" + BADGES[now])
