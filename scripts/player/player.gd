class_name Player
extends CharacterBody2D
## The player in the world: eight-way movement with acceleration and
## friction, a dodge roll with invulnerability, the class's basic attack, the
## four skills chosen in the tree (Q, R, F, V) and the ultimate (G). Skills from
## level 15 up are in skill_moves.gd. Stats live in GameManager.character.

signal hp_changed(hp: int, max_hp: int)
signal mp_changed(mp: int, max_mp: int)
signal died
signal ability_used(index: int)

enum State { NORMAL, DODGE, DASH, DEAD, LEAP }

const TOUCH_REACH := 220.0  # how far aimed skills and the finger controls look
const MOVES := ["blink"]  # skills that carry the hero
const ROOTED := ["ultimate"]  # movements that keep the hero where they stand
const BASE_SPEED := 88.0
const ATTACK_WALK := 0.35  # how much of that is left while swinging
const CAST_WALK := 0.6  # a mage casts on the move
const ACCEL := 1100.0
const FRICTION := 1400.0
const DODGE_SPEED := 190.0
const DODGE_TIME := 0.46
const DODGE_COOLDOWN := 1.0
const DASH_SPEED := 297.0
const DASH_TIME := 0.32
const HURT_INVULN := 0.45
const BASIC := {
	"warrior": {"kind": "melee", "radius": 40.0, "arc": 130.0, "cooldown": 0.8, "power": 1.67},
	"paladin": {"kind": "melee", "radius": 40.0, "arc": 120.0, "cooldown": 0.9, "power": 1.73},
	"assassin": {"kind": "melee", "radius": 33.0, "arc": 110.0, "cooldown": 0.6, "power": 2.00},
	"archer": {"kind": "arrow", "cooldown": 0.9, "power": 1.80},
	"mage": {"kind": "bolt", "cooldown": 0.9, "power": 1.61},
}
## Body height: attacks and projectiles start at the chest, not the feet.
const CHEST := Vector2(0, -18)
const ULTIMATE := 4
## The light in the mage's hands before each spell.
const CAST_TINT := {
	"basic": Color(0.7, 0.88, 1.0), "firebolt": Color(1.0, 0.68, 0.3), "meteor": Color(1.0, 0.55, 0.25), "raise_skeleton": Color(0.78, 0.45, 1.0), "wall_of_fire": Color(1.0, 0.55, 0.25),
	"ice_shard": Color(0.65, 0.97, 1.0), "frozen_ring": Color(0.65, 0.97, 1.0), "mana_shield": Color(0.55, 0.75, 1.0), "arcane_surge": Color(0.8, 0.65, 1.0),
	"chain_lightning": Color(0.6, 0.8, 1.0), "arcane_beam": Color(0.7, 0.85, 1.0), "starfall": Color(1.0, 0.9, 0.6),
	"life_drain": Color(1.0, 0.4, 0.45), "bone_spear": Color(0.8, 0.5, 1.0), "curse_of_decay": Color(0.6, 1.0, 0.55), "corpse_explosion": Color(0.78, 0.45, 1.0),
	"wraith_form": Color(0.6, 1.0, 0.65), "army_of_the_dead": Color(0.6, 1.0, 0.65),
}

var world: Node  # the Greenfield scene, for spawning effects
var controls_enabled := true
## Tests steer the player through these instead of the keyboard.
var test_input := Vector2.ZERO
var use_test_input := false
var auto_way := Vector2.ZERO  # where the walk to a quest leads (quest_guide.gd)

var state := State.NORMAL
var aim := Vector2.DOWN
var _heading := Vector2.DOWN  # the way they last walked
var _finger := Vector2.ZERO  # how far a skill's button is pulled to aim it
var rig: CharacterRig
var buffs: Dictionary = {}  # name -> seconds left
var cooldowns: Dictionary = {}  # ability id or "basic" or "dodge" -> seconds left

var _state_time := 0.0
var _dodge_dir := Vector2.ZERO
var _invuln := 0.0
var _since_hurt := 99.0
var _regen_acc := 0.0
var _step_time := 0.0
var _guaranteed_crit := 0.0
var element := ""  # of the last spell, for the Astral Sage
var mark := {}  # Death Mark: {enemy, damage, left}
var _still := 0.0  # seconds spent standing still
var _leap := {}  # {from, to, time, height, then}
var _double: CharacterRig
var _dash_hit: Array = []
var _dash_mult := 0.0
var _heal_left := 0.0
var _heal_rate := 0.0
var _aura: Sprite2D
var _ward: SkillFx  # the wall of light while Shield Guard holds
var _bubble: SkillFx  # the clear bubble of Mana Shield
var _book: SpellBook
var _look_auras: Array[LookAura] = []
var _rng := RandomNumberGenerator.new()
## Damage and healing factor of the ability being used (its rank and mastery).
var _power := 1.0
var _shake_owner: Node
## A sample to try on the painted hero: another class's weapon and basic attack
## (key T). It is not saved.
var trial_class := ""
var _trail_drawn := false  # the painted attack has its own slash trail

const POTIONS := ["minor_health_potion", "health_potion", "greater_health_potion", "supreme_health_potion"]
const FIRE_SKILLS := ["firebolt", "meteor", "wall_of_fire", "starfall"]
const FREE_CAST := 5  # with the right book every fifth skill costs nothing
# What the traits of the gear keep count of (see "modifiers" in data/items/items.json).
var _casts := 0
var _strikes := 0
var _paid := 0  # MP the spell on its way cost
var _mp_part := 0.0
var _hp_part := 0.0
var _shell := 0.0  # damage the dawn shield still takes
var _meal := {}  # {hp, mp, left}: what the last meal still gives each second


func _ready() -> void:
	collision_layer = Combat.LAYER_PLAYER
	collision_mask = Combat.LAYER_WORLD | Combat.LAYER_WATER
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	shape.shape = circle
	shape.position = Vector2(0, -4)
	add_child(shape)
	add_child(Fx.shadow(0.75))
	rig = CharacterRig.new()
	add_child(rig)
	var ch := GameManager.character
	refresh_gear()
	_aura = Sprite2D.new()
	_aura.texture = load("res://assets/fx/ring_gold.png")
	_aura.scale = Vector2(0.62, 0.32) / Hd.PX
	_aura.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_aura.position = Vector2(0, -2)
	_aura.visible = false
	_aura.show_behind_parent = true
	add_child(_aura)
	_book = SpellBook.new()
	add_child(_book)
	add_to_group("player")


