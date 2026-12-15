class_name MenuScreen
extends Control
## Base for screens opened from the main menu (settings, credits, load).
## Escape or the Back button returns to the main menu.

@export var back_button: Button


func _ready() -> void:
	if back_button:
		AudioManager.wire_button(back_button, &"ui_back")
		back_button.pressed.connect(go_back)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx(&"ui_back")
		go_back()


func go_back() -> void:
	SceneManager.change_scene(SceneManager.MAIN_MENU)
