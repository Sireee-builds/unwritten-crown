extends Node
## Music with crossfades, pooled sound effects, and the Music/SFX buses.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const SFX_POOL_SIZE := 20
const BUS_VOICE := &"Voice"
## Sword swings take turns (never the same one twice running).
const SWINGS := [
	preload("res://assets/audio/sfx/swing_1.wav"),
	preload("res://assets/audio/sfx/swing_2.wav"),
	preload("res://assets/audio/sfx/swing_3.wav"),
	preload("res://assets/audio/sfx/swing_4.wav"),
]
## How far the music dips while someone speaks.
const DUCK_DB := -7.0
## Spoken lines: a higher number interrupts a lower one.
const VOICE_PRIORITY := {"attack": 0, "dodge": 0, "hurt": 1, "ability": 2, "talk": 2, "level_up": 3, "defeat": 4}

const SFX := {
	&"ui_hover": preload("res://assets/audio/sfx/ui_hover.wav"),
	&"ui_confirm": preload("res://assets/audio/sfx/ui_confirm.wav"),
	&"ui_back": preload("res://assets/audio/sfx/ui_back.wav"),
	&"ui_start": preload("res://assets/audio/sfx/ui_start.wav"),
	&"swing": preload("res://assets/audio/sfx/swing.wav"),
	&"hit": preload("res://assets/audio/sfx/hit.wav"),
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
	&"equip": preload("res://assets/audio/sfx/equip.wav"),
	&"bag": preload("res://assets/audio/sfx/bag.wav"),
	&"coin": preload("res://assets/audio/sfx/coin.wav"),
	&"horn": preload("res://assets/audio/sfx/horn.wav"),
	&"anvil": preload("res://assets/audio/sfx/anvil.wav"),
	&"shop_bell": preload("res://assets/audio/sfx/shop_bell.wav"),
	&"gate": preload("res://assets/audio/sfx/gate.wav"),
	&"chest": preload("res://assets/audio/sfx/chest.wav"),
	&"mine": preload("res://assets/audio/sfx/mine.wav"),
	&"slam": preload("res://assets/audio/sfx/slam.wav"),
	&"shockwave": preload("res://assets/audio/sfx/shockwave.wav"),
	&"charge": preload("res://assets/audio/sfx/charge.wav"),
	&"portal": preload("res://assets/audio/sfx/portal.wav"),
	&"portal_wake": preload("res://assets/audio/sfx/portal_wake.wav"),
}
## How many takes there are of each creature sound.
const CREATURES := {"beast_call": 5, "beast_hurt": 3, "wolf_call": 5, "wolf_hurt": 4,
	"slime_call": 3, "slime_hurt": 4, "goblin_call": 4, "goblin_hurt": 4}
## The same for what is only fetched when it is needed (tools/process_valedorn.py):
## the voices and attacks of the kingdom's monsters, and the skills of a grown mage.
const FOE_SOUNDS := {"men_call": 6, "men_hurt": 6, "orc_call": 4, "orc_hurt": 5, "troll_call": 4, "troll_hurt": 4,
	"undead_call": 5, "undead_hurt": 5, "demon_call": 4, "demon_hurt": 5, "spirit_call": 4, "spirit_hurt": 3,
	"crow_call": 4, "crow_hurt": 3, "crawler_call": 4, "crawler_hurt": 3, "stone_call": 4, "stone_hurt": 3,
	"banshee_roar": 3, "king_roar": 3, "chief_roar": 3, "tyrant_roar": 3, "fire_breath": 4, "stone_slam": 3, "acid_spit": 3, "heavy_axe": 4, "dark_spell": 4, "lava_blast": 4}
const SKILL_SOUNDS := {"lightning": 3, "ice_shatter": 4, "crystal": 4, "star_blast": 3, "beam": 2, "soul_drain": 3, "bone_snap": 5, "ghost_whisper": 3,
	"star_fall": 4, "frost_ring": 3, "dragon_wall": 3, "power_up": 3, "curse_growl": 3, "soul_burst": 4, "gate_rise": 3}
## These go on for a while: one at a time.
const LONG_BREATHS := ["ghost_whisper", "banshee_roar", "king_roar", "chief_roar", "tyrant_roar"]
## The background tunes the player picks from in the settings.
const THEMES := ["res://assets/audio/music/theme_1.ogg", "res://assets/audio/music/theme_2.ogg"]