## Redraws the character with what they are wearing.
func refresh_gear() -> void:
	GreatFx.warm()
	Looks.dress(rig, {}, trial_class)
	if _look_auras.is_empty():
		_look_auras = LookAura.surround(self)
	for a in _look_auras:
		a.wear(str(Looks.current().id))


## Puts the next class's weapon in the painted hero's hand.
func try_next_weapon() -> String:
	if not rig.is_hero() or rig.is_caster() or state != State.NORMAL:
		return ""
	var all := Looks.WEAPONS.keys()
	var next: String = all[(all.find(trial_class if trial_class != "" else class_id()) + 1) % all.size()]
	trial_class = "" if next == class_id() else next
	cooldowns.erase("basic")
	refresh_gear()
	return next


# --- stats -------------------------------------------------------------------
func ch() -> Dictionary:
	return GameManager.character


func attrs() -> Dictionary:
	return ch().get("attributes", {})


func class_id() -> String:
	return str(ch().get("class", "warrior"))


func hp() -> int:
	return int(ch().get("hp", 1))


func max_hp() -> int:
	return int(Equipment.stat("hp"))


func mp() -> int:
	return int(ch().get("mp", 0))


func max_mp() -> int:
	return int(Equipment.stat("mp"))


func is_alive() -> bool:
	return state != State.DEAD


func is_invulnerable() -> bool:
	return _invuln > 0.0 or state == State.DODGE or buffs.has("wraith_form")


func speed() -> float:
	return BASE_SPEED * float(ch().get("move_speed", 1.0)) \
		* (1.0 + 0.004 * Equipment.bonus("agility") + Progression.modifier("speed_bonus") + (WraithForm.FASTER if buffs.has("wraith_form") else 0.0))


## "m" or "f": which recorded voice this character speaks with.
func voice() -> String:
	return "m" if ch().get("appearance", {}).get("presentation", "") == "masculine" else "f"


func say(line: String, kind := "ability") -> bool:
	return AudioManager.play_voice(voice(), line, kind)


## Attack shouts are occasional, so they stay a pleasure to hear.
func _shout() -> void:
	if cooldown_left("_shout") <= 0.0 and randf() < 0.55:
		if say("attack", "attack"):
			cooldowns["_shout"] = 1.4


## The skill on Q, R, F and V (0-3) or the ultimate (4). Empty if there is none.
func ability(index: int) -> Dictionary:
	if index == ULTIMATE:
		var u := Progression.ultimate()
		return u if Progression.knows(str(u.get("id", ""))) else {}
	var slots := Progression.loadout()
	return Progression.node(slots[index]) if index >= 0 and index < slots.size() else {}


## MP a skill costs right now.
func cost_of(a: Dictionary) -> int:
	if Progression.modifier("free_cast") > 0.0 and _casts % FREE_CAST == FREE_CAST - 1:
		return 0
	return int(int(a.get("cost", 0)) * (1.0 - minf(0.5, Progression.modifier("mana_cost")))) / (2 if buffs.has("arcane_surge") else 1)


## The light of the basic attack: pale blue, or violet for a Necromancer.
func _light() -> Color:
	return Color(0.82, 0.5, 1.0) if Equipment.path() == "necromancer" else CAST_TINT.basic


## Damage and healing factor of a skill: its rank and mastery, and the gear.
func _might(id: String) -> float:
	return Progression.ability_power(id) * (1.0 + Progression.modifier("skill_damage") + (Progression.modifier("fire_damage") if id in FIRE_SKILLS else 0.0))


func heal(amount: float) -> void:
	_set_hp(hp() + int(round(amount * _healing())))


## Lasting Faith makes every kind of healing better.
func _healing() -> float:
	return 1.25 if Progression.knows("lasting_faith") else 1.0


## Jumps (or slides, with no height) to a spot, then does something.
func leap(to: Vector2, seconds: float, height: float, then := Callable()) -> void:
	_leap = {"from": global_position, "to": to, "time": seconds, "height": height, "then": then}
	state = State.LEAP
	_state_time = 0.0


## Shadow Double: a dark twin at the hero's shoulder.
func show_double() -> void:
	if _double != null:
		return
	_double = CharacterRig.new()
	Looks.dress(_double)
	_double.modulate = Color(0.35, 0.25, 0.6, 0.7)
	_double.show_behind_parent = true
	add_child(_double)


func cooldown_left(key: String) -> float:
	return float(cooldowns.get(key, 0.0))


func _set_hp(v: int) -> void:
	ch().hp = clampi(v, 0, max_hp())
	hp_changed.emit(hp(), max_hp())


func _set_mp(v: int) -> void:
	ch().mp = clampi(v, 0, max_mp())
	mp_changed.emit(mp(), max_mp())


# --- frame -------------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_tick(delta)
	if state == State.DEAD:
		velocity = Vector2.ZERO
		return
	var input := _move_input()
	match state:
		State.NORMAL:
			if rig.skill_shown() in ROOTED and rig.is_busy():
				input = Vector2.ZERO
			var target := input * speed() * (1.0 if not rig.is_attacking() else CAST_WALK if rig.is_caster() else ATTACK_WALK)
			var rate := ACCEL if input != Vector2.ZERO else FRICTION
			velocity = velocity.move_toward(target, rate * delta)
		State.DODGE:
			velocity = _dodge_dir * DODGE_SPEED * (1.0 - _state_time / DODGE_TIME * 0.5)
			if _state_time >= DODGE_TIME:
				state = State.NORMAL
				velocity = _dodge_dir * speed()
		State.DASH:
			velocity = _dodge_dir * DASH_SPEED
			_dash_strike()
			if _state_time >= DASH_TIME:
				state = State.NORMAL
				velocity = _dodge_dir * speed() * 0.5
		State.LEAP:
			velocity = Vector2.ZERO
			var t := clampf(_state_time / float(_leap.time), 0.0, 1.0)
			global_position = _leap.from.lerp(_leap.to, t)
			rig.position.y = -sin(t * PI) * float(_leap.height)
			if t >= 1.0:
				rig.position.y = 0.0
				state = State.NORMAL
				if _leap.then.is_valid():
					_leap.then.call()
	move_and_slide()
	var moving := velocity.length() > 12.0
	if moving:
		_heading = velocity.normalized()
	_still = 0.0 if moving else _still + delta
	rig.moving = moving
	rig.walk_speed_scale = clampf(velocity.length() / BASE_SPEED, 0.6, 2.0)
	if moving and _since_attack() > 0.25:
		rig.face(velocity)
	if moving and state == State.NORMAL:
		_step_time += delta
		if _step_time > 0.38:
			_step_time = 0.0
			AudioManager.play_sfx(&"footstep", 0.15)


