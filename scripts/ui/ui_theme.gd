class_name UITheme
extends RefCounted
## Builds the game-wide UI theme in code from the palette and fonts.
## Applied once to the root window by GameManager.
##
## Type variations (set `theme_type_variation` on a control):
##   TitleLabel, HeadingLabel, TaglineLabel, MutedLabel  (Label)
##   MainMenuButton                                      (Button)

const FONT_TITLE := preload("res://assets/fonts/Cinzel-Bold.woff2")
const FONT_HEADING := preload("res://assets/fonts/Cinzel-SemiBold.woff2")
const FONT_BODY := preload("res://assets/fonts/Inter-Regular.woff2")
const FONT_BODY_BOLD := preload("res://assets/fonts/Inter-SemiBold.woff2")


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = FONT_BODY
	t.default_font_size = 18

	# Labels
	t.set_color("font_color", "Label", Palette.BONE)
	_label_variation(t, "TitleLabel", FONT_TITLE, 46, Palette.SILVER)
	t.set_color("font_shadow_color", "TitleLabel", Color(0, 0, 0, 0.75))
	t.set_constant("shadow_offset_x", "TitleLabel", 0)
	t.set_constant("shadow_offset_y", "TitleLabel", 3)
	_label_variation(t, "HeadingLabel", FONT_HEADING, 30, Palette.SILVER)
	_label_variation(t, "TaglineLabel", FONT_BODY, 17, Palette.BONE.darkened(0.12))
	_label_variation(t, "MutedLabel", FONT_BODY, 15, Palette.MUTED_TEXT)
	_label_variation(t, "GoldLabel", FONT_HEADING, 18, Palette.GOLD)

	# Standard buttons: framed in silver, gold on focus
	t.set_font("font", "Button", FONT_BODY_BOLD)
	t.set_font_size("font_size", "Button", 17)
	t.set_color("font_color", "Button", Palette.BONE)
	t.set_color("font_hover_color", "Button", Palette.BONE)
	t.set_color("font_focus_color", "Button", Palette.BONE)
	t.set_color("font_pressed_color", "Button", Palette.GOLD)
	t.set_color("font_disabled_color", "Button", Palette.DISABLED_TEXT)
	t.set_stylebox("normal", "Button", _box(Palette.OBSIDIAN_RAISED, Palette.ASHEN, 1))
	t.set_stylebox("hover", "Button", _box(Palette.OBSIDIAN_RAISED.lightened(0.05), Palette.SILVER, 1))
	t.set_stylebox("pressed", "Button", _box(Palette.OBSIDIAN_DEEP, Palette.GOLD, 1))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Palette.GOLD, 2))
	t.set_stylebox("disabled", "Button", _box(Palette.OBSIDIAN.darkened(0.2), Palette.ASHEN.darkened(0.4), 1))

	# Named buttons: gold for the main choice, silver for the quieter ones.
	var ruby := Color(0.72, 0.16, 0.16)
	var steel := Color(0.56, 0.55, 0.52)
	var gold := Color(0.80, 0.62, 0.32)
	var dark := Color(0.095, 0.10, 0.125)
	for kind in [["PrimaryButton", gold, Color(0.17, 0.115, 0.07), ruby, "gold"], ["SecondaryButton", steel, dark, Color(0.30, 0.31, 0.35), "steel"],
			["Button", steel, dark, Color(0.30, 0.31, 0.35), "steel"], ["PayButton", gold, Color(0.17, 0.115, 0.07), ruby, "pay"],
			["FightButton", ruby, Color(0.16, 0.05, 0.06), steel, "fight"]]:
		_named_button(t, kind)
	t.set_color("font_color", "PrimaryButton", Palette.GOLD.lightened(0.25))
	t.set_color("font_focus_color", "PrimaryButton", Palette.GOLD.lightened(0.4))
	t.set_color("font_hover_color", "PrimaryButton", Palette.GOLD.lightened(0.4))

	# Typing fields and scroll bars
	for state in [["normal", Palette.ASHEN], ["read_only", Palette.ASHEN], ["focus", Palette.GOLD]]:
		var field := _box(Color(0.03, 0.03, 0.045, 0.85), Color(state[1], 0.9), 1, 5, Vector2(14, 6))
		field.draw_center = state[0] != "focus"
		t.set_stylebox(state[0], "LineEdit", field)
	for state in ["scroll", "scroll_focus"]:
		t.set_stylebox(state, "VScrollBar", HdBox.create("ui/scroll_track", HdBox.Mode.DOWN, 40.0, Vector2(6, 0)))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var handle := HdBox.create("ui/scroll_grabber", HdBox.Mode.DOWN, 36.0, Vector2(6, 16))
		handle.tint = Color.WHITE if state == "grabber" else Color(1.25, 1.2, 1.1)
		t.set_stylebox(state, "VScrollBar", handle)

	var tip := Art.frame("tooltip", 10.0, 12.0, 8.0)
	if tip != null:
		t.set_stylebox("panel", "TooltipPanel", tip)

	# Main menu buttons: bare text with a gold marker when focused
	t.set_type_variation("MainMenuButton", "Button")
	t.set_font("font", "MainMenuButton", FONT_HEADING)
	t.set_font_size("font_size", "MainMenuButton", 24)
	t.set_color("font_color", "MainMenuButton", Palette.BONE.darkened(0.08))
	t.set_color("font_hover_color", "MainMenuButton", Palette.GOLD)
	t.set_color("font_focus_color", "MainMenuButton", Palette.GOLD)
	t.set_color("font_hover_pressed_color", "MainMenuButton", Palette.GOLD.lightened(0.2))
	t.set_color("font_pressed_color", "MainMenuButton", Palette.GOLD.lightened(0.2))
	t.set_color("font_disabled_color", "MainMenuButton", Palette.DISABLED_TEXT)
	var bare := _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, Vector2(22, 6))
	var marked := _box(Color(Palette.GOLD, 0.10), Palette.GOLD, 0, 0, Vector2(22, 6))
	marked.border_width_left = 3
	for state in ["normal", "disabled", "pressed"]:
		t.set_stylebox(state, "MainMenuButton", bare)
	t.set_stylebox("hover", "MainMenuButton", marked)
	t.set_stylebox("hover_pressed", "MainMenuButton", marked)
	t.set_stylebox("focus", "MainMenuButton", marked)
	t.set_constant("h_separation", "MainMenuButton", 0)

	# Panels
	var panel := _box(Color(Palette.OBSIDIAN, 0.94), Palette.ASHEN, 1, 4, Vector2(28, 24))
	panel.shadow_color = Color(0, 0, 0, 0.5)
	panel.shadow_size = 18
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	# Tabs
	t.set_font("font", "TabContainer", FONT_HEADING)
	t.set_font_size("font_size", "TabContainer", 18)
	t.set_color("font_selected_color", "TabContainer", Palette.GOLD)
	t.set_color("font_unselected_color", "TabContainer", Palette.MUTED_TEXT)
	t.set_color("font_hovered_color", "TabContainer", Palette.BONE)
	var tab_selected := _box(Palette.OBSIDIAN_RAISED, Palette.GOLD, 0, 2, Vector2(18, 8))
	tab_selected.border_width_bottom = 2
	t.set_stylebox("tab_selected", "TabContainer", tab_selected)
	t.set_stylebox("tab_unselected", "TabContainer", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 2, Vector2(18, 8)))
	t.set_stylebox("tab_hovered", "TabContainer", _box(Color(Palette.BONE, 0.05), Color(0, 0, 0, 0), 0, 2, Vector2(18, 8)))
	t.set_stylebox("tab_focus", "TabContainer", _box(Color(0, 0, 0, 0), Palette.GOLD, 1, 2))
	t.set_stylebox("panel", "TabContainer", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, Vector2(4, 16)))

	# Sliders: an iron trough that fills with gold, moved by a ruby
	for part in [["slider", "slider_trough", Color.WHITE], ["grabber_area", "slider_fill", Color.WHITE], ["grabber_area_highlight", "slider_fill", Color(1.2, 1.15, 1.05)]]:
		var bar := StyleBoxTexture.new()
		bar.texture = load("res://assets/ui/kit/%s.png" % part[1])
		bar.texture_margin_left = 12
		bar.texture_margin_right = 12 if part[1] == "slider_trough" else 2
		bar.content_margin_top = 9
		bar.content_margin_bottom = 9
		bar.modulate_color = part[2]
		t.set_stylebox(part[0], "HSlider", bar)
	t.set_stylebox("focus", "HSlider", StyleBoxEmpty.new())
	t.set_icon("grabber", "HSlider", load("res://assets/codex/menu_ui/slider_knob.png"))
	t.set_icon("grabber_highlight", "HSlider", load("res://assets/codex/menu_ui/slider_knob.png"))

	# Check buttons and scroll areas
	t.set_color("font_color", "CheckButton", Palette.BONE)
	for state in ["checked", "checked_disabled"]:
		t.set_icon(state, "CheckButton", load("res://assets/codex/menu_ui/check_on.png"))
	for state in ["unchecked", "unchecked_disabled"]:
		t.set_icon(state, "CheckButton", load("res://assets/codex/menu_ui/check_off.png"))
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(state, "CheckButton", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 1, 3))
	t.set_stylebox("focus", "CheckButton", _box(Color(0, 0, 0, 0), Palette.GOLD, 1, 3))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	return t


