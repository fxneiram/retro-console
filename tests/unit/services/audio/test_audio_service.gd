extends GutTest
## TC-AUD-01, TC-AUD-03, TC-AUD-05, TC-AUD-06 and TC-AUD-08 at the level of the
## service (docs/services/audio.md). The session and shell parts follow with them.

const GAME_SCENE := "res://tests/checks/fixtures/scene_fixture.tscn"
const SHARED_GAME_CUES: Array[StringName] = [&"good", &"bad", &"level_up", &"warning"]
const MAX_UI_SECONDS := 0.150
const MAX_CUE_SECONDS := 0.900
const MAX_CUE_BYTES := 80 * 1024
const MAX_CUE_PEAK := 0.356
const MAX_MUSIC_BYTES := 1024 * 1024

var _settings: Settings
var _call := [false]


func before_each() -> void:
	_settings = Settings.new(FakeLocalStore.new(), [&"es"])
	_call[0] = false


func after_each() -> void:
	for bus: StringName in [&"Master", &"Music", &"Effects"]:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, false)
		AudioServer.set_bus_volume_linear(index, 1.0)


func _service(with_call_source: bool = false) -> AudioService:
	var audio := AudioService.new()
	add_child_autofree(audio)
	if with_call_source:
		audio.setup(_settings, func() -> bool: return _call[0])
	else:
		audio.setup(_settings)
	return audio


func _bus(bus: StringName) -> int:
	return AudioServer.get_bus_index(bus)


func _game(cues: Array[StringName]) -> GameDefinition:
	var definition := GameDefinition.new()
	definition.id = &"test_game"
	definition.scene_path = GAME_SCENE
	definition.sound_cues = cues
	return definition


func _playing(audio: AudioService, prefix: String) -> int:
	var count := 0
	for child in audio.get_children():
		var player := child as AudioStreamPlayer
		if player != null and child.name.begins_with(prefix) and player.playing:
			if not player.stream_paused:
				count += 1
	return count


# TC-AUD-01
func test_levels() -> void:
	_service()
	for bus: StringName in [&"Music", &"Effects"]:
		var other: StringName = &"Effects" if bus == &"Music" else &"Music"
		var other_volume := AudioServer.get_bus_volume_linear(_bus(other))
		var other_mute := AudioServer.is_bus_mute(_bus(other))
		for level in 11:
			if bus == &"Music":
				_settings.music_level = level
			else:
				_settings.effects_level = level
			assert_eq(AudioServer.is_bus_mute(_bus(bus)), level == 0, "%s %d mute" % [bus, level])
			if level > 0:
				assert_almost_eq(
					AudioServer.get_bus_volume_linear(_bus(bus)),
					pow(level / 10.0, 2.0),
					0.0001,
					"%s %d volume" % [bus, level]
				)
			assert_almost_eq(AudioServer.get_bus_volume_linear(_bus(other)), other_volume, 0.0001)
			assert_eq(AudioServer.is_bus_mute(_bus(other)), other_mute)


func test_levels_applied_at_creation() -> void:
	_settings.music_level = 0
	_settings.effects_level = 4
	_service()
	assert_true(AudioServer.is_bus_mute(_bus(&"Music")))
	assert_almost_eq(AudioServer.get_bus_volume_linear(_bus(&"Effects")), 0.16, 0.0001)


# TC-AUD-03
func test_one_voice_per_cue_and_frame_and_six_game_voices() -> void:
	var cues: Array[StringName] = SHARED_GAME_CUES.duplicate()
	cues.append_array([&"run_start", &"run_pause", &"new_record"])
	var audio := _service()
	audio.open_game(_game(cues))
	for i in 8:
		audio.play_game_cue(&"good")
	assert_eq(_playing(audio, "GameVoice"), 1, "8 requests of one cue: one voice")
	audio.stop_game_cues()
	await wait_process_frames(1)
	for cue in cues:
		audio.play_game_cue(cue)
	assert_eq(_playing(audio, "GameVoice"), 6, "7 different cues: 6 voices")


func test_console_cues_use_three_voices() -> void:
	var audio := _service()
	for cue in AudioService.CONSOLE_CUES:
		audio.play_cue(cue)
	assert_eq(_playing(audio, "ConsoleVoice"), 3)


func test_game_cue_without_file_is_silent() -> void:
	var audio := _service()
	audio.open_game(_game([&"no_such_sound"]))
	audio.play_game_cue(&"no_such_sound")
	assert_eq(_playing(audio, "GameVoice"), 0)


func test_undeclared_game_cue_is_a_fault() -> void:
	var audio := _service()
	audio.open_game(_game([&"good"]))
	audio.play_game_cue(&"bad")
	assert_engine_error_count(1)
	assert_eq(_playing(audio, "GameVoice"), 0)


func test_stop_and_close_game() -> void:
	var audio := _service()
	audio.open_game(_game([&"good"]))
	audio.play_game_cue(&"good")
	audio.stop_game_cues()
	assert_eq(_playing(audio, "GameVoice"), 0)
	audio.play_game_cue(&"good")
	audio.close_game()
	assert_eq(_playing(audio, "GameVoice"), 0)
	for child in audio.get_children():
		if child.name.begins_with("GameVoice"):
			assert_null((child as AudioStreamPlayer).stream, "streams released")