func _since_attack() -> float:
	return 0.5 - cooldown_left("_facing_lock")


func _move_input() -> Vector2:
	if not use_test_input and not controls_enabled:
		return Vector2.ZERO
	var own := own_input()
	return own if own != Vector2.ZERO else auto_way


## What the player asks for with keys or thumb, without the walk to a quest.
func own_input() -> Vector2:
	if use_test_input:
		return test_input.limit_length(1.0)
	if InputManager.stick != Vector2.ZERO:
		return InputManager.stick
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _tick(delta: float) -> void:
	_state_time += delta
	_invuln = maxf(0.0, _invuln - delta)
	_since_hurt += delta
	_guaranteed_crit = maxf(0.0, _guaranteed_crit - delta)
	for k in cooldowns.keys():
		cooldowns[k] = maxf(0.0, cooldowns[k] - delta)
	for k in buffs.keys():
		buffs[k] -= delta
		if buffs[k] <= 0.0:
			buffs.erase(k)
	_tick_mark(delta)
	if _double != null:
		if buffs.has("shadow_double"):
			_double.moving = rig.moving
			_double.face(aim)
			_double.position = Vector2(-aim.x * 14.0 - 6.0, -aim.y * 8.0 - 2.0)
		else:
			_double.queue_free()
			_double = null
	if _ward != null and is_instance_valid(_ward):
		if not buffs.has("shield_guard") or state == State.DEAD:
			_ward.finish()
		elif velocity.length() > 12.0 and _since_attack() > 0.25:
			aim = velocity.normalized()  # the guard goes ahead of them
		_ward.turn(aim)
	if _bubble != null and is_instance_valid(_bubble) and (not (buffs.has("mana_shield") or buffs.has("dawn")) or state == State.DEAD):
		_bubble.finish()
	_aura.visible = buffs.keys().any(func(b: String) -> bool: return not b in ["hidden", "vanished", "mana_shield", "dawn", "arcane_surge", "wraith_form"])
	if buffs.has("elements") or buffs.has("shadow_double"):
		_aura.texture = load("res://assets/fx/ring_arcane.png")
	elif not buffs.is_empty():
		_aura.texture = load("res://assets/fx/ring_gold.png")
	rig.modulate.a = 0.0 if buffs.has("vanished") or buffs.has("wraith_form") else 0.35 if buffs.has("hidden") else 0.55 if (state == State.DODGE and not rig.is_rolling()) or (_invuln > 0.0 and int(_invuln * 20) % 2 == 0) else 1.0
	if state == State.DEAD:
		return
	_regen_acc += delta
	if _regen_acc >= 1.0:
		_regen_acc -= 1.0
		var mp_regen := 3 if class_id() == "mage" else 2
		if mp() < max_mp():
			_mp_part += mp_regen * (1.0 + Progression.modifier("mana_regen"))
			_set_mp(mp() + int(_mp_part))
			_mp_part = fmod(_mp_part, 1.0)
		if hp() < max_hp():
			_hp_part += max_hp() * Progression.modifier("regen_fight")
			if _since_hurt > 6.0:
				_hp_part += maxf(1.0, max_hp() / 60) + max_hp() * Progression.modifier("regen")
			if _hp_part >= 1.0:
				_set_hp(hp() + int(_hp_part))
				_hp_part = fmod(_hp_part, 1.0)
		_tick_meal()
	_tick_brews(delta)
	if _heal_left > 0.0:
		var amount := _heal_rate * _healing() * delta
		_heal_left -= delta
		ch().hp = minf(float(max_hp()), float(ch().hp) + amount)
		hp_changed.emit(hp(), max_hp())


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or state == State.DEAD:
		return
	if InputManager.touch and event is InputEventMouse:
		return  # a finger on the ground is no click: the buttons do it all
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		var trying := try_next_weapon()
		if trying != "" and world != null and world.get("hud") != null:
			world.hud.toast("Trying the %s's weapon" % str(GameData.get_class_data(trying).get("name", trying)))
	elif event.is_action_pressed("attack"):
		basic_attack(_mouse_aim())
	elif event.is_action_pressed("dodge"):
		dodge(_move_input() if _move_input() != Vector2.ZERO else aim)
	elif event.is_action_pressed("skill_1"):
		use_ability(0, _mouse_aim())
	elif event.is_action_pressed("skill_2"):
		use_ability(1, _mouse_aim())
	elif event.is_action_pressed("skill_3"):
		use_ability(2, _mouse_aim())
	elif event.is_action_pressed("skill_4"):
		use_ability(3, _mouse_aim())
	elif event.is_action_pressed("skill_5"):
		use_ability(ULTIMATE, _mouse_aim())
	elif event.is_action_pressed("quick_heal"):
		drink_potion()


func _mouse_aim() -> Vector2:
	var d := _pointer() - (global_position + CHEST)
	return d.normalized() if d.length() > 2.0 else aim


## The spot being aimed at. Fingers have no mouse pointer: there it is where the
## skill's button is pulled to, or else the best foe, or else straight ahead.
func _pointer() -> Vector2:
	if not InputManager.touch:
		return get_global_mouse_position()
	if _finger != Vector2.ZERO:
		return global_position + CHEST + _finger * TOUCH_REACH
	var foe := _foe_ahead()
	return foe.global_position + Vector2(0, -10) if foe != null else global_position + CHEST + _heading * 90.0