var _music_players: Array[AudioStreamPlayer] = []
var _active_music := 0
var _music_path := ""
var _music_tween: Tween
var _sfx_players: Array[AudioStreamPlayer] = []
var _voice: AudioStreamPlayer
var last_line := ""  # what somebody said last in a window
var _voice_priority := 0
var _others: AudioStreamPlayer  # soldiers and bosses: the hero's shouts do not cut them off
var _birds: AudioStreamPlayer  # one bird at a time, softly
var _voice_cache: Dictionary = {}
var _last_variant: Dictionary = {}
var _duck := 0.0
var _page: JavaScriptObject
var _page_volume := -1.0
var _creature_quiet: Dictionary = {}  # when each creature sound may play again
var _hold_music := true  # whether the music makes room for the one who speaks out in the world
var heard: Dictionary = {}  # how often each take sound was asked for (the tests look at it)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_page = _page_music()
	# The channels come from default_bus_layout.tres. Adding them from code makes
	# the browser build wire them in a circle, and nothing is ever heard.
	_voice = AudioStreamPlayer.new()
	_voice.bus = BUS_VOICE
	add_child(_voice)
	_others = AudioStreamPlayer.new()
	_others.bus = BUS_VOICE
	add_child(_others)
	_birds = AudioStreamPlayer.new()
	_birds.bus = BUS_SFX
	add_child(_birds)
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
	set_bus_volume(BUS_VOICE, SettingsManager.get_value("audio", "voice"))
	_apply_duck(_duck)
	if SettingsManager.get_value("audio", "muted"):
		AudioServer.set_bus_mute(0, true)


func set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(index, linear <= 0.001)


## Which of THEMES the player has chosen.
func theme_index() -> int:
	return clampi(int(SettingsManager.get_value("audio", "theme")) - 1, 0, THEMES.size() - 1)


## Plays the chosen background tune. It carries on from screen to screen.
func play_theme(fade := 1.5) -> void:
	play_music(THEMES[theme_index()], fade)


## Crossfades to the track at `path`. Does nothing if it is already playing.
func play_music(path: String, fade := 1.5) -> void:
	_music_path = path
	if DisplayServer.get_name() == "headless":
		return  # nobody can hear it, and headless audio never frees playbacks
	if _page != null:
		_page.play(path.get_file().get_basename(), fade)
		return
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
	if _page != null:
		_page.stop(fade)
		return
	_fade(null, _music_players[_active_music], fade)


func current_music() -> String:
	return _music_path


## How far the song has come, in seconds; -1 when nobody can tell. The contest at the ball
## keeps to its beat.
func song_time() -> float:
	if DisplayServer.get_name() == "headless" or _music_path == "":
		return -1.0
	if _page != null:
		return float(_page.at())
	var p := _music_players[_active_music]
	return p.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() if p.playing else -1.0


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


## A creature's "call" (it is about to strike) or "hurt" cry. Creatures share
## recordings at their own pitch, and a pack does not all cry out at once.
func play_creature(voice: String, kind: String, pitch := 1.0) -> bool:
	var key := voice + "_" + kind
	var count: int = CREATURES.get(key, FOE_SOUNDS.get(key, 0))
	if count == 0:
		push_warning("Unknown creature sound: %s" % key)
		return false
	var now := Time.get_ticks_msec()
	if now < int(_creature_quiet.get(key, 0)):
		return false
	_creature_quiet[key] = now + (350 if kind == "call" else 130)
	var path := take_path(key, _variant(key, count) + 1)
	if DisplayServer.get_name() == "headless":
		return ResourceLoader.exists(path)
	return _play_take(path, pitch) != null


func take_path(key: String, n: int) -> String:
	return "res://assets/%s/%s_%d.wav" % ["foes/sounds" if FOE_SOUNDS.has(key) else "audio/sfx/skills" if SKILL_SOUNDS.has(key) else "audio/sfx/creatures", key, n]


## One of the takes of a FOE_SOUNDS or SKILL_SOUNDS sound, never the same twice
## running. Many at one moment sound as one. `instead` is heard while the takes are
## still on their way over the net. Returns the player, to be able to `hush` it.
func play_take(key: String, pitch := 1.0, instead := &"") -> AudioStreamPlayer:
	var count: int = FOE_SOUNDS.get(key, SKILL_SOUNDS.get(key, 0))
	if count == 0:
		push_warning("Unknown sound: %s" % key)
		return null
	var now := Time.get_ticks_msec()
	if now < int(_creature_quiet.get(key, 0)):
		return null
	_creature_quiet[key] = now + (1500 if key in LONG_BREATHS else 90)
	heard[key] = int(heard.get(key, 0)) + 1
	if DisplayServer.get_name() == "headless":
		return null
	var player := _play_take(take_path(key, _variant(key, count) + 1), pitch)
	if player == null and instead != &"":
		play_sfx(instead, 0.1)
	return player


