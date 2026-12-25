extends Node
## A bot that plays the quests for real: it takes each one from its giver, goes
## to the place, fights what is there with the skills, gear and potions a player
## would have by then, and hands it in. It prints how long each quest took, how
## often it fell and how much extra fighting the next quest's level asked for.
## Run: godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn -- --from=1 --to=9
## The ranges can run side by side; one that starts late begins at that level.

const GIVE_UP := 60 * 60 * 14  # frames for one quest

var world: Node
var p: Player
var clock := 0  # frames played
var falls := 0
var potions := 0
var lowest := 1.0  # the least health of this quest
var notes: Array[String] = []


func _ready() -> void:
	var from := 1
	var to := 30
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			from = int(arg.trim_prefix("--from="))
		if arg.begins_with("--to="):
			to = int(arg.trim_prefix("--to="))
	var stand_in := Node.new()
	get_tree().root.add_child.call_deferred(stand_in)
	await get_tree().process_frame
	get_tree().current_scene = stand_in
	GameManager.reset_state()
	var look := GameData.default_appearance().duplicate()
	look.presentation = "masculine"
	GameManager.character = CharacterFactory.create("Bot", look, "mage", ["brave", "determined"])
	CharacterFactory.grant_starting_kit()
	EventManager.set_flag(&"prologue_intro_seen")
	TaxParty.enabled = false
	TradeWagon.enabled = false
	Visitors.enabled = false
	GateAttack.enabled = false
	Autosave.enabled = false
	for id: String in GameData.quests():  # what lies behind a late start
		var def := QuestManager.definition(StringName(id))
		if int(def.level) < from and not def.has("land"):
			QuestManager._states[StringName(id)] = QuestManager.State.COMPLETED
			InventoryManager.add_gold(int(def.rewards.get("gold", 0)) / 2)
			for o: Dictionary in def.objectives:
				var flag: String = GameData.enemy(o.target).get("flag", "") if o.type == "kill" else ""
				if flag != "":
					EventManager.set_flag(StringName(flag))
	while Progression.level() < from:
		Progression.grant_exp(Progression.exp_to_next(Progression.level()))
	await SceneManager.change_scene(SceneManager.WORLD, 0.01)
	world = get_tree().current_scene
	p = world.player
	p.use_test_input = true
	_prepare()
	while true:
		var open: Array = QuestManager.upcoming().filter(func(q: StringName) -> bool: return not QuestManager.definition(q).has("land") and QuestManager.level_of(q) <= to)
		if open.is_empty():
			break
		var q: StringName = open[0]
		var grind := 0
		var start := clock
		var from_level := Progression.level()
		while not QuestManager.is_available(q):  # too young: fight what gives the most
			if QuestManager.missing(q).begins_with("Finish"):
				open.pop_front()
				if open.is_empty():
					print("STUCK: %s needs %s" % [q, QuestManager.missing(q)])
					get_tree().quit()
					return
				q = open[0]
				continue
			grind += int(await _hunt(func(e: Enemy) -> bool: return not e is Boss and e.level <= Progression.level() + 1, true))
			if clock - start > GIVE_UP:
				break
		if grind > 0:
			print("      grew from level %d to %d on %d creatures in %s" % [from_level, Progression.level(), grind, _time(clock - start)])
		await _play(q)
	print("PLAYTHROUGH DONE %d-%d: level %d, %s, fell %d times, %d gold" % [from, to, Progression.level(), _time(clock), falls, InventoryManager.gold])
	get_tree().quit()


func _time(frames: int) -> String:
	return "%d:%02d" % [frames / 3600, frames / 60 % 60]