## The nearest foe in reach; one the hero walks towards counts as nearer.
func _foe_ahead() -> Node2D:
	var best: Node2D = null
	var least := INF
	for e: Node2D in get_tree().get_nodes_in_group("enemies"):
		var way := e.global_position - global_position
		var far := way.length()
		if not e.is_alive() or far > TOUCH_REACH + e.radius:
			continue
		far *= 1.25 - 0.5 * way.normalized().dot(_heading)
		if far < least:
			least = far
			best = e
	return best


## From the on-screen buttons. `pull` aims by hand: 1 long is as far as it goes.
func touch_attack() -> bool:
	if not controls_enabled or state == State.DEAD:
		return false
	_finger = Vector2.ZERO
	return basic_attack(_mouse_aim())


func touch_skill(index: int, pull := Vector2.ZERO) -> bool:
	if not controls_enabled or state == State.DEAD:
		return false
	_finger = pull
	var id := str(ability(index).get("id", ""))
	var away := id in MOVES and pull == Vector2.ZERO  # to get out, not into a foe's arms
	return use_ability(index, _way_ahead() if away else _mouse_aim())


func touch_dodge() -> void:
	if controls_enabled and state != State.DEAD:
		dodge(_way_ahead())


func _way_ahead() -> Vector2:
	var way := _move_input()
	return way.normalized() if way != Vector2.ZERO else _heading


func _face_attack(dir: Vector2) -> void:
	aim = dir.normalized()
	rig.face(aim)
	cooldowns["_facing_lock"] = 0.5


# --- moves -------------------------------------------------------------------
## The roll itself, for the dodge and the skills that move the same way.
func roll(dir: Vector2) -> void:
	_dodge_dir = dir.normalized()
	state = State.DODGE
	_state_time = 0.0
	rig.face(_dodge_dir)
	rig.dodge(DODGE_TIME)


func dodge(dir: Vector2) -> bool:
	if state != State.NORMAL or cooldown_left("dodge") > 0.0:
		return false
	roll(dir if dir != Vector2.ZERO else aim)
	cooldowns["dodge"] = DODGE_COOLDOWN
	if Progression.modifier("dodge_fire") > 0.0:
		for i in 3:
			SkillMoves.later(self, 0.02 + 0.15 * i, _leave_fire)
	AudioManager.play_sfx(&"dodge", 0.1)
	if randf() < 0.35:
		say("dodge", "dodge")
	_fx("puff", global_position, 0, 1.0)
	return true


## The Necromancer reads every spell from the book.
func _open_book() -> void:
	if rig.is_caster() and Equipment.path() == "necromancer":
		_book.open()


func basic_attack(dir: Vector2) -> bool:
	if state != State.NORMAL or cooldown_left("basic") > 0.0 or rig.is_busy():
		return false
	_open_book()
	var spec: Dictionary = BASIC.get(trial_class if trial_class != "" else class_id(), BASIC.warrior)
	cooldowns["basic"] = float(spec.cooldown) * (1.0 - minf(0.5, Progression.modifier("haste")))
	_face_attack(dir)
	_shout()
	var wait := rig.attack(float(cooldowns.basic) * 0.95)
	if rig.is_caster():
		SkillFx.casting(self, rig, _light())
	if wait > 0.0:
		get_tree().create_timer(wait, false).timeout.connect(_strike.bind(spec))
	else:
		_strike(spec)
	return true


## The moment a basic attack lands, or leaves the bow or staff.
func _strike(spec: Dictionary) -> void:
	if not is_inside_tree() or state == State.DEAD:
		return
	if rig.is_hero() and not rig.is_attacking():
		return  # a dodge broke off the attack
	_trail_drawn = rig.is_hero()
	match spec.kind:
		"melee":
			melee(spec.radius, spec.arc, spec.power)
		"arrow":
			shoot("arrow", aim, spec.power)
			AudioManager.play_sfx(&"bow", 0.1)
		"bolt":
			_strikes += 1
			var every := int(Progression.modifier("triple_bolt"))
			for turn in ([-0.2, 0.0, 0.2] if every > 0 and _strikes % every == 0 else [0.0]):
				var kind := PathMoves.ball(rig.is_caster())
				var ball := shoot(kind, aim.rotated(turn), spec.power, {"basic": true})
				if kind in ["star", "skull"]:
					PathMoves.bursts(self, ball, kind)
				elif Equipment.path() == "necromancer":
					ball._sprite.modulate = _light()
			AudioManager.play_sfx(&"cast", 0.1)
	_trail_drawn = false


## Uses the skill on Q/R/F/V (index 0-3) or the ultimate (4). Returns false if on cooldown or short of MP.
func use_ability(index: int, dir: Vector2) -> bool:
	var a := ability(index)
	if a.is_empty() or state != State.NORMAL or rig.is_busy():
		return false
	if cooldown_left(a.id) > 0.0 or mp() < cost_of(a):
		return false
	if a.id == "corpse_explosion" and PathMoves.bodies(self).is_empty():
		if cooldown_left("_no_bodies") <= 0.0 and world != null and world.get("hud") != null:
			cooldowns["_no_bodies"] = 2.5
			world.hud.toast("No fallen enemy nearby")
		return false
	_open_book()
	_paid = cost_of(a)
	_set_mp(mp() - _paid)
	_casts += 1
	cooldowns[a.id] = Progression.ability_cooldown(a)
	if a.id == "blink":
		cooldowns.blink *= 1.0 - Progression.modifier("blink_haste")
		if Progression.modifier("blink_twice") > 0.0 and cooldown_left("_blinked") <= 0.0:
			cooldowns["_blinked"] = cooldowns.blink
			cooldowns.blink = 0.25
	_face_attack(dir)
	var wait := 0.0  # until the blow lands
	if rig.has_skill(a.id):
		wait = rig.skill(a.id)
		if rig.is_caster():
			SkillFx.casting(self, rig, CAST_TINT.get(a.id, CAST_TINT.basic))
	elif a.id != "blink":
		rig.attack(0.65, true)
	PathMoves.mix(self, a.id)
	_power = _might(a.id)
	Progression.record_use(a.id)
	# skills learned later share the "Take this!" shout
	say(a.id if a.get("starting", false) else "attack3")
	if rig.is_caster() and wait > 0.0:
		_power = 1.0
		SkillMoves.later(self, wait, _release.bind(a, rig.skill_shown()))
	else:
		_unleash(a, wait)
		_power = 1.0
	ability_used.emit(index)
	return true


