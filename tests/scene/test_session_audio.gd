extends GutTest
## The session's rows of TC-AUD-02 (which music plays when) and TC-AUD-09 (one cue for
## each action) with FakeAudioService (docs/services/audio.md#which-music-plays-when,
## docs/design/interactions.md#cues-of-the-console).

const M := AudioService.Music

var _rig: SessionRig


func before_each() -> void:
	FakeGame.reset()
	_rig = SessionRig.new()
	add_child_autofree(_rig)


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()
	await _frames(1)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


## The calls made since [param from], without the names of the arguments.
func _since(from: int) -> Array:
	return _rig.audio.calls.slice(from)


func _cues_since(from: int) -> Array:
	return (
		_since(from)
		. filter(func(c: Array) -> bool: return c[0] == &"play_cue")
		. map(func(c: Array) -> StringName: return c[1])
	)


# TC-AUD-02, the rows of the session.
func test_music_of_each_state() -> void:
	_rig.open()
	assert_eq(
		_rig.audio.calls.slice(0, 2), [[&"set_music", M.NONE, false], [&"open_game", &"fake_game"]]
	)
	await _frames(2)
	var mark := _rig.audio.calls.size()
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	assert_has(_since(mark), [&"set_music", M.GAME, true], "a new run starts the track at 0")
	mark = _rig.audio.calls.size()
	_rig.hud().pause_pressed.emit()
	assert_has(_since(mark), [&"set_music", M.NONE, false], "silence in Paused")
	assert_has(_since(mark), [&"stop_game_cues"])
	await _frames(2)
	mark = _rig.audio.calls.size()
	(_rig.screen() as PauseScreen).resume_pressed.emit()
	await _frames(122)
	assert_has(_since(mark), [&"set_music", M.GAME, false], "after a pause, from where it stopped")
	_rig.hud().pause_pressed.emit()
	await _frames(2)
	mark = _rig.audio.calls.size()
	(_rig.screen() as PauseScreen).restart_pressed.emit()
	assert_has(_since(mark), [&"set_music", M.GAME, true], "after Restart, at 0")
	mark = _rig.audio.calls.size()
	FakeGame.latest().finish(2)
	await _frames(1)
	assert_has(_since(mark), [&"set_music", M.NONE, false], "silence in Ending and Result")
	await _frames(32)
	mark = _rig.audio.calls.size()
	(_rig.screen() as ResultScreen).library_pressed.emit()
	assert_eq(_since(mark), [[&"close_game"]], "cues released on entering CLOSED")


# TC-AUD-09, the rows that GameSession requests.
func test_one_cue_for_each_action() -> void:
	_rig.records.submit(&"fake_game", 1)
	_rig.open()
	await _frames(2)
	var mark := _rig.audio.calls.size()
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	assert_eq(_cues_since(mark), [&"run_start"], "Play")
	mark = _rig.audio.calls.size()
	_rig.hud().pause_pressed.emit()
	assert_eq(_cues_since(mark), [&"run_pause"], "pause control")
	await _frames(2)
	mark = _rig.audio.calls.size()
	(_rig.screen() as PauseScreen).settings_pressed.emit()
	assert_eq(_cues_since(mark), [&"ui_press"], "Settings")
	_rig.session.settings_closed()
	mark = _rig.audio.calls.size()
	(_rig.screen() as PauseScreen).resume_pressed.emit()
	await _frames(62)
	assert_eq(_cues_since(mark), [&"count_step", &"count_step"], "each number")
	await _frames(60)
	assert_eq(
		_cues_since(mark), [&"count_step", &"count_step", &"run_start"], "end of the countdown"
	)
	mark = _rig.audio.calls.size()
	_rig.session.foreground_lost()
	assert_eq(_cues_since(mark), [], "no run_pause on loss of the foreground")
	_rig.session.foreground_gained()
	await _frames(2)
	(_rig.screen() as PauseScreen).resume_pressed.emit()
	await _frames(122)
	mark = _rig.audio.calls.size()
	FakeGame.latest().set_score(5)
	FakeGame.latest().sound_requested.emit(&"good")
	assert_eq(
		_since(mark).back(), [&"play_game_cue", &"good"], "a game cue goes to the game voices"
	)
	FakeGame.latest().finish(5)
	await _frames(1)
	assert_eq(_cues_since(mark), [&"run_over"], "run over, the new record waits")
	await _frames(23)
	assert_eq(_cues_since(mark), [&"run_over"], "not before 400 ms")
	await _frames(2)
	assert_eq(_cues_since(mark), [&"run_over", &"new_record"], "new record after 400 ms")


# Rule 4 of the cues: Result left before 400 ms plays no new_record; a failure gives
# no run_over.
func test_no_new_record_after_leaving_and_no_run_over_after_a_failure() -> void:
	_rig.open()
	await _frames(2)
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	FakeGame.latest().set_score(9)
	FakeGame.latest().finish(9)
	await _frames(1)
	_rig.session._on_result_library_pressed()
	await _frames(30)
	assert_false(_rig.audio.cues().has(&"new_record"))
	var other: GameSession = _rig.open()
	await _frames(2)
	var mark := _rig.audio.calls.size()
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	FakeGame.latest().fail()
	await _frames(1)
	assert_eq(other.state, GameSession.State.CLOSED)
	assert_false(_cues_since(mark).has(&"run_over"))