func _play(q: StringName) -> void:
	var def := QuestManager.definition(q)
	var start := clock
	var fell := falls
	var drank := potions
	var at_level := Progression.level()
	lowest = 1.0
	var giver := _npc(def.giver)
	for turn in 4:  # "Not now" to anything else they ask first
		await _talk_to(giver)
		if world.hud._dlg_buttons[0][0] == "Accept" and world.hud._dlg_buttons[0][1].get_bound_arguments()[0] != q:
			_press("Not now")
			continue
		break
	if not _press("Accept") or QuestManager.state(q) != QuestManager.State.ACTIVE:
		print("PROBLEM: %s does not offer %s" % [def.giver, def.name])
		world.hud.close_dialogue()
		QuestManager.start(q)
	await _step(3)
	var late := 60 * 60 * 3
	while not QuestManager.is_ready(q) and clock - start < GIVE_UP:
		if clock - start > late:
			late += 60 * 60 * 3
			print("      %s after %s: %s, fell %d times" % [def.name, _time(clock - start), QuestManager.progress(q), falls - fell])
		for i in def.objectives.size():
			if not QuestManager.is_met(q, i):
				await _work(def.objectives[i], def)
				break
	if not QuestManager.is_ready(q):
		print("PROBLEM: %s (level %d) not finished: %s, fell %d times" % [def.name, def.level, QuestManager.progress(q), falls - fell])
		for o: Dictionary in def.objectives:
			QuestManager.record(o.type, o.target, int(o.count))
	await _talk_to(giver)
	if not _press("Hand in quest"):
		print("PROBLEM: %s does not take %s" % [def.giver, def.name])
		world.hud.close_dialogue()
		QuestManager.turn_in(q)
	world.hud.close_dialogue()
	await _step(3)
	print("%-28s quest level %2d  hero %2d -> %2d  %6s  fell %d  potions %d  least health %3d%%  gold %d" % [def.name, def.level, at_level, Progression.level(), _time(clock - start), falls - fell, potions - drank, lowest * 100, InventoryManager.gold])
	_prepare()


func _npc(id: String) -> Npc:
	return get_tree().get_nodes_in_group("npcs").filter(func(n: Npc) -> bool: return n.npc_id == id)[0]


func _talk_to(n: Npc) -> void:
	if VillageGates.night(TimeManager.minute_of_day):
		TimeManager.sleep()
	await _step(4)
	p.position = Vector2(1702, 2060)
	world.hud.open_npc(n)
	while world.hud._dlg_pages.size() > 0:
		world.hud._next_page()


## Presses the button with this word on the last page.
func _press(word: String) -> bool:
	for b: Array in world.hud._dlg_buttons:
		if b[0] == word:
			b[1].call()
			return true
	return false


func _work(o: Dictionary, def: Dictionary) -> void:
	if o.get("night", false) and not VillageGates.night(TimeManager.minute_of_day):
		TimeManager.advance(19 * 60 - TimeManager.minute_of_day)
		await _step(4)
	match str(o.type):
		"kill":
			if o.target == "tax_collectors":
				if world.collectors.step != TaxParty.Step.FIGHTING:
					if TimeManager.minute_of_day > 14 * 60:
						TimeManager.sleep()
					world.collectors.arrive()
					for i in 3:
						world.collectors.men[i].position = Vector2(1702 + i * 40, 1900)
					p.position = Vector2(1702, 2060)
					world.collectors.answer(false)
				await _hunt(func(e: Enemy) -> bool: return e is Soldier)
			else:
				await _hunt(func(e: Enemy) -> bool: return e.id == o.target or e.tag == o.target)
		"gather":
			var spots := get_tree().get_nodes_in_group("gather").filter(func(g: GatherNode) -> bool: return g.available and g.item_id() == o.target)
			if spots.is_empty():
				await _hunt(func(e: Enemy) -> bool: return not e is Boss and e.data.get("loot", []).any(func(l: Dictionary) -> bool: return l.item == o.target))
				return
			p.position = spots[0].position + Vector2(0, 14)
			await _step(40)
			spots[0].interact(world)
		"visit":
			for a: Dictionary in world.map.areas:
				if a.name == o.target:
					for i in 200:
						var at := Vector2(randf_range(a.rect[0], a.rect[0] + a.rect[2]), randf_range(a.rect[1], a.rect[1] + a.rect[3]))
						if world.is_walkable(at) and world.area_at(at) == a.name:
							p.position = at
							break
			await _step(40)
		"talk":
			await _talk_to(_npc(o.target))
			world.hud.close_dialogue()
		"find", "pick":
			for s in get_tree().get_nodes_in_group("interactable"):
				if s is QuestWorld.QuestSpot and s.goal == o:
					p.position = s.position + Vector2(0, 16)
					await _step(40)
					s.interact(world)
					world.hud.close_dialogue()
					break
			await _step(5)