static func _named_button(t: Theme, kind: Array) -> void:
	var gold := Color(0.80, 0.62, 0.32)
	var ruby := Color(0.72, 0.16, 0.16)
	if kind[0] != "Button":
		t.set_type_variation(kind[0], "Button")
		t.set_font("font", kind[0], FONT_HEADING)
		t.set_font_size("font_size", kind[0], 18)
		t.set_color("font_outline_color", kind[0], Color(0, 0, 0, 0.7))
		t.set_constant("outline_size", kind[0], 4)
	var lit: Color = kind[1].lightened(0.25) if kind[0] == "PrimaryButton" else gold
	t.set_stylebox("normal", kind[0], PlateBox.create(kind[4], ButtonBox.create(kind[1], kind[2], kind[3]), kind[5] if kind.size() > 5 else Color.WHITE))
	t.set_stylebox("disabled", kind[0], PlateBox.create(kind[4],
		ButtonBox.create(Color(0.25, 0.25, 0.27), Color(0.06, 0.06, 0.075), Color(0.13, 0.13, 0.15)), Color(0.42, 0.42, 0.45)))
	for state in ["pressed", "hover_pressed"]:
		t.set_stylebox(state, kind[0], PlateBox.create(kind[4], ButtonBox.create(gold.darkened(0.15), kind[2].darkened(0.4), ruby), Color(0.72, 0.7, 0.68)))
	for state in ["hover", "focus"]:
		t.set_stylebox(state, kind[0], PlateBox.create(kind[4],
			ButtonBox.create(lit, kind[2].lightened(0.06), ruby.lightened(0.15), 1.0), Color(1.22, 1.18, 1.12), 1.0))


