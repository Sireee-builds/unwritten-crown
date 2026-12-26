class_name Autosave
extends Node
## Saves the game by itself, to the slot it was loaded from or saved to (a new game takes
## the first empty one): after a quest, a new level, a great foe, a night's sleep, on
## reaching another map, and every few minutes. Never in a fight or while a window is
## open: then it waits. It can be turned off in the settings.

const EVERY := 240.0  # seconds
const CALM := 2.0  # seconds without anything after the hero
const NEAR := 520.0
const HUNTING := [Enemy.State.CHASE, Enemy.State.WINDUP, Enemy.State.ATTACK, Enemy.State.RECOVER]

static var enabled := true  # tests turn it off
static var _last_map := ""

var hud: GameHud
var due := false
var _since := 0.0
var _calm := 0.0
var _told := false


func _ready() -> void:
	name = "Autosave"
	var ask := func(_a = null) -> void: due = true
	QuestManager.quest_completed.connect(ask)
	GameManager.leveled_up.connect(ask)
	TimeManager.day_started.connect(ask)
	SaveManager.game_saved.connect(_on_saved)
	var map: String = hud.world.map_id()
	due = _last_map != "" and _last_map != map
	_last_map = map


func _process(delta: float) -> void:
	_since += delta
	if _since >= EVERY:
		due = true
	if not due or not enabled or not SettingsManager.get_value("game", "autosave"):
		return
	_calm = _calm + delta if is_calm() else 0.0
	if _calm >= CALM:
		_save()


func is_calm() -> bool:
	var world: Node = hud.world
	if not world.player.is_alive() or hud.is_modal() or world.contest != null or SceneManager.is_dark() or world.attack_at() != Vector2.INF:
		return false
	for e: Node in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("boss"):
		if e is Enemy and e.state in HUNTING and e.position.distance_to(world.player.position) < NEAR:
			return false
	return true


func _save() -> void:
	due = false
	_since = 0.0
	_calm = 0.0
	var to: int = hud.own_slot()
	if to > 0 and hud.world.save_to(to):
		hud.show_saved()
	elif not _told:
		_told = true
		hud.toast("The game could not save itself: all save slots are taken. Save it once from the menu." if to == 0 else "The game could not save itself.", Palette.GOLD)


func _on_saved(_slot: int) -> void:
	due = false
	_since = 0.0