## The spell leaves the mage's hands. A dodge that broke it off gives the MP back.
func _release(a: Dictionary, movement: String) -> void:
	if rig.skill_shown() != movement:
		_set_mp(mini(max_mp(), mp() + _paid))
		_casts -= 1
		cooldowns.erase(a.id)
		return
	_power = _might(a.id)
	_unleash(a, 0.0)
	_power = 1.0


## What a skill does. `wait` is the time until its blow lands.
func _unleash(a: Dictionary, wait: float) -> void:
	if Progression.is_awake(a.id):
		SkillFx.awakened(self, CAST_TINT.get(a.id, CAST_TINT.basic))
	match String(a.id):
		"heavy_strike":
			if wait > 0.0:
				SkillFx.charge(self, rig.raised_sword())
			SkillMoves.later(self, wait, _heavy_blow.bind(_power))
		"shield_guard":
			_buff("shield_guard", 3.0)
			if _ward != null and is_instance_valid(_ward):
				_ward.queue_free()
			_ward = SkillFx.ward(self, aim, 3.0)
		"combat_rush":
			_dash(aim, 1.2)
			SkillFx.rush(self, rig, aim, DASH_TIME)
		"quick_shot":
			shoot("arrow", aim, 0.8)
			get_tree().create_timer(0.12).timeout.connect(_second_arrow)
			AudioManager.play_sfx(&"bow")
		"piercing_arrow":
			var p := shoot("arrow", aim, 1.5)
			p.pierce = true
			p.speed = 560.0
			p.max_range = 460.0
			AudioManager.play_sfx(&"bow")
		"evasive_step":
			roll(-aim)
			_guaranteed_crit = 2.0
			AudioManager.play_sfx(&"dodge")
		"firebolt":
			var f := shoot("fire", aim, 1.6, {"burn": 3})
			f.radius = 9.0
			f.pierce = Progression.is_awake("firebolt")
			AudioManager.play_sfx(&"fire")
		"ice_shard":
			_ice_burst()
		"mana_shield":
			var holds := 8.0 if Progression.is_awake("mana_shield") else 5.0
			_buff("mana_shield", holds)
			if _bubble != null and is_instance_valid(_bubble):
				_bubble.queue_free()
			_bubble = SkillFx.bubble(self, holds)
		"shadow_strike":
			_shadow_strike()
		"quickstep":
			var d := _move_input()
			roll(d if d != Vector2.ZERO else aim)
			_invuln = DODGE_TIME + 0.1
			AudioManager.play_sfx(&"dodge")
			_fx("puff", global_position, 0, 1.2)
		"backstab":
			melee(34.0, 90.0, 1.25, {"backstab": true}, 0.9)
		"holy_strike":
			melee(48.0, 140.0, 1.4, {"knockback": 60.0, "holy": true}, 1.2, Color(1.0, 0.85, 0.5))
		"minor_heal":
			_heal_left = 3.0
			_heal_rate = max_hp() * 0.25 * _power / 3.0
			Fx.ring(_fx_parent(), global_position, true, 2.0, 0.6)
			AudioManager.play_sfx(&"heal")
		"divine_guard":
			_buff("divine_guard", 6.0)
		"whirlwind":
			_around(58.0, 1.6, {"knockback": 150.0, "stun": 0.5}, Color.WHITE)
		"arrow_rain":
			_strike_at(_target_point(), 70.0, 1.4, {"stun": 0.6}, "spark", Color(0.95, 0.9, 0.75), 6)
			AudioManager.play_sfx(&"bow")
		"meteor":
			var under := _target_point()
			GreatFx.meteor(self, under, _power)
			if Progression.modifier("meteor_twice") > 0.0:
				SkillMoves.later(self, 0.8, GreatFx.meteor.bind(self, under, _power))
		"raise_skeleton":
			Skeleton.call_up(self, _power)
			AudioManager.play_sfx(&"cast")
		"blade_dance":
			for i in 3:
				_around(48.0, 0.7, {}, Color(0.75, 0.7, 1.0))
		"consecration":
			_around(70.0, 1.3, {"knockback": 80.0}, Color(1.0, 0.85, 0.5))
			Fx.ring(_fx_parent(), global_position, true, 3.0, 0.8)
			heal(max_hp() * 0.1 * _power)
		_:
			SkillMoves.use(self, a.id)


func _second_arrow() -> void:
	if is_alive():
		shoot("arrow", aim, 0.8)


## Strikes every enemy around the player.
func _around(radius: float, mult: float, opts: Dictionary, tint: Color) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.global_position.distance_to(global_position) < radius + e.radius:
			deal(e, mult * _power, opts)
	for i in 4:
		var angle := TAU * i / 4.0
		_fx("slash", global_position + Vector2(0, -12) + Vector2.from_angle(angle) * 8.0, angle, radius / 46.0, tint)
	AudioManager.play_swing()


## Where an aimed area ability lands.
func _target_point() -> Vector2:
	if use_test_input:
		return global_position + aim * 90.0
	return global_position + (_pointer() - global_position).limit_length(TOUCH_REACH)


func _strike_at(target: Vector2, radius: float, mult: float, opts: Dictionary, fx: String, tint: Color, bursts: int) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.global_position.distance_to(target) < radius + e.radius:
			deal(e, mult * _power, opts)
	for i in bursts:
		var at := target + Vector2.from_angle(TAU * i / bursts) * radius * 0.6 * float(i % 2 + 1) / 2.0
		_fx(fx, at + Vector2(0, -10), 0.0, 1.4, tint)
	if world != null:
		world.shake(0.45)


## The smallest carried potion that heals enough, else the strongest; bread if
## there is none.
func drink_potion() -> bool:
	if hp() >= max_hp():
		return false
	var best := ""
	for item_id in POTIONS:
		if InventoryManager.count(StringName(item_id)) > 0:
			best = item_id
			if int(GameData.item(item_id).heal) >= max_hp() - hp():
				break
	if best == "" and _meal.is_empty():
		for item_id in ["bread", "apple", "meat_pie", "hunters_stew"]:
			if InventoryManager.count(StringName(item_id)) > 0:
				best = item_id
				break
	return best != "" and use_item(best)


