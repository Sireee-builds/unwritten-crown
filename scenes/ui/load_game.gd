extends MenuScreen
## Lists the save slots. Damaged or incompatible saves are shown with the
## reason and cannot be loaded.

var _status: Label
var _slots_box: VBoxContainer


func _ready() -> void:
	UIBuild.background(self, 0.6)
	var box := UIBuild.centered_panel(self, Vector2(680, 0))
	box.add_child(UIBuild.label("Load Game", &"HeadingLabel"))
	_slots_box = VBoxContainer.new()
	_slots_box.add_theme_constant_override("separation", 8)
	box.add_child(_slots_box)
	_status = UIBuild.label("", &"MutedLabel", true)
	box.add_child(_status)
	back_button = UIBuild.footer(box)
	super._ready()
	_build_slots()


func _build_slots() -> void:
	var first: Button = null
	for entry in SaveManager.list_slots():
		var b := UIBuild.button(UIBuild.save_slot_text(entry), 600)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.custom_minimum_size = Vector2(600, 74)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			var plate := StyleBoxTexture.new()
			plate.texture = load("res://assets/codex/menu_ui/menu_button%s.png" % ("_disabled" if state == "disabled" else ""))
			plate.set_texture_margin_all(20)
			plate.texture_margin_left = 48
			plate.texture_margin_right = 48
			plate.set_content_margin_all(12)
			if state in ["hover", "focus"]:
				plate.modulate_color = Color(1.25, 1.18, 1.0)
			b.add_theme_stylebox_override(state, plate)
		b.disabled = not entry.ok
		if entry.exists and not entry.ok:
			b.tooltip_text = entry.error
		if entry.ok:
			AudioManager.wire_button(b)
			b.pressed.connect(_on_slot_pressed.bind(entry.slot))
			if first == null:
				first = b
		_slots_box.add_child(b)
	if first == null:
		_status.text = "No saved games yet. Press Esc in the world to save."
	(first if first else back_button).grab_focus()


func _on_slot_pressed(slot: int) -> void:
	var error := GameManager.continue_from_slot(slot)
	if error != "":
		_status.text = error
