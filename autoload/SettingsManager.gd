extends Node
## Stores player settings in a ConfigFile and applies display settings.
## Other managers read their own sections (AudioManager: "audio",
## InputManager: "controls") and listen to `setting_changed`.

signal setting_changed(section: String, key: String, value: Variant)

const DEFAULT_PATH := "user://settings.cfg"
const DEFAULTS := {
	"audio": {"master": 0.8, "music": 1.0, "sfx": 0.8, "voice": 0.9, "theme": 1, "muted": false},
	"game": {"screen_shake": 1.0, "hit_stop": true, "reduce_motion": false, "autosave": true, "buttons_folded": false},
	"display": {"fullscreen": false, "vsync": true},
}

## Tests point this at a scratch file so they never touch real settings.
var path := DEFAULT_PATH
var _cfg := ConfigFile.new()


func _ready() -> void:
	load_settings()
	apply_display()


func load_settings() -> void:
	_cfg = ConfigFile.new()
	var err := _cfg.load(path)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		push_warning("Settings file could not be read (%s). Using defaults." % error_string(err))
		_cfg = ConfigFile.new()


func save_settings() -> void:
	var err := _cfg.save(path)
	if err != OK:
		push_warning("Settings could not be saved (%s)." % error_string(err))


func get_value(section: String, key: String, fallback: Variant = null) -> Variant:
	if _cfg.has_section_key(section, key):
		return _cfg.get_value(section, key)
	return DEFAULTS.get(section, {}).get(key, fallback)


## True when the player asked for less motion: nothing shakes, and the title
## picture stands still.
func calm() -> bool:
	return get_value("game", "reduce_motion")


func set_value(section: String, key: String, value: Variant, persist := true) -> void:
	_cfg.set_value(section, key, value)
	if persist:
		save_settings()
	if section == "display":
		apply_display()
	setting_changed.emit(section, key, value)


func get_section_keys(section: String) -> PackedStringArray:
	if not _cfg.has_section(section):
		return PackedStringArray()
	return _cfg.get_section_keys(section)


func erase_value(section: String, key: String) -> void:
	if _cfg.has_section_key(section, key):
		_cfg.erase_section_key(section, key)
		save_settings()


func erase_section(section: String) -> void:
	if _cfg.has_section(section):
		_cfg.erase_section(section)
		save_settings()


func apply_display() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var fullscreen: bool = get_value("display", "fullscreen")
	var vsync: bool = get_value("display", "vsync")
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