## Eats, drinks or reads something from the bag.
func use_item(item_id: String) -> bool:
	var item := GameData.item(item_id)
	if item.has("over"):
		return _eat(item_id, item.over)
	if item.has("buff"):
		return _brew(item_id, item.buff)
	if item.get("use", "") == "return":
		return world != null and world.can_return() and InventoryManager.remove_item(StringName(item_id)) and world.return_home()
	var heals := int(item.get("heal", 0))
	var restore := int(item.get("mana", 0))
	if not ((heals > 0 and hp() < max_hp()) or (restore > 0 and mp() < max_mp())):
		return false
	if not InventoryManager.remove_item(StringName(item_id)):
		return false
	if heals > 0:
		heal(heals)
		Fx.text(_fx_parent(), global_position + Vector2(0, -44), "+%d" % int(round(heals * _healing())), Color("8fd07a"))
	if restore > 0:
		_set_mp(mp() + restore)
		Fx.text(_fx_parent(), global_position + Vector2(0, -44), "+%d MP" % restore, Color("8fb4e0"))
	AudioManager.play_sfx(&"heal")
	return true


## Food works slowly: its worth is spread over some seconds.
func _eat(item_id: String, over: Dictionary) -> bool:
	if not ((over.has("hp") and hp() < max_hp()) or (over.has("mp") and mp() < max_mp())):
		return false
	if not InventoryManager.remove_item(StringName(item_id)):
		return false
	_meal = {"hp": float(over.get("hp", 0)) / float(over.seconds), "mp": float(over.get("mp", 0)) / float(over.seconds), "left": int(over.seconds)}
	Fx.text(_fx_parent(), global_position + Vector2(0, -44), GameData.item_name(item_id), Color("8fd07a"))
	AudioManager.play_sfx(&"heal")
	return true


func _tick_meal() -> void:
	if _meal.is_empty():
		return
	_meal.left -= 1
	if _meal.hp > 0.0:
		_set_hp(hp() + int(round(_meal.hp * _healing())))
	if _meal.mp > 0.0:
		_set_mp(mp() + int(round(_meal.mp)))
	if _meal.left <= 0:
		_meal = {}


## An elixir. It is part of the character, so it is still working after a save.
func _brew(item_id: String, buff: Dictionary) -> bool:
	if not InventoryManager.remove_item(StringName(item_id)):
		return false
	var brews: Dictionary = ch().get("brews", {})
	brews[buff.id] = {"id": item_id, "left": float(buff.seconds)}
	ch()["brews"] = brews
	Fx.ring(_fx_parent(), global_position, true, 1.8, 0.5)
	AudioManager.play_sfx(&"heal")
	if world != null and world.get("hud") != null:
		world.hud.toast("%s: %s for %d minutes" % [GameData.item_name(item_id), buff.text, int(buff.seconds) / 60], Palette.GOLD)
	return true


func _tick_brews(delta: float) -> void:
	var brews: Dictionary = ch().get("brews", {})
	for kind in brews.keys():
		brews[kind].left -= delta
		if brews[kind].left <= 0.0:
			if world != null and world.get("hud") != null:
				world.hud.toast("%s has worn off" % GameData.item_name(brews[kind].id))
			brews.erase(kind)


## Emberstride: a patch of fire where the hero rolled.
func _leave_fire() -> void:
	SkillMoves.area(self, global_position, 20.0, 2.0, 0.5, Color(1.0, 0.45, 0.15), func(a: SkillArea) -> void:
		for e in a.enemies():
			deal(e, 0.4, {"burn": 1, "knockback": 0.0})
		_fx("fire", a.global_position, 0, 1.4))


## Heavy Strike as it lands, unless a dodge broke it off.
func _heavy_blow(power: float) -> void:
	var painted := rig.has_skill("heavy_strike")
	if painted and rig.skill_shown() != "heavy":
		return
	_power = power
	_trail_drawn = painted
	melee(54.0, 150.0, 1.8, {"knockback": 120.0, "stun": 0.8}, 1.35)
	_trail_drawn = false
	_power = 1.0
	SkillFx.quake(self, global_position + aim * Vector2(28, 20))
	SkillMoves.shake(self, 0.55)


func _buff(name: String, seconds: float) -> void:
	buffs[name] = seconds
	Fx.ring(_fx_parent(), global_position, name != "mana_shield", 1.6, 0.4)
	AudioManager.play_sfx(&"heal" if name == "divine_guard" else &"cast")


# --- attacks -------------------------------------------------------------------
func melee(radius: float, arc: float, mult: float, opts := {}, fx_scale := 1.0, tint := Color.WHITE) -> int:
	var origin := global_position + Vector2(0, -10)
	var hits := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and Combat.in_arc(origin, aim, e.global_position + Vector2(0, -6), radius + e.radius, arc):
			deal(e, mult * _power, opts)
			hits += 1
	if not _trail_drawn:
		_fx("slash", global_position + Vector2(0, -12) + aim * 4.0, aim.angle(), fx_scale * radius / 42.0, tint)
	AudioManager.play_swing()
	return hits


func shoot(kind: String, dir: Vector2, mult: float, opts := {}) -> Projectile:
	var p := Projectile.create(kind, global_position + CHEST + dir * 8.0, dir)
	p.data = {"mult": mult * _power, "opts": opts}
	if buffs.has("hawk_eye"):
		p.max_range *= 1.4
	p.hit_enemy.connect(func(e: Node, proj: Projectile) -> void:
		if not proj.data.has("silent"):
			deal(e, proj.data.mult, proj.data.opts))
	_fx_parent().add_child(p)
	if rig.is_caster():  # it leaves the open palm, then settles on its line
		p._sprite.position = (palm() - p.global_position).rotated(-p.rotation)
		p._sprite.create_tween().tween_property(p._sprite, "position", Vector2.ZERO, 0.22)
	return p


## Where a mage's spell leaves the hands.
func palm() -> Vector2:
	return global_position + (rig.casting_point() if rig.is_caster() else CHEST + aim * 9.0)


