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
	_version.text = "v%s  ·  Phase 5: Greenfield, Gear and the Beast" % GameManager.version()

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


## The painted plate (268x52, dark centre from y 15 to 41, a crown on top), a small picture
## set just inside each end, and the name in the true middle of the plate.
func _dress_buttons() -> void:
	var plates := {"normal": "menu_button", "hover": "menu_button_hover", "focus": "menu_button_hover",
		"pressed": "menu_button_pressed", "hover_pressed": "menu_button_pressed", "disabled": "menu_button_disabled"}
	for pair in [[_new_game, "icon_new_game"], [_continue, "icon_continue"], [_load_game, "icon_load"],
			[_settings, "icon_settings"], [_credits, "icon_credits"], [_exit, "icon_exit"]]:
		var b: Button = pair[0]
		for state in plates:
			var box := StyleBoxTexture.new()
			box.texture = load("res://assets/codex/menu_ui/%s.png" % plates[state])
			box.content_margin_top = 4  # the crown sits above the plate
			b.add_theme_stylebox_override(state, box)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 15)
		b.custom_minimum_size = Vector2(268, 52)
		for x in [38.0, 214.0]:  # one inside each end, so the plate balances
			_add_picture(b, pair[1], x)


func _add_picture(b: Button, icon_name: String, x: float) -> void:
	var picture := TextureRect.new()
	picture.texture = load("res://assets/codex/menu_ui/%s.png" % icon_name)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = Vector2(x, 20)
	picture.size = Vector2(16, 16)
	picture.modulate = Color(1.0, 1.0, 1.0, 0.45) if b.disabled else Color.WHITE
	b.add_child(picture)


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