func test_music_choice() -> void:
	var audio := _service()
	var library := audio.get_node("LibraryMusic") as AudioStreamPlayer
	var game := audio.get_node("GameMusic") as AudioStreamPlayer
	audio.set_music(AudioService.Music.LIBRARY)
	assert_true(library.playing and not library.stream_paused)
	audio.set_music(AudioService.Music.GAME, true)
	assert_true(library.stream_paused, "library paused, not stopped")
	assert_true(game.playing and not game.stream_paused)
	audio.set_music(AudioService.Music.NONE)
	assert_true(game.stream_paused)
	audio.set_music(AudioService.Music.GAME)
	assert_false(game.stream_paused, "continues")
	assert_true((library.stream as AudioStreamOggVorbis).loop)
	assert_true((game.stream as AudioStreamOggVorbis).loop)


# TC-AUD-05, at the level of the service.
func test_suspend_and_restore() -> void:
	var audio := _service()
	audio.set_music(AudioService.Music.LIBRARY)
	audio.play_cue(&"ui_press")
	audio.suspend()
	assert_true(AudioServer.is_bus_mute(_bus(&"Master")))
	assert_eq(_playing(audio, ""), 0, "no player active")
	audio.set_music(AudioService.Music.GAME)
	audio.play_cue(&"ui_step")
	assert_eq(_playing(audio, ""), 0)
	audio.restore()
	assert_false(AudioServer.is_bus_mute(_bus(&"Master")))
	assert_eq(_playing(audio, "GameMusic"), 1, "the last wanted track")
	assert_eq(_playing(audio, "LibraryMusic"), 0)
	assert_eq(_playing(audio, "ConsoleVoice"), 0, "no old cue")


# TC-AUD-06
func test_call_mutes_and_refuses_cues() -> void:
	var audio := _service(true)
	_call[0] = true
	await wait_process_frames(61)
	assert_true(AudioServer.is_bus_mute(_bus(&"Master")), "muted within 60 frames")
	audio.play_cue(&"ui_press")
	_call[0] = false
	await wait_process_frames(61)
	assert_false(AudioServer.is_bus_mute(_bus(&"Master")), "sound again")
	assert_eq(_playing(audio, "ConsoleVoice"), 0, "no late cue")


func test_call_and_suspend_in_both_orders() -> void:
	var audio := _service(true)
	_call[0] = true
	await wait_process_frames(61)
	audio.suspend()
	_call[0] = false
	audio.restore()
	await wait_process_frames(61)
	assert_false(AudioServer.is_bus_mute(_bus(&"Master")), "neither applies")
	audio.suspend()
	_call[0] = true
	audio.restore()
	await wait_process_frames(61)
	assert_true(AudioServer.is_bus_mute(_bus(&"Master")), "call after the return")
	_call[0] = false
	await wait_process_frames(61)
	assert_false(AudioServer.is_bus_mute(_bus(&"Master")))


func test_without_call_source_on_a_computer_there_is_no_check() -> void:
	var audio := _service()
	assert_true((audio.get_node("CallCheck") as Timer).is_stopped())


# TC-AUD-08, for the console's and the shared game cues; each game checks its own.
func test_sound_files_are_within_the_limits() -> void:
	var cues: Array[StringName] = AudioService.CONSOLE_CUES.duplicate()
	cues.append_array(SHARED_GAME_CUES)
	for cue in cues:
		var path := "res://shared/sounds/%s.wav" % cue
		assert_true(ResourceLoader.exists(path), path)
		var stream := load(path) as AudioStreamWAV
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, path)
		assert_eq(stream.mix_rate, 44_100, path)
		assert_false(stream.stereo, path)
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, path)
		var limit := MAX_UI_SECONDS if String(cue).begins_with("ui_") else MAX_CUE_SECONDS
		assert_lte(stream.get_length(), limit + 0.0001, path)
		assert_lte(FileAccess.get_file_as_bytes(path).size(), MAX_CUE_BYTES, path)
		assert_lte(_peak(stream.data), MAX_CUE_PEAK, path + " peak")
	for track: String in [AudioService.LIBRARY_TRACK, AudioService.GAME_TRACK]:
		var music := load(track) as AudioStreamOggVorbis
		assert_true(music.loop, track)
		assert_between(music.get_length(), 30.0, 60.0, track)
		assert_lte(FileAccess.get_file_as_bytes(track).size(), MAX_MUSIC_BYTES, track)


func _peak(data: PackedByteArray) -> float:
	var top := 0
	for i in range(0, data.size(), 2):
		top = maxi(top, absi(data.decode_s16(i)))
	return top / 32767.0


func test_fake_audio_service_lists_calls() -> void:
	var fake := FakeAudioService.new()
	fake.play_cue(&"ui_press")
	fake.set_music(AudioService.Music.GAME, true)
	assert_eq(fake.cues(), [&"ui_press"] as Array[StringName])
	assert_eq(fake.calls[1], [&"set_music", AudioService.Music.GAME, true])
	fake.free()