func _dash(dir: Vector2, mult: float) -> void:
	_dodge_dir = dir
	state = State.DASH
	_state_time = 0.0
	_dash_hit.clear()
	_dash_mult = mult * _power
	AudioManager.play_sfx(&"dodge")
	_fx("puff", global_position, 0, 1.2)


func _dash_strike() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and not _dash_hit.has(e) and global_position.distance_to(e.global_position) < 16.0 + e.radius:
			_dash_hit.append(e)
			deal(e, _dash_mult, {"knockback": 150.0, "stun": 0.4})
			SkillFx.crash(_fx_parent(), (global_position + e.global_position) / 2.0 + Vector2(0, -14))
			SkillMoves.shake(self, 0.45)
			state = State.NORMAL
			velocity = Vector2.ZERO
			return


func _ice_burst() -> void:
	var target := global_position + aim * 90.0
	if world != null and use_test_input == false:
		var m := _pointer()
		target = global_position + (m - global_position).limit_length(220.0)
	var wide := 1.34 if Progression.is_awake("ice_shard") else 1.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_alive() and e.global_position.distance_to(target) < 56.0 * wide + e.radius:
			deal(e, 1.1 * _power, {"slow": 3.0})
	SkillFx.ice(_fx_parent(), target, wide)
	AudioManager.play_sfx(&"ice")


func _shadow_strike() -> void:
	var best: Node = null
	var best_d := 180.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = e.global_position.distance_to(global_position)
		if e.is_alive() and d < best_d:
			best = e
			best_d = d
	_fx("puff", global_position, 0, 1.3, Color(0.6, 0.55, 0.8))
	AudioManager.play_sfx(&"dodge")
	if best == null:
		return
	var side: Vector2 = -best.facing_vector() * (best.radius + 12.0)
	global_position = best.global_position + side
	_face_attack(best.global_position - global_position)
	deal(best, 1.7 * _power, {})
	_fx("slash", global_position + Vector2(0, -12), aim.angle(), 0.9, Color(0.75, 0.7, 1.0))
	_fx("puff", global_position, 0, 1.3, Color(0.6, 0.55, 0.8))


## Rolls and applies damage to an enemy with this character's stats and traits.
func deal(e: Node, mult: float, opts := {}) -> int:
	var a := attrs()
	var magic := class_id() == "mage"
	var atk := Equipment.stat("magic_attack") + Equipment.stat("intelligence") * 0.5 if magic \
		else Equipment.stat("attack") + Equipment.stat("strength") * 0.5
	var crit_rate := float(a.get("crit_rate", 0.05))
	if opts.get("backstab", false) and e.facing_vector().dot((e.global_position - global_position).normalized()) > 0.2:
		mult = 2.5
		crit_rate *= 2.0
	if opts.get("holy", false) and "undead" in e.data.get("tags", []):
		mult *= 3.0
	if opts.get("execute", false) and e.hp < e.max_hp * 0.35:
		mult *= 2.0
	if buffs.has("war_cry") or buffs.has("arcane_surge"):
		mult *= 1.25
	if buffs.has("elements"):
		mult *= 1.0 + PathMoves.MIX_BONUS
	if _still >= 1.0 and Progression.knows("steady_hands"):
		mult *= 1.15
	if e.hp >= e.max_hp and Progression.knows("first_blood"):
		mult *= 1.3
	if buffs.has("hawk_eye"):
		crit_rate += 0.3
	if buffs.has("poisoned_blades") and not opts.has("burn"):
		opts = opts.duplicate()
		opts.burn = 4
		opts.poison = true
	if opts.has("slow") and Progression.modifier("slow_bonus") > 0.0:
		opts = opts.duplicate()
		opts.slow += Progression.modifier("slow_bonus")
	if opts.has("burn") and Progression.modifier("burn_bonus") > 0.0:
		opts = opts.duplicate()
		opts.burn += int(Progression.modifier("burn_bonus"))
	buffs.erase("hidden")
	if _guaranteed_crit > 0.0:
		crit_rate = 1.0
		_guaranteed_crit = 0.0
	if int(e.level) > int(ch().get("level", 1)):
		mult *= 1.0 + Progression.modifier("damage_vs_stronger")
	if hp() < max_hp() * 0.3:
		mult *= 1.0 + Progression.modifier("low_hp_damage")
	mult *= 1.0 + Progression.modifier("damage_bonus")
	crit_rate += Progression.modifier("crit_bonus")
	var crit_damage := float(a.get("crit_damage", 1.5)) + Progression.modifier("crit_damage_bonus")
	var r := Combat.roll(atk, mult, float(e.defense), crit_rate, crit_damage, _rng)
	e.take_hit(r.amount, r.crit, global_position, float(opts.get("knockback", 40.0)), float(opts.get("stun", 0.0)), opts)
	if r.crit:
		_fx("spark", e.global_position + Vector2(0, -10), 0, 1.3, Color(1, 0.85, 0.5))
		if Progression.modifier("crit_heal") > 0.0 and cooldown_left("_crit_heal") <= 0.0:
			cooldowns["_crit_heal"] = 0.5
			heal(max_hp() * Progression.modifier("crit_heal"))
	if not opts.has("basic") and Progression.modifier("lifesteal") > 0.0:
		heal(r.amount * Progression.modifier("lifesteal"))
	if not e.is_alive() and Progression.modifier("kill_heal") > 0.0:
		heal(max_hp() * Progression.modifier("kill_heal"))
	if not e.is_alive() and not opts.has("basic") and randf() < Progression.modifier("raise_on_kill") and Skeleton.knights(self).size() < Skeleton.most():
		Skeleton.raise(self, e.global_position, 1.0)
	if mark.get("enemy") == e:
		mark.damage += r.amount
	if buffs.has("shadow_double") and not opts.get("echo", false):
		SkillMoves.later(self, 0.15, func() -> void:
			if is_instance_valid(e) and e.is_alive():
				_fx("slash", e.global_position + Vector2(0, -10), aim.angle() + 0.6, 0.6, SkillMoves.SHADE)
				deal(e, mult * 0.4, {"echo": true, "knockback": 10.0}))
	if not e.is_alive():
		PathMoves.reap(self, e.global_position)
	return r.amount