static var _oak: Theme


## The same controls in plain light wood, for the pause menu and the settings:
## no iron, a thin frame. Set as the `theme` of a window, it changes everything
## inside it.
static func oak() -> Theme:
	if _oak != null:
		return _oak
	var t := Theme.new()
	var iron := Color(0.44, 0.45, 0.48)
	var board := Color(0.17, 0.115, 0.08)
	_named_button(t, ["PrimaryButton", Color(0.80, 0.62, 0.32), board.lightened(0.06), iron, "tree_main"])
	_named_button(t, ["SecondaryButton", iron, board, iron.lightened(0.2), "tree"])
	_named_button(t, ["SlotButton", iron, board, iron, "tree"])
	for kind in ["PrimaryButton", "SecondaryButton", "SlotButton"]:
		t.set_color("font_outline_color", kind, Color(0.05, 0.03, 0.02, 0.92))
		t.set_constant("outline_size", kind, 7)
	t.set_color("font_color", "PrimaryButton", Color(1.0, 0.87, 0.6))
	for state in ["font_focus_color", "font_hover_color"]:
		t.set_color(state, "PrimaryButton", Color(1.0, 0.94, 0.76))
	# the tabs are the same planks: the bright one is open
	var none := StyleBoxEmpty.new()
	for tab in [["tab_selected", "tree_main", Color.WHITE, 0.0], ["tab_unselected", "tree", Color(0.8, 0.8, 0.82), 0.0], ["tab_hovered", "tree", Color(1.15, 1.12, 1.05), 0.0]]:
		var plate := PlateBox.create(tab[1], ButtonBox.create(iron, board, iron), tab[2], tab[3])
		plate.gap = 5.0
		plate.content_margin_left += 9
		plate.content_margin_right += 9
		plate.content_margin_top = 9
		plate.content_margin_bottom = 9
		t.set_stylebox(tab[0], "TabContainer", plate)
	t.set_stylebox("tab_focus", "TabContainer", none)
	t.set_stylebox("panel", "TabContainer", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, Vector2(4, 18)))
	t.set_constant("side_margin", "TabContainer", 0)
	t.set_color("font_selected_color", "TabContainer", Color(1.0, 0.9, 0.66))
	t.set_color("font_unselected_color", "TabContainer", Palette.BONE.darkened(0.12))
	t.set_color("font_outline_color", "TabContainer", Color(0.05, 0.03, 0.02, 0.92))
	t.set_constant("outline_size", "TabContainer", 7)
	var frame := Art.frame("window", 24.0, 32.0)  # the same frame as the bag and the quests
	t.set_stylebox("panel", "PanelContainer", frame if frame != null else TalkFrame.talk(34.0, 28.0))
	_oak = t
	return t


static var _talk: Theme


## The answers in a conversation: rounded planks, honey oak for the main one
## and dark walnut for the rest. Used by DialogueBox alone.
static func talk() -> Theme:
	if _talk != null:
		return _talk
	var t := Theme.new()
	var iron := Color(0.44, 0.45, 0.48)
	var board := Color(0.17, 0.115, 0.08)
	_named_button(t, ["PrimaryButton", iron, board.lightened(0.06), iron, "tree_main"])
	_named_button(t, ["SecondaryButton", iron, board, iron, "tree"])
	for kind in ["PrimaryButton", "SecondaryButton"]:
		t.set_color("font_outline_color", kind, Color(0.05, 0.02, 0.04, 0.92))
		t.set_constant("outline_size", kind, 6)
	t.set_color("font_color", "PrimaryButton", Color(1.0, 0.93, 0.76))
	_talk = t
	return t


static func _label_variation(t: Theme, name: StringName, font: Font, size: int, color: Color) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, font)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)


static func _box(bg: Color, border: Color, border_width := 1, radius := 3, padding := Vector2(16, 8)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = padding.x
	box.content_margin_right = padding.x
	box.content_margin_top = padding.y
	box.content_margin_bottom = padding.y
	return box