## Fights one creature that fits, the nearest or the most rewarding. True if it fell.
func _hunt(fits: Callable, best := false) -> bool:
	var foe: Enemy = null
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and fits.call(e) and (foe == null or (e.level > foe.level if best else e.position.distance_to(p.position) < foe.position.distance_to(p.position))):
			foe = e
	if foe == null:
		await _step(60)
		return false
	if foe.position.distance_to(p.position) > 260.0:
		p.position = _near(foe.position)
		await _step(int(8 * 60 * 0.5))  # about what the walk takes, in the middle of things
	var began := clock
	while is_instance_valid(foe) and foe.is_alive() and p.is_alive() and clock - began < 60 * 180:
		_fight(foe)
		await _step(1)
		if clock - began == 60 * 45:
			print("      45 seconds on %s: state %d, %d of %d health, at %s (home %s), hero at %s, free line %s" % [foe.data.name, foe.state, foe.hp, foe.max_hp, foe.position.round(), foe.home.round(), p.position.round(), world._clear_between(p.position, foe.position)])
	p.test_input = Vector2.ZERO
	if not p.is_alive():
		falls += 1
		await _step(60 * 4)
		_prepare()
		return false
	if clock - began >= 60 * 180:
		print("PROBLEM: three minutes on %s (level %d, %d of %d left) at %s, hero at %s" % [foe.data.name, foe.level, foe.hp, foe.max_hp, foe.position, p.position])
		p.position = _near(foe.position)
	var done := not is_instance_valid(foe) or not foe.is_alive()
	while p.is_alive() and p.hp() < p.max_hp() * 0.6 and not _threat(240.0):  # a breather
		await _step(60)
	return done


func _near(at: Vector2) -> Vector2:
	for i in 60:
		var spot := at + Vector2.from_angle(randf() * TAU) * 190.0
		if world.is_walkable(spot) and world._clear_between(spot, at):
			return spot
	return at + Vector2(0, 40)


func _threat(reach: float) -> Enemy:
	var near: Enemy = null
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.position.distance_to(p.position) < reach and (near == null or e.position.distance_to(p.position) < near.position.distance_to(p.position)):
			near = e
	return near


func _fight(foe: Enemy) -> void:
	lowest = minf(lowest, float(p.hp()) / p.max_hp())
	var close := _threat(150.0)
	var target := close if close != null else foe
	var to := target.position + Vector2(0, -12) - (p.position + Player.CHEST)
	var gap := target.position.distance_to(p.position)
	var dir := to.normalized()
	p.test_input = dir if gap > 150.0 else -dir.rotated(0.5) if gap < 85.0 else dir.orthogonal() * (1.0 if clock / 90 % 2 == 0 else -1.0)
	if not world.is_walkable(p.position + p.test_input * 20.0):
		p.test_input = p.test_input.rotated(1.4)
	if p.hp() < p.max_hp() * 0.4 and clock % 40 == 0:
		if p.drink_potion():
			potions += 1
	# an ordinary player sees two blows out of three coming
	if target.state == Enemy.State.ATTACK and gap < 90.0 and target._state_time < 0.03 and randf() < 0.65:
		p.dodge(dir.orthogonal())
	if gap < 230.0:
		for i in [4, 0, 1, 2, 3]:
			var a := p.ability(i)
			if a.is_empty() or a.id == "blink" or (a.id == "mana_shield" and gap > 100.0):
				continue
			if clock % 12 == 0 and p.use_ability(i, dir):
				return
		p.basic_attack(dir)


## Spends points and gold the way most would.
func _prepare() -> void:
	if Progression.can_specialize():
		Progression.choose_specialization(Progression.specialization_choices()[0].id)
	for kind in ["ultimate", "skill", "passive"]:
		for n: Dictionary in Progression.nodes().values():
			if n.kind == kind and Progression.tree_rank(n.id) == 0:
				Progression.learn(n.id)
	for round in 60:
		var learned := false
		for id: String in ["attack_1", "health_1", "vitality_1", "firebolt", "attack_2", "defense_1", "ice_shard", "health_2", "attack_3"] + Progression.nodes().keys():
			if Progression.points() > 0 and Progression.learn(id):
				learned = true
				break
		if not learned:
			break
	for kind in ["smith", "shop"]:
		for id: String in Shop.stock(kind):
			var item := GameData.item(id)
			if str(item.get("type", "")) != "gear" or Equipment.refusal(id) != "" or InventoryManager.gold < Shop.buy_price(id):
				continue
			var old := GameData.item(Equipment.item_in(item.slot))
			if int(item.get("price", 0)) > int(old.get("price", 0)):
				Shop.buy(id)
				Equipment.equip(id)
	var flask := "health_potion" if Progression.level() >= 8 else "minor_health_potion"
	while InventoryManager.count(StringName(flask)) < 6 and InventoryManager.gold >= Shop.buy_price(flask) + 20:
		Shop.buy(flask)
	p._set_hp(p.max_hp())
	p._set_mp(p.max_mp())


func _step(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame
		clock += 1
