class_name AudioService
extends Node
## Owns every audio player and is the only component that calls AudioServer
## (docs/services/audio.md). It never decides that something deserves a sound; Shell
## and GameSession ask. Sound can fail or be absent without any other effect.

enum Music { NONE, LIBRARY, GAME }

const CONSOLE_CUES: Array[StringName] = [
	&"ui_press",
	&"ui_step",
	&"ui_back",
	&"ui_error",
	&"run_start",
	&"run_pause",
	&"count_step",
	&"run_over",
	&"new_record",
]
const SHARED_SOUNDS := "res://shared/sounds"
const LIBRARY_TRACK := "res://shared/music/library_theme.ogg"
const GAME_TRACK := "res://shared/music/game_theme.ogg"
const CONSOLE_VOICES := 3
const GAME_VOICES := 6
const CALL_CHECK_SECONDS := 1.0
const MODE_NORMAL := 0

var _settings: Settings
var _call_active: Callable
var _master := 0
var _music_bus := 0
var _effects_bus := 0

var _console_voices: Array[AudioStreamPlayer] = []
var _game_voices: Array[AudioStreamPlayer] = []
var _library_music: AudioStreamPlayer
var _game_music: AudioStreamPlayer
var _call_timer: Timer

var _console_streams: Dictionary[StringName, AudioStream] = {}
var _game_streams: Dictionary[StringName, AudioStream] = {}
var _declared_game_cues: Dictionary[StringName, bool] = {}
## Frame in which each cue was last requested, per group.
var _console_frames: Dictionary[StringName, int] = {}
var _game_frames: Dictionary[StringName, int] = {}

var _wanted := Music.NONE
var _started: Dictionary[Music, bool] = {}
var _suspended := false
var _in_call := false


## [param call_active] returns whether a call is ringing or active. Without it, the
## service reads Android's audio mode, and on a computer there is no call.
func setup(settings: Settings, call_active: Callable = Callable()) -> void:
	_settings = settings
	_master = AudioServer.get_bus_index(&"Master")
	_music_bus = AudioServer.get_bus_index(&"Music")
	_effects_bus = AudioServer.get_bus_index(&"Effects")
	for i in CONSOLE_VOICES:
		_console_voices.append(_player("ConsoleVoice%d" % i, &"Effects"))
	for i in GAME_VOICES:
		_game_voices.append(_player("GameVoice%d" % i, &"Effects"))
	_library_music = _player("LibraryMusic", &"Music")
	_library_music.stream = load(LIBRARY_TRACK)
	_game_music = _player("GameMusic", &"Music")
	_game_music.stream = load(GAME_TRACK)
	for cue in CONSOLE_CUES:
		_console_streams[cue] = load(SHARED_SOUNDS.path_join(cue + ".wav"))
	_apply_level(_music_bus, _settings.music_level)
	_apply_level(_effects_bus, _settings.effects_level)
	_settings.changed.connect(_on_settings_changed)
	_call_active = call_active
	if not _call_active.is_valid() and Engine.has_singleton("AndroidRuntime"):
		_call_active = _android_call_active
	_call_timer = Timer.new()
	_call_timer.name = "CallCheck"
	_call_timer.wait_time = CALL_CHECK_SECONDS
	_call_timer.timeout.connect(_check_call)
	# Starts when the timer enters the tree, so setup also works before App adds the
	# service (step 6 of the initialization order).
	_call_timer.autostart = _call_active.is_valid()
	add_child(_call_timer)


## A cue of the console.
func play_cue(cue: StringName) -> void:
	if not _console_streams.has(cue):
		assert(false, "unknown console cue %s" % cue)
		return
	_play(_console_voices, _console_frames, cue, _console_streams[cue])


func set_music(track: Music, restart: bool = false) -> void:
	if track == _wanted and not restart:
		return
	_wanted = track
	if restart:
		_started.erase(track)
	if not _suspended:
		_apply_music()


