extends Control
## Title screen: New Game, Continue, Load Game, Settings, Credits, Exit.

@onready var _column: Control = %Column
@onready var _new_game: Button = %NewGame
@onready var _continue: Button = %Continue
@onready var _load_game: Button = %LoadGame
@onready var _settings: Button = %Settings
@onready var _credits: Button = %Credits
@onready var _exit: Button = %Exit
@onready var _version: Label = %Version


func _ready() -> void:
	AudioManager.play_theme()
	$Hint.visible = not InputManager.touch
	InputManager.touch_changed.connect(func() -> void: $Hint.visible = not InputManager.touch)
	_version.text = "v%s  ·  The Adventurers Guild" % GameManager.version()

	var has_save := SaveManager.has_any_save()
	_continue.disabled = not has_save
	_load_game.disabled = not has_save
	_continue.tooltip_text = "" if has_save else "No saved games yet"
	_load_game.tooltip_text = _continue.tooltip_text
	for b: Button in [_continue, _load_game]:
		b.focus_mode = Control.FOCUS_ALL if has_save else Control.FOCUS_NONE

	# Focus first so the initial focus does not play the hover sound.
	(_continue if has_save else _new_game).grab_focus()
	AudioManager.wire_button(_new_game, &"ui_start")
	for b: Button in [_continue, _load_game, _settings, _credits, _exit]:
		AudioManager.wire_button(b)

	_dress_buttons()
	_new_game.pressed.connect(GameManager.start_new_game)
	_continue.pressed.connect(_on_continue)
	_load_game.pressed.connect(SceneManager.change_scene.bind(SceneManager.LOAD_GAME))
	_settings.pressed.connect(SceneManager.change_scene.bind(SceneManager.SETTINGS))
	_credits.pressed.connect(SceneManager.change_scene.bind(SceneManager.CREDITS))
	_exit.pressed.connect(GameManager.quit_game)
	_play_intro()


## Three large plates, the likeliest one in plum and gold, and the rest in a row below.
func _dress_buttons() -> void:
	var likely := _new_game if _continue.disabled else _continue
	if likely == _continue:
		_continue.get_parent().move_child(_continue, 0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	_new_game.get_parent().add_child(row)
	for b: Button in [_new_game, _continue, _load_game, _settings, _credits, _exit]:
		var small := b in [_settings, _credits, _exit]
		b.theme = UITheme.oak()
		b.theme_type_variation = &"PrimaryButton" if b == likely else &"SecondaryButton"
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 16 if small else 21)
		b.custom_minimum_size = Vector2(150, 42) if small else Vector2(330, 54)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if small:
			b.reparent(row)


func _on_continue() -> void:
	var slot := SaveManager.latest_slot()
	# If the latest save cannot be loaded, the load screen explains why.
	if slot <= 0 or GameManager.continue_from_slot(slot) != "":
		SceneManager.change_scene(SceneManager.LOAD_GAME)


func _play_intro() -> void:
	_column.modulate.a = 0.0
	var start := _column.position
	_column.position.y += 18.0
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_column, "modulate:a", 1.0, 0.9).set_delay(0.15)
	tween.tween_property(_column, "position:y", start.y, 0.9).set_delay(0.15)
