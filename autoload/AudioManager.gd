extends Node
## Music with crossfades, pooled sound effects, and the Music/SFX buses.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const SFX_POOL_SIZE := 8

const SFX := {
	&"ui_hover": preload("res://assets/audio/sfx/ui_hover.wav"),
	&"ui_confirm": preload("res://assets/audio/sfx/ui_confirm.wav"),
	&"ui_back": preload("res://assets/audio/sfx/ui_back.wav"),
	&"ui_start": preload("res://assets/audio/sfx/ui_start.wav"),
	&"swing": preload("res://assets/audio/sfx/swing.wav"),
	&"hit": preload("res://assets/audio/sfx/hit.wav"),
	&"slime_hurt": preload("res://assets/audio/sfx/slime_hurt.wav"),
	&"beast_hurt": preload("res://assets/audio/sfx/beast_hurt.wav"),
	&"enemy_die": preload("res://assets/audio/sfx/enemy_die.wav"),
	&"player_hurt": preload("res://assets/audio/sfx/player_hurt.wav"),
	&"bow": preload("res://assets/audio/sfx/bow.wav"),
	&"cast": preload("res://assets/audio/sfx/cast.wav"),
	&"fire": preload("res://assets/audio/sfx/fire.wav"),
	&"ice": preload("res://assets/audio/sfx/ice.wav"),
	&"heal": preload("res://assets/audio/sfx/heal.wav"),
	&"dodge": preload("res://assets/audio/sfx/dodge.wav"),
	&"pickup": preload("res://assets/audio/sfx/pickup.wav"),
	&"gather": preload("res://assets/audio/sfx/gather.wav"),
	&"quest_accept": preload("res://assets/audio/sfx/quest_accept.wav"),
	&"quest_complete": preload("res://assets/audio/sfx/quest_complete.wav"),
	&"level_up": preload("res://assets/audio/sfx/level_up.wav"),
	&"footstep": preload("res://assets/audio/sfx/footstep.wav"),
}
const MUSIC_MAIN_THEME := "res://assets/audio/music/main_theme.wav"
const MUSIC_GREENFIELD := "res://assets/audio/music/greenfield.wav"

var _music_players: Array[AudioStreamPlayer] = []
var _active_music := 0
var _music_path := ""
var _music_tween: Tween
var _sfx_players: Array[AudioStreamPlayer] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_MUSIC
		add_child(player)
		_music_players.append(player)
	for i in SFX_POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_SFX
		add_child(player)
		_sfx_players.append(player)
	apply_volumes()
	SettingsManager.setting_changed.connect(_on_setting_changed)


func apply_volumes() -> void:
	set_bus_volume(BUS_MASTER, SettingsManager.get_value("audio", "master"))
	set_bus_volume(BUS_MUSIC, SettingsManager.get_value("audio", "music"))
	set_bus_volume(BUS_SFX, SettingsManager.get_value("audio", "sfx"))


func set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.001)


## Crossfades to the track at `path`. Does nothing if it is already playing.
func play_music(path: String, fade := 1.5) -> void:
	_music_path = path
	if DisplayServer.get_name() == "headless":
		return  # nobody can hear it, and headless audio never frees playbacks
	var current := _music_players[_active_music]
	if current.stream and current.stream.resource_path == path and current.playing:
		return
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("Music not found: %s" % path)
		return
	_active_music = 1 - _active_music
	var next := _music_players[_active_music]
	next.stream = stream
	next.volume_db = -40.0
	next.play()
	_fade(next, current, fade)


func stop_music(fade := 1.0) -> void:
	_music_path = ""
	_fade(null, _music_players[_active_music], fade)


func current_music() -> String:
	return _music_path


func play_sfx(id: StringName, pitch_variance := 0.0) -> void:
	var stream: AudioStream = SFX.get(id)
	if stream == null:
		push_warning("Unknown sound effect: %s" % id)
		return
	if DisplayServer.get_name() == "headless":
		return  # nothing to hear, and a sound still playing at exit leaks
	var player := _free_sfx_player()
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	player.play()


## Gives a button the shared menu feel: hovering with the mouse focuses it,
## focus plays a soft tick, and pressing plays `press_sound`.
func wire_button(button: BaseButton, press_sound: StringName = &"ui_confirm") -> void:
	button.mouse_entered.connect(func() -> void:
		if not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus())
	button.focus_entered.connect(func() -> void: play_sfx(&"ui_hover", 0.04))
	if press_sound != &"":
		button.pressed.connect(func() -> void: play_sfx(press_sound))


func _fade(fade_in: AudioStreamPlayer, fade_out: AudioStreamPlayer, duration: float) -> void:
	if _music_tween and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	if fade_in:
		_music_tween.tween_property(fade_in, "volume_db", 0.0, duration)
	if fade_out and fade_out.playing and fade_out != fade_in:
		_music_tween.tween_property(fade_out, "volume_db", -40.0, duration)
		_music_tween.chain().tween_callback(fade_out.stop)


func _free_sfx_player() -> AudioStreamPlayer:
	for player in _sfx_players:
		if not player.playing:
			return player
	return _sfx_players[0]


func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, BUS_MASTER)


func _on_setting_changed(section: String, _key: String, _value: Variant) -> void:
	if section == "audio":
		apply_volumes()


func _exit_tree() -> void:
	# Release streams so quitting mid-song leaves nothing behind.
	for player in _music_players + _sfx_players:
		player.stop()
		player.stream = null
