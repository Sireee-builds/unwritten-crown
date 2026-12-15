extends MenuScreen
## Placeholder reached from New Game. Phase 2 replaces this with the full
## character creator: name, appearance, searchable classes and traits.


func _ready() -> void:
	UIBuild.background(self, 0.55)
	var box := UIBuild.centered_panel(self, Vector2(640, 0))
	box.add_child(UIBuild.label("Character Creation", &"HeadingLabel"))
	box.add_child(UIBuild.label("Coming in Phase 2", &"GoldLabel"))
	box.add_child(UIBuild.label(
		"Your story begins in a poor countryside settlement. Here you will name your "
		+ "character, choose how they look, search the five classes (Warrior, Archer, "
		+ "Mage, Assassin and Paladin) and pick two personality traits.", &"", true))
	box.add_child(UIBuild.label("Press Esc or Back to return to the main menu.", &"MutedLabel", true))
	back_button = UIBuild.footer(box)
	super._ready()
	back_button.grab_focus()