## Death Mark goes off: part of the damage dealt meanwhile lands again.
func _tick_mark(delta: float) -> void:
	if mark.is_empty():
		return
	mark.left -= delta
	var e: Variant = mark.enemy
	if not is_instance_valid(e) or not e.is_alive():
		mark = {}
	elif mark.left <= 0.0:
		var again := int(mark.damage * 0.4)
		mark = {}
		if again > 0:
			e.take_hit(again, true, global_position, 0.0)
			_fx("spark", e.global_position + Vector2(0, -10), 0, 2.4, SkillMoves.SHADE)


# --- taking damage ----------------------------------------------------------
## An enemy's attack lands: a blow is weakened by defence, a spell or a shot by
## ward as well. Returns the damage taken (0 if avoided).
func take_damage(attack: float, from_pos: Vector2, spell := false) -> int:
	if state == State.DEAD or is_invulnerable():
		return 0
	for dome in get_tree().get_nodes_in_group("sanctuary"):
		if dome.covers(global_position):
			return 0
	if _rng.randf() < Progression.modifier("evasion"):
		Fx.text(_fx_parent(), global_position + Vector2(0, -44), "Evaded", Palette.SILVER)
		_invuln = 0.2
		return 0
	var r := Combat.roll(attack, 1.0, Equipment.stat("defense") * 0.75 + (Equipment.stat("magic_defense") * 0.5 if spell else 0.0), 0.0, 1.5, _rng)
	var amount: int = r.amount
	if buffs.has("shield_guard") and aim.dot((from_pos - global_position).normalized()) > 0.0:
		amount = int(ceil(amount * 0.4))
		if _ward != null and is_instance_valid(_ward):
			_ward.struck(from_pos - global_position)
	if buffs.has("divine_guard"):
		amount = int(ceil(amount * 0.7))
	if buffs.has("iron_will"):
		amount = int(ceil(amount * 0.6))
	if buffs.has("mana_shield") and mp() > 0:
		var worth := 1.0 + Progression.modifier("shield_bonus")  # damage taken by each MP
		var absorbed := mini(int(mp() * worth), amount)
		_set_mp(mp() - int(ceil(absorbed / worth)))
		if _bubble != null and is_instance_valid(_bubble):
			_bubble.struck(from_pos - global_position)
		amount -= absorbed
		if mp() <= 0:
			buffs.erase("mana_shield")
			if Progression.modifier("shield_burst") > 0.0:
				SkillMoves.hit_around(self, global_position, 80.0, 2.0, {"knockback": 160.0, "stun": 0.6})
				SkillMoves.burst(self, global_position, 50.0, "arcane", 8)
				AudioManager.play_sfx(&"ice")
	var guard := Progression.modifier("damage_reduction")
	if hp() < max_hp() * 0.3:
		guard += Progression.modifier("low_hp_guard")
	amount = maxi(1, int(round(amount * (1.0 - minf(0.6, guard)))))
	if buffs.has("dawn"):
		var taken := mini(int(_shell), amount - 1)
		_shell -= taken
		amount -= taken
		if _bubble != null and is_instance_valid(_bubble):
			_bubble.struck(from_pos - global_position)
		if _shell < 1.0:
			buffs.erase("dawn")
	_invuln = HURT_INVULN
	_since_hurt = 0.0
	if not buffs.has("iron_will"):
		velocity = (global_position - from_pos).normalized() * 150.0
	rig.flash()
	AudioManager.play_sfx(&"player_hurt", 0.08)
	if world != null:
		world.shake(0.4)
	Fx.text(_fx_parent(), global_position + Vector2(0, -44), str(amount), Color("e06a5a"))
	if buffs.has("retribution"):
		var foe := SkillMoves.nearest(self, from_pos, 40.0)
		if foe != null:
			foe.take_hit(maxi(1, amount / 2), false, global_position)
	if amount >= hp() and Progression.knows("unbroken") and cooldown_left("unbroken") <= 0.0:
		cooldowns["unbroken"] = 180.0
		amount = hp() - 1
		_invuln = 1.5
		Fx.text(_fx_parent(), global_position + Vector2(0, -56), "Unbroken", Palette.GOLD, true)
	if amount >= hp() and Progression.modifier("cheat_death") > 0.0 and cooldown_left("cheat_death") <= 0.0:
		cooldowns["cheat_death"] = 180.0
		amount = 0
		_rise(Progression.modifier("cheat_death"), "The shroud holds")
	elif amount >= hp() and InventoryManager.remove_item(&"phoenix_feather"):
		amount = 0
		_rise(0.5, "Phoenix Feather")
	_set_hp(hp() - amount)
	if hp() > 0 and hp() < max_hp() * 0.3 and Progression.modifier("low_shield") > 0.0 and cooldown_left("low_shield") <= 0.0:
		cooldowns["low_shield"] = 60.0
		_shell = max_hp() * Progression.modifier("low_shield")
		buffs["dawn"] = 8.0
		if _bubble != null and is_instance_valid(_bubble):
			_bubble.queue_free()
		_bubble = SkillFx.bubble(self, 8.0)
	if hp() <= 0:
		state = State.DEAD
		rig.modulate = Color(0.6, 0.5, 0.5, 0.7)
		say("defeat", "defeat")
		died.emit()
	elif randf() < 0.7:
		say("hurt", "hurt")
	return amount


## Something held death off: back up with part of the health.
func _rise(part: float, words: String) -> void:
	_set_hp(int(max_hp() * part))
	_invuln = 2.0
	Fx.ring(_fx_parent(), global_position, true, 3.0, 0.8)
	Fx.text(_fx_parent(), global_position + Vector2(0, -56), words, Palette.GOLD, true)
	AudioManager.play_sfx(&"heal")


func revive() -> void:
	state = State.NORMAL
	rig.modulate = Color.WHITE
	_set_hp(max_hp())
	_set_mp(max_mp())
	_invuln = 1.5
	buffs.clear()
	mark = {}
	rig.position.y = 0.0


func _fx_parent() -> Node:
	return world.fx_layer if world != null and "fx_layer" in world else get_parent()


func _fx(kind: String, pos: Vector2, rot := 0.0, scale := 1.0, tint := Color.WHITE) -> void:
	Fx.anim(_fx_parent(), kind, pos, rot, scale, tint, 18.0, absf(rot) > PI / 2)
