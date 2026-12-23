extends MenuScreen
## The settings as a screen of their own, opened from the title.


func _ready() -> void:
	UIBuild.background(self, 0.6)
	var box := UIBuild.centered_panel(self, Vector2(700, 440))
	box.add_child(UIBuild.label("Settings", &"HeadingLabel"))
	box.add_child(SettingsTabs.new())
	back_button = UIBuild.footer(box)
	super._ready()
