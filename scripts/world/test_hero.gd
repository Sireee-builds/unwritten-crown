class_name TestHero
extends Object
## For trying things out: on the test link (tools/test_link.py) every new hero
## starts at the highest level with every item, and may change between the two paths at will.
## Nothing of this is on in the game itself. On a computer: godot -- --test-hero

const ALREADY := 20  # of every potion, meal and material
const GOLD := 100000

static var _asked := false
static var _on := false


static func on() -> bool:
	if not _asked:
		_asked = true
		_on = "--test-hero" in OS.get_cmdline_user_args()
		if OS.has_feature("web"):
			var page: Variant = JavaScriptBridge.get_interface("testHero")
			_on = page != null and int(page.level) > 0
	return _on


## A new hero, grown up at once.
static func grow() -> void:
	while Progression.level() < Progression.MAX_LEVEL:
		Progression.grant_exp(Progression.exp_to_next(Progression.level()))
	InventoryManager.add_gold(GOLD)
	for id: String in GameData.item_ids():
		match str(GameData.item(id).get("type", "")):
			"key":
				pass  # belongs to a quest, which gives it
			"gear":
				InventoryManager.add_item(StringName(id))
			_:
				InventoryManager.add_item(StringName(id), ALREADY)
	take_path("archmage")
	GameManager.character["map"] = "kingdom" if "--in-kingdom" in OS.get_cmdline_user_args() else "greenfield"
	if GameManager.character.map == "greenfield":
		GameManager.character["position"] = [6480, 2085]  # close to the road to Valedorn


## All skills of a path, the best things to wear for it, and its last look.
static func take_path(path: String) -> void:
	var ch := GameManager.character
	ch.tree = {}
	for key in ["specialization", "signature", "loadout"]:
		ch.erase(key)
	Equipment.shed()
	Progression.choose_specialization(path)
	var order := Progression.nodes().values()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.level) < int(b.level))
	for kinds in [["skill", "passive", "ultimate"], ["skill", "ultimate"], ["skill", "ultimate"], ["skill", "ultimate"], ["stat"], ["stat"], ["stat"]]:  # first all of them, then make them stronger
		for n: Dictionary in order:
			if n.kind in kinds:
				Progression.learn(n.id)
	var own := order.filter(func(n: Dictionary) -> bool: return n.kind == "skill" and n.get("path", "") == path and Progression.knows(n.id))
	ch.loadout = own.slice(-Progression.SLOTS).map(func(n: Dictionary) -> String: return n.id)  # the strongest on the keys
	Progression.choose_signature(ch.loadout[-1])
	var best := {}
	for id: String in GameData.item_ids():
		if Equipment.refusal(id) == "" and InventoryManager.count(StringName(id)) + int(Equipment.item_in(GameData.item(id).slot) == id) > 0:
			var slot: String = GameData.item(id).slot
			if not best.has(slot) or int(GameData.item(id).level) >= int(GameData.item(best[slot]).level):
				best[slot] = id
	for slot in best:
		if Equipment.item_in(slot) != best[slot]:
			Equipment.equip(best[slot])
	ch.look = "sage50" if path == "archmage" else "sovereign50"
	ch.hp = int(Equipment.stat("hp"))
	ch.mp = int(Equipment.stat("mp"))