func _play_take(path: String, pitch: float) -> AudioStreamPlayer:
	if not _voice_cache.has(path):
		if not ResourceLoader.exists(path):
			return null
		_voice_cache[path] = load(path)
	var player := _free_sfx_player()
	player.stream = _voice_cache[path]
	player.pitch_scale = pitch * randf_range(0.95, 1.05)
	player.play()
	return player


const GUILD_ONES := ["wind_shot", "dawnlight", "falcon_cry", "falcon_dive", "lion_dome", "barrel_fuse", "barrel_bang"]  # sounds of the guild with one take


## The adventurers of the guild: their weapons ("dagger" has four takes) and their
## cries ("garrick_cry" has two, "garrick_hurt" one).
func play_guild(what: String, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now < int(_creature_quiet.get("guild_" + what, 0)):
		return
	_creature_quiet["guild_" + what] = now + 60
	heard[what] = int(heard.get(what, 0)) + 1
	if DisplayServer.get_name() == "headless":
		return
	var path := "res://assets/audio/guild/%s" % what
	if what.ends_with("_cry"):
		path += "_%d.ogg" % (_variant(what, 2) + 1)
	elif what.ends_with("_hurt"):
		path += ".ogg"
	else:
		path += ".wav" if what in GUILD_ONES else "_%d.wav" % (_variant(what, 4) + 1)
	_play_take(path, pitch)


## Fades out a sound that has nothing to belong to any more.
func hush(player: AudioStreamPlayer, stream: AudioStream) -> void:
	if player == null or player.stream != stream or not player.playing:
		return
	var t := create_tween()
	t.tween_property(player, "volume_db", -40.0, 0.2)
	t.tween_callback(func() -> void:
		if player.stream == stream:
			player.stop()
		player.volume_db = 0.0)


## Picks one of `count` takes, never the one picked last time for `key`.
func _variant(key: String, count: int) -> int:
	var i := randi() % count
	if i == int(_last_variant.get(key, -1)):
		i = (i + 1) % count
	_last_variant[key] = i
	return i


## A bird's call, or the beat of its "wings" as it takes off (tools/gen_birds_sfx.py).
## `loudness` 1 is right beside the hero, and soft even so.
func play_bird(kind: String, loudness := 1.0) -> bool:
	var path := "res://assets/audio/sfx/birds/%s_%d.wav" % [kind, _variant("bird_" + kind, 3) + 1]
	if loudness <= 0.02 or _birds.playing or not ResourceLoader.exists(path):
		return false
	heard[kind] = int(heard.get(kind, 0)) + 1
	if DisplayServer.get_name() == "headless":
		return true
	if not _voice_cache.has(path):
		_voice_cache[path] = load(path)
	_birds.stream = _voice_cache[path]
	_birds.volume_db = linear_to_db(clampf(loudness, 0.0, 1.0) * 0.42)
	_birds.pitch_scale = randf_range(0.94, 1.06)
	_birds.play()
	return true


## Stepping into a portal: each has its own sound (tools/gen_portal_sfx.py).
func play_portal(id: String) -> bool:
	var path := "res://assets/audio/sfx/portals/%s.wav" % id
	if not ResourceLoader.exists(path):
		return false
	heard["portal_" + id] = int(heard.get("portal_" + id, 0)) + 1
	if DisplayServer.get_name() != "headless":
		_play_take(path, 1.0)
	return true


func play_swing() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var player := _free_sfx_player()
	player.stream = SWINGS[_variant("swing", SWINGS.size())]
	player.pitch_scale = randf_range(0.93, 1.07)
	player.play()


## The path of a spoken line, for "m" or "f". Attack and hurt lines have takes.
func voice_path(voice: String, line: String) -> String:
	var file := line
	if line == "attack":
		file = "attack%d" % (_variant("attack", 8) + 1)
	elif line == "hurt":
		file = "hurt%d" % (_variant("hurt", 2) + 1)
	return "res://assets/audio/voice/%s/%s.wav" % [voice, file]


## Speaks a line unless something more important is being said. `kind` is a
## VOICE_PRIORITY key. Returns true if the line was taken up.
func play_voice(voice: String, line: String, kind := "ability") -> bool:
	var priority: int = VOICE_PRIORITY.get(kind, 0)
	if _voice.playing and priority < _voice_priority:
		return false
	if _voice.playing and priority == 0:
		return false  # shouts never cut each other off
	return _speak(voice_path(voice, line), priority)


func _npc_path(clip: String) -> String:
	if clip.begins_with("guild_"):
		return "res://assets/audio/guild/%s.ogg" % clip.trim_prefix("guild_")
	return "res://assets/%s/%s.ogg" % ["kingdom_folk/voice" if clip.begins_with("val_") else "audio/voice/npc", clip]


func is_recorded(clip: String) -> bool:
	return ResourceLoader.exists(_npc_path(clip))


## A line in a conversation: "mother_3", "tax_captain_halt".
func play_npc_line(clip: String) -> bool:
	last_line = clip
	return _speak(_npc_path(clip), VOICE_PRIORITY.talk)


## Someone out in the world speaks, more quietly from further off. Nobody
## talks over another unless `now`. Returns how long the line takes, or 0. The
## music steps back for it, but not for a mere word in the street.
func say_aloud(clip: String, distance := 0.0, now := false, reach := 420.0, small := false) -> float:
	if not ResourceLoader.exists(_npc_path(clip)):
		push_warning("No recording: %s" % clip)
		return 0.0
	if distance > reach or (_others.playing and not now):
		return 0.0
	var stream: AudioStream = load(_npc_path(clip))
	if DisplayServer.get_name() != "headless":
		_others.stream = stream
		_others.volume_db = linear_to_db(lerpf(1.0, 0.25, clampf(distance / reach, 0.0, 1.0)))
		_others.play()
		_hold_music = not small
	return stream.get_length()


## Whether nobody out in the world is speaking.
func is_quiet() -> bool:
	return not _others.playing


func stop_voice() -> void:
	_voice.stop()


## Whoever is calling out in the world falls silent: a window with other words opens.
func hush_street() -> void:
	_others.stop()


func _speak(path: String, priority: int) -> bool:
	if not ResourceLoader.exists(path):
		return false
	_voice_priority = priority
	if DisplayServer.get_name() == "headless":
		return true
	if not _voice_cache.has(path):
		_voice_cache[path] = load(path)
	_voice.stream = _voice_cache[path]
	_voice.pitch_scale = randf_range(0.97, 1.03) if priority == 0 else 1.0
	_voice.play()
	return true


## On the web the page plays the music (tools/pack_vercel.py): the engine would
## unpack a whole song before its first note, which holds up a phone for seconds.
func _page_music() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("gameMusic") if OS.has_feature("web") else null


func _tell_page() -> void:
	var bus := AudioServer.get_bus_index(BUS_MUSIC)
	var loud := db_to_linear(AudioServer.get_bus_volume_db(0) + AudioServer.get_bus_volume_db(bus))
	if AudioServer.is_bus_mute(0) or AudioServer.is_bus_mute(bus):
		loud = 0.0
	if not is_equal_approx(loud, _page_volume):
		_page_volume = loud
		_page.volume(loud)


func _process(delta: float) -> void:
	if _page != null:
		_tell_page()
	# Duck the music under speech (not the player's slider: added on top of it).
	var speaking := _voice != null and ((_voice.playing and _voice_priority >= 2) or (_others.playing and _hold_music))
	var target := DUCK_DB if speaking else 0.0
	if _duck != target:
		_apply_duck(move_toward(_duck, target, delta * 30.0))


func _apply_duck(db: float) -> void:
	_duck = db
	var index := AudioServer.get_bus_index(BUS_MUSIC)
	if index >= 0:
		var slider: float = SettingsManager.get_value("audio", "music")
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(slider, 0.0001)) + db)


## Gives a button the shared menu feel: hovering with the mouse focuses it,
## silently, and pressing plays `press_sound`.
func wire_button(button: BaseButton, press_sound: StringName = &"ui_confirm") -> void:
	button.mouse_entered.connect(func() -> void:
		if not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			button.grab_focus())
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


func _on_setting_changed(section: String, key: String, _value: Variant) -> void:
	if section == "audio":
		apply_volumes()
		if key == "theme":
			play_theme(0.8)


func _exit_tree() -> void:
	# Release streams so quitting mid-song leaves nothing behind.
	_voice_cache.clear()
	for player in _music_players + _sfx_players + [_voice, _others]:
		player.stop()
		player.stream = null