## Loads the cues that [param definition] declares: the game's own file, otherwise the
## shared one.
func open_game(definition: GameDefinition) -> void:
	close_game()
	var own := definition.scene_path.get_base_dir().path_join("sounds")
	for cue in definition.sound_cues:
		_declared_game_cues[cue] = true
		for folder: String in [own, SHARED_SOUNDS]:
			var path := folder.path_join(cue + ".wav")
			if ResourceLoader.exists(path):
				_game_streams[cue] = load(path)
				break
		if not _game_streams.has(cue):
			printerr("AudioService: no file for the cue %s of %s" % [cue, definition.id])


func play_game_cue(cue: StringName) -> void:
	if not _declared_game_cues.has(cue):
		assert(false, "undeclared game cue %s" % cue)
		return
	if _game_streams.has(cue):
		_play(_game_voices, _game_frames, cue, _game_streams[cue])


func stop_game_cues() -> void:
	for voice in _game_voices:
		voice.stop()


## Stops the cues of the open game and releases their streams.
func close_game() -> void:
	stop_game_cues()
	for voice in _game_voices:
		voice.stream = null
	_game_streams.clear()
	_declared_game_cues.clear()
	_game_frames.clear()


## Foreground lost: mute, stop every cue, pause the music.
func suspend() -> void:
	if _suspended:
		return
	_suspended = true
	_update_master()
	for voice in _console_voices + _game_voices:
		voice.stop()
	_library_music.stream_paused = true
	_game_music.stream_paused = true
	_call_timer.stop()


## Foreground gained: continue the track wanted now. Cues are not kept.
func restore() -> void:
	if not _suspended:
		return
	_suspended = false
	_update_master()
	_apply_music()
	if _call_active.is_valid():
		_call_timer.start()


## A level of 0 to 10 becomes the linear volume (level / 10)²; 0 mutes the bus.
static func volume_for_level(level: int) -> float:
	return pow(level / 10.0, 2.0)


func _play(
	voices: Array[AudioStreamPlayer],
	frames: Dictionary[StringName, int],
	cue: StringName,
	stream: AudioStream
) -> void:
	if _suspended or _in_call:
		return
	var frame := Engine.get_process_frames()
	if frames.get(cue, -1) == frame:
		return
	for voice in voices:
		if not voice.playing:
			frames[cue] = frame
			voice.stream = stream
			voice.play()
			return


func _apply_music() -> void:
	var players := {Music.LIBRARY: _library_music, Music.GAME: _game_music}
	for track: Music in players:
		var player: AudioStreamPlayer = players[track]
		if track != _wanted:
			player.stream_paused = true
			continue
		if not _started.get(track, false):
			_started[track] = true
			player.stream_paused = false
			player.play(0.0)
		elif not player.playing:
			player.stream_paused = false
			player.play(player.get_playback_position())
		else:
			player.stream_paused = false


func _apply_level(bus: int, level: int) -> void:
	AudioServer.set_bus_mute(bus, level == 0)
	if level > 0:
		AudioServer.set_bus_volume_linear(bus, volume_for_level(level))


func _update_master() -> void:
	AudioServer.set_bus_mute(_master, _suspended or _in_call)


func _check_call() -> void:
	var active: bool = _call_active.call()
	if active == _in_call:
		return
	_in_call = active
	_update_master()


func _on_settings_changed(field: StringName) -> void:
	if field == &"music_level":
		_apply_level(_music_bus, _settings.music_level)
	elif field == &"effects_level":
		_apply_level(_effects_bus, _settings.effects_level)


func _player(node_name: String, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = node_name
	player.bus = bus
	add_child(player)
	return player


# AudioManager.getMode() through the engine's AndroidRuntime; no permission needed.
func _android_call_active() -> bool:
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	if runtime == null:
		return false
	var context: Object = runtime.call("getApplicationContext")
	if context == null:
		return false
	var manager: Object = context.call("getSystemService", "audio")
	if manager == null:
		return false
	return int(manager.call("getMode")) != MODE_NORMAL
