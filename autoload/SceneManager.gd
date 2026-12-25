extends CanvasLayer
## Scene transitions: fade to black, swap the scene, fade back in.
## Scenes are referenced through the constants below so paths live in one place.

signal transition_started(path: String)
signal transition_finished(path: String)

const MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const CHARACTER_CREATION := "res://scenes/character_creation/character_creation.tscn"
const LOAD_GAME := "res://scenes/ui/load_game.tscn"
const SETTINGS := "res://scenes/ui/settings_menu.tscn"
const CREDITS := "res://scenes/ui/credits.tscn"
## Where a new or loaded game begins: the open map around Ashbrook.
const WORLD := "res://scenes/maps/greenfield/greenfield.tscn"
const MAPS := {"greenfield": WORLD, "kingdom": "res://scenes/maps/kingdom/kingdom.tscn"}

const FADE_TIME := 0.35

var _fade: ColorRect
var _busy := false
var _quiet_until := 0  # milliseconds; no loading ahead before then


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade = ColorRect.new()
	_fade.color = Palette.OBSIDIAN
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	add_child(_fade)


## Before the world, makes it ready a bit at a time: never while the player does
## something, and with a pause after each bit twice as long as the bit itself.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _busy or now < _quiet_until or DisplayServer.get_name() == "headless":
		return
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path not in [MAIN_MENU, CHARACTER_CREATION, LOAD_GAME, SETTINGS, CREDITS] or GameParts.missing():
		_quiet_until = now + 250
		return
	var all := WorldLoader.step()
	_quiet_until = Time.get_ticks_msec() + (1000 if all else 2 * (Time.get_ticks_msec() - now))


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton or event is InputEventKey:
		_quiet_until = maxi(_quiet_until, Time.get_ticks_msec() + 350)


## The map the hero is on.
func world_path() -> String:
	return MAPS.get(GameManager.character.get("map", "greenfield"), WORLD)


func is_transitioning() -> bool:
	return _busy


## True while the screen is dark or on its way there and back.
func is_dark() -> bool:
	return _fade.mouse_filter == Control.MOUSE_FILTER_STOP


## Fades out, changes to the scene at `path`, then fades in.
## Returns false if a transition is already running or the scene is missing.
func change_scene(path: String, fade_time := FADE_TIME) -> bool:
	if _busy:
		return false
	if not ResourceLoader.exists(path):
		push_error("Scene not found: %s" % path)
		return false
	_busy = true
	transition_started.emit(path)
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _tween_fade(1.0, fade_time)
	var loading: LoadingScreen = null
	if path in MAPS.values():
		loading = LoadingScreen.new()
		add_child(loading)
		var old := get_tree().current_scene
		if old != null and old.scene_file_path in MAPS.values() and old.scene_file_path != path:
			get_tree().current_scene = null  # a phone has no room for two maps
			old.queue_free()
		await loading.run()
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Could not change to %s (%s)" % [path, error_string(err)])
	# The swap happens at the end of this frame; wait for the new scene.
	await get_tree().process_frame
	await get_tree().process_frame
	if loading != null:
		loading.queue_free()
		WorldLoader.let_go()
	await _tween_fade(0.0, fade_time)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	transition_finished.emit(path)
	return err == OK


## Fades the screen to black and keeps it there (used before quitting).
func fade_out(fade_time := FADE_TIME) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	await _tween_fade(1.0, fade_time)


func fade_in(fade_time := FADE_TIME) -> void:
	await _tween_fade(0.0, fade_time)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _tween_fade(alpha: float, duration: float) -> void:
	var tween := create_tween()
	tween.tween_property(_fade, "modulate:a", alpha, duration)
	await tween.finished
