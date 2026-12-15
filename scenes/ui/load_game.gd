extends MenuScreen
## Lists the save slots. Damaged or incompatible saves are shown with the
## reason and cannot be loaded.

var _status: Label
var _slots_box: VBoxContainer


func _ready() -> void:
	UIBuild.background(self, 0.6)
	var box := UIBuild.centered_panel(self, Vector2(640, 0))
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
		var b := UIBuild.button(_slot_text(entry), 560)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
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
		_status.text = "No saved games yet. Saving arrives once the world is playable."
	if GameManager.character.has("name"):
		_status.text = "Loaded %s. The world opens in a later phase." % GameManager.character.name
	(first if first else back_button).grab_focus()


func _slot_text(entry: Dictionary) -> String:
	if not entry.exists:
		return "Slot %d  ·  Empty" % entry.slot
	if not entry.ok:
		return "Slot %d  ·  %s" % [entry.slot, entry.error]
	var s: Dictionary = entry.summary
	var when := Time.get_datetime_string_from_unix_time(entry.saved_at, true)
	return "Slot %d  ·  %s, Level %d  ·  Day %d  ·  %s" % [
		entry.slot, s.get("name", "Unnamed"), int(s.get("level", 1)), int(s.get("day", 1)), when]


func _on_slot_pressed(slot: int) -> void:
	var error := GameManager.load_from_slot(slot)
	if error != "":
		_status.text = error
	else:
		_status.text = "Loaded slot %d. The world opens in a later phase." % slot
