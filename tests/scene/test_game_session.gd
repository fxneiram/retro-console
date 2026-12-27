extends GutTest
## Scene tests of GameSession with the fake game (docs/architecture/game-lifecycle.md):
## TC-SES-01, 03 to 14 and 18, TC-REC-03 and 04, TC-VIS-04 for the session. The state
## table is TC-SES-02 in test_game_session_table.gd; the leak check is in
## test_session_leaks.gd.

const S := GameSession.State
const RO := Diagnostics.RunOutcome

var _rig: SessionRig


func before_each() -> void:
	FakeGame.reset()
	_rig = SessionRig.new()
	add_child_autofree(_rig)


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()
	# Freed screens and instances leave at the end of the frame.
	await _frames(1)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


func _ticks(count: int) -> void:
	await TestSupport.physics_frames(get_tree(), count)


func _open() -> GameSession:
	var session := _rig.open()
	await _frames(2)
	return session


## Opens the session and presses Play.
func _playing() -> GameSession:
	var session: GameSession = await _open()
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	return session


func _paused_with_score(score: int) -> GameSession:
	var session: GameSession = await _playing()
	FakeGame.latest().set_score(score)
	_rig.hud().pause_pressed.emit()
	await _frames(2)
	return session


func _button(path: String) -> Button:
	return _rig.screen().get_node(path) as Button


# TC-SES-01
func test_ready_shows_goal_controls_and_record() -> void:
	for best: int in [Records.NO_RECORD, 40]:
		FakeGame.reset()
		if best != Records.NO_RECORD:
			_rig.records.submit(&"fake_game", best)
		var session := _rig.open()
		assert_eq(session.state, S.READY)
		assert_true(get_tree().paused, "tree paused")
		var screen := _rig.screen() as ReadyScreen
		assert_not_null(screen)
		var game := FakeGame.latest()
		var before := game.debug_snapshot()
		await _frames(120)
		assert_eq(screen.get_node("Middle/Goal").text, "MSG_SCORE_WILL_BE_LOST")
		assert_eq(screen.get_node("Middle/Controls").text, "MSG_GAME_STOPPED")
		var has_record := best != Records.NO_RECORD
		assert_eq(screen.get_node("Middle/Record/NoRecord").visible, not has_record)
		assert_eq(screen.get_node("Middle/Record/Value").visible, has_record)
		if has_record:
			assert_eq(screen.get_node("Middle/Record/Value").text, "40")
		assert_false(_rig.play_view().visible, "only the ready screen")
		assert_eq(game.start_calls, 0)
		assert_eq(game.setup_calls, 1)
		assert_eq(game.debug_snapshot(), before, "nothing moves")
		session.queue_free()
		await _frames(1)


# TC-SES-03: the pause control is tapped.
func test_pause_control_freezes_the_run() -> void:
	await _playing()
	var game := FakeGame.latest()
	game.set_score(10)
	game.status_changed.emit(&"UI_BEST", "30")
	await _ticks(5)
	TestSupport.tap(SessionRig.centre_of(_rig.hud().get_node("PauseButton")))
	assert_eq(_rig.session.state, S.PAUSED)
	assert_eq(game.pause_calls, 1)
	var snapshot := game.debug_snapshot()
	await _frames(120)
	assert_eq(game.debug_snapshot(), snapshot)
	assert_eq(game.pause_calls, 1)
	assert_eq(_rig.hud().score_text(), "10")
	assert_eq(_rig.hud().status_text(), "UI_BEST 30")
	assert_eq(_rig.screen().get_node("Middle/Score/Value").text, "10")
	assert_has(_rig.audio.cues(), &"run_pause")


# TC-SES-04: Resume.
func test_paused_resume_counts_down() -> void:
	_rig.records.submit(&"fake_game", 5)
	await _paused_with_score(10)
	var warning: Label = _rig.screen().get_node("Middle/Warning")
	assert_true(warning.is_visible_in_tree())
	assert_eq(warning.text, "MSG_SCORE_WILL_BE_LOST")
	TestSupport.tap(SessionRig.centre_of(_button("Actions/ResumeButton")))
	assert_eq(_rig.session.state, S.COUNTDOWN)
	assert_eq(_rig.records.best(&"fake_game"), 5)


# TC-SES-04: Restart.
func test_paused_restart_starts_a_new_run() -> void:
	_rig.records.submit(&"fake_game", 5)
	await _paused_with_score(10)
	var old := FakeGame.latest()
	TestSupport.tap(SessionRig.centre_of(_button("Actions/RestartButton")))
	assert_eq(_rig.session.state, S.PLAYING)
	var game := FakeGame.latest()
	assert_ne(game, old, "a new instance")
	assert_eq(game.start_calls, 1)
	assert_eq(_rig.hud().score_text(), "0")
	assert_eq(_rig.diagnostics.outcomes(), [RO.RESTARTED])
	assert_eq(_rig.records.best(&"fake_game"), 5)
	assert_false(_rig.event_names().has(&"failed"))


# TC-SES-04: Settings.
func test_paused_settings_stays_paused() -> void:
	await _paused_with_score(10)
	TestSupport.tap(SessionRig.centre_of(_button("Actions/SettingsButton")))
	assert_eq(_rig.session.state, S.PAUSED)
	assert_eq(_rig.event_names().count(&"settings_requested"), 1)
	assert_false(_rig.screen().accepts_input, "covered")
	_rig.session.settings_closed()
	assert_true(_rig.screen().accepts_input, "uncovered")
	assert_eq(_rig.audio.calls.back(), [&"set_music", AudioService.Music.NONE, false])


# TC-SES-04: Exit to library.
func test_paused_exit_closes() -> void:
	_rig.records.submit(&"fake_game", 5)
	await _paused_with_score(10)
	TestSupport.tap(SessionRig.centre_of(_button("Actions/LibraryButton")))
	assert_eq(_rig.session.state, S.CLOSED)
	assert_eq(
		_rig.event_names().filter(func(e: StringName) -> bool: return e != &"notice"), [&"closed"]
	)
	assert_eq(_rig.diagnostics.outcomes(), [RO.EXITED])
	assert_eq(_rig.records.best(&"fake_game"), 5)


# TC-SES-05 with the fake game; the real games add their cases in #53 to #57.
func test_countdown_shows_two_then_one() -> void:
	await _paused_with_score(10)
	var game := FakeGame.latest()
	var snapshot := game.debug_snapshot()
	(_rig.screen() as PauseScreen).resume_pressed.emit()
	var countdown := _rig.countdown()
	var shown: Array[int] = []
	for frame in 122:
		shown.append(countdown.number())
		if frame < 118:
			TestSupport.tap(SessionRig.centre_of(_rig.playfield()))
			assert_eq(game.debug_snapshot(), snapshot, "frozen at frame %d" % frame)
			assert_eq(game.resume_calls, 0)
		await _frames(1)
	# 60 frames each, with a tolerance of 1 frame.
	assert_eq(shown.slice(0, 60).count(2), 60, "2 for frames 0 to 59")
	assert_eq(shown.slice(61, 120).count(1), 59, "1 for frames 61 to 119")
	assert_eq(_rig.session.state, S.PLAYING)
	assert_eq(game.resume_calls, 1)
	assert_eq(game.touches, 0, "taps during the countdown had no effect")
	assert_eq(_rig.audio.cues().count(&"count_step"), 2)


# TC-SES-06
func test_countdown_interrupted() -> void:
	for way: StringName in [&"pause", &"back", &"foreground"]:
		await _paused_with_score(10)
		var game := FakeGame.latest()
		(_rig.screen() as PauseScreen).resume_pressed.emit()
		await _frames(60)
		match way:
			&"pause":
				_rig.hud().pause_pressed.emit()
			&"back":
				_rig.session.handle_back()
			&"foreground":
				_rig.session.foreground_lost()
				_rig.session.foreground_gained()
		assert_eq(_rig.session.state, S.PAUSED, String(way))
		assert_eq(game.pause_calls, 1, "no second on_pause: %s" % way)
		await _frames(2)
		(_rig.screen() as PauseScreen).resume_pressed.emit()
		assert_eq(_rig.countdown().number(), 2, "starts again at 2: %s" % way)
		_rig.session.queue_free()
		await _frames(1)
		get_tree().paused = false


# TC-SES-07
func test_finished_shows_the_result_in_the_frame_of_conclude() -> void:
	_rig.records.submit(&"fake_game", 10)
	await _playing()
	FakeGame.latest().set_score(12)
	FakeGame.latest().finish(12)
	assert_eq(_rig.session.state, S.ENDING)
	await _frames(1)
	assert_eq(_rig.session.state, S.RESULT)
	var screen := _rig.screen() as ResultScreen
	assert_eq(screen.get_node("Middle/Score").text, "12")
	assert_eq(screen.get_node("Middle/Record/Value").text, "12")
	assert_true(screen.get_node("Middle/NewBest").visible)
	assert_true(_button("Actions/PlayAgainButton").visible)
	assert_true(_button("Actions/LibraryButton").visible)
	assert_eq(_rig.records.best(&"fake_game"), 12)
	assert_eq(_rig.diagnostics.outcomes(), [RO.FINISHED])
	await _frames(30)
	assert_has(_rig.audio.cues(), &"new_record", "400 ms after run_over")
	# A second run with 10: no mark.
	screen.play_again_pressed.emit()
	FakeGame.latest().set_score(10)
	FakeGame.latest().finish(10)
	await _frames(1)
	var second := _rig.screen() as ResultScreen
	assert_eq(second.get_node("Middle/Record/Value").text, "12")
	assert_false(second.get_node("Middle/NewBest").visible)


# TC-SES-08
func test_first_end_decides() -> void:
	await _playing()
	var game := FakeGame.latest()
	game.set_score(7)
	game.finish(7)
	game.fail()
	game.finish(9)
	_rig.session.handle_back()
	assert_engine_error_count(2, "failed and the second finished are illegal in ENDING")
	await _frames(1)
	assert_eq(_rig.session.state, S.RESULT)
	assert_eq(_rig.store.writes.get(&"records", 0), 1, "one submit")
	assert_eq(_rig.records.best(&"fake_game"), 7)
	assert_false(_rig.event_names().has(&"failed"), "no error message")
	assert_eq(_rig.diagnostics.error_codes(), [&"illegal_event", &"illegal_event"])


# TC-SES-09
func test_invalid_results_fail_the_session() -> void:
	var detail := ResultDetail.new(&"UI_BEST", "3")
	var cases: Array = [
		null,
		GameResult.new(-1),
		GameResult.new(10_000_000),
		GameResult.new(1, [detail, detail, detail, detail]),
		GameResult.new(1, [null]),
		GameResult.new(1, [ResultDetail.new(&"", "3")]),
		GameResult.new(1, [ResultDetail.new(&"UI_BEST", "")]),
	]
	for i in cases.size():
		FakeGame.reset()
		_rig.records.submit(&"fake_game", 5)
		_rig.events.clear()
		await _playing()
		FakeGame.latest().finished.emit(cases[i])
		await _frames(1)
		assert_eq(_rig.session.state, S.CLOSED, "case %d" % i)
		assert_eq(
			_rig.event_names().filter(func(e: StringName) -> bool: return e == &"failed").size(), 1
		)
		var failure: Array = _rig.events.filter(func(e: Array) -> bool: return e[0] == &"failed")[0]
		assert_eq((failure[1] as GameError).code, &"invalid_result", "case %d" % i)
		assert_false(failure[2], "a run had begun: ES-05")
		assert_eq(_rig.records.best(&"fake_game"), 5)
		assert_false(get_tree().paused)
		_rig.session.queue_free()
		await _frames(1)


# TC-ADS-19, the session's part: the time of play of the run goes with run_finished.
func test_time_of_play_goes_to_ads() -> void:
	await _playing()
	await wait_physics_frames(90)
	var ticks := _rig.session.played_ticks
	assert_gt(ticks, 60, "PLAYING ticks were counted")
	FakeGame.latest().finish(3)
	await _frames(1)
	assert_eq(_rig.ads.played, [ticks * 1000 / Engine.physics_ticks_per_second] as Array[int])


# TC-SES-10
func test_result_guard_then_play_again() -> void:
	await _playing()
	var first := FakeGame.latest()
	var first_seed := first.context.run_seed
	first.finish(3)
	await _frames(1)
	_rig.ads.allow_after_run = true
	var play_again := _button("Actions/PlayAgainButton")
	for frame in 29:
		TestSupport.tap(SessionRig.centre_of(play_again))
		_rig.session.handle_back()
		await _frames(1)
	assert_eq(_rig.session.state, S.RESULT, "the guard ignored everything")
	await _frames(3)
	TestSupport.tap(SessionRig.centre_of(play_again))
	assert_eq(_rig.session.state, S.PLAYING)
	var game := FakeGame.latest()
	assert_ne(game.context.run_seed, first_seed, "a new seed")
	assert_eq(game.start_calls, 1)
	assert_eq(_rig.hud().score_text(), "0")
	assert_false(_rig.countdown().visible)
	assert_null(_rig.screen(), "no ready screen")
	assert_false(_rig.ads.calls.has(&"show_ad"))
	assert_has(_rig.diagnostics.calls, [&"replay_chosen", &"fake_game"])


# TC-SES-11, at the level of the session; the dialogs and "another game" are Shell's
# (#51).
func test_failure_at_each_point() -> void:
	for point: StringName in [&"setup", &"ready", &"playing", &"countdown", &"paused", &"next"]:
		FakeGame.reset()
		_rig.events.clear()
		_rig.records.submit(&"fake_game", 5)
		FakeGame.fail_in_setup = point == &"setup"
		var session := _rig.open()
		await _frames(2)
		var game := FakeGame.latest()
		match point:
			&"ready":
				game.fail()
			&"playing":
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				game.fail()
			&"countdown":
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				_rig.hud().pause_pressed.emit()
				await _frames(2)
				(_rig.screen() as PauseScreen).resume_pressed.emit()
				game.fail()
			&"paused":
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				_rig.hud().pause_pressed.emit()
				game.fail()
			&"next":
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				game.finish(2)
				await _frames(40)
				FakeGame.fail_in_setup = true
				(_rig.screen() as ResultScreen).play_again_pressed.emit()
		await _frames(1)
		assert_eq(session.state, S.CLOSED, String(point))
		var failures := _rig.events.filter(func(e: Array) -> bool: return e[0] == &"failed")
		assert_eq(failures.size(), 1, String(point))
		var error: GameError = failures[0][1]
		var before_first_run: bool = failures[0][2]
		assert_eq(before_first_run, point in [&"setup", &"ready"], "ES-04 or ES-05: %s" % point)
		assert_true(String(error.code).begins_with("game_fake"), String(point))
		var during_run := point in [&"playing", &"countdown", &"paused"]
		assert_eq(error.message.contains(" seed="), during_run, "seed in the message: %s" % point)
		assert_eq(_rig.records.best(&"fake_game"), 5, String(point))
		assert_false(get_tree().paused)
		session.queue_free()
		await _frames(1)


# TC-SES-12, the part of the session: a root that is not a MiniGame.
func test_root_that_is_not_a_mini_game() -> void:
	var node := Control.new()
	var packed := PackedScene.new()
	packed.pack(node)
	node.free()
	var session := _rig.open(packed)
	await _frames(1)
	assert_eq(session.state, S.CLOSED)
	assert_eq(_rig.events[0][0], &"failed")
	assert_eq((_rig.events[0][1] as GameError).code, &"contract")
	assert_true(_rig.events[0][2], "ES-04")


# TC-SES-13
func test_finished_inside_area_entered() -> void:
	var session := _rig.open(load("res://tests/fakes/fake_game/fake_area_game.tscn"))
	await _frames(2)
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	await _ticks(3)
	assert_eq(session.state, S.RESULT)
	assert_eq((_rig.screen() as ResultScreen).get_node("Middle/Score").text, "5")


# TC-SES-14
func test_tree_is_not_paused_after_any_close() -> void:
	for way: StringName in [&"ready", &"paused", &"result", &"failed"]:
		FakeGame.reset()
		var session: GameSession = await _open()
		match way:
			&"ready":
				(_rig.screen() as ReadyScreen).library_pressed.emit()
			&"paused":
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				_rig.hud().pause_pressed.emit()
				await _frames(2)
				(_rig.screen() as PauseScreen).library_pressed.emit()
			&"result":
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				FakeGame.latest().finish(1)
				await _frames(40)
				(_rig.screen() as ResultScreen).library_pressed.emit()
			&"failed":
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				FakeGame.latest().fail()
		await _frames(1)
		assert_eq(session.state, S.CLOSED, String(way))
		assert_false(get_tree().paused, String(way))
		session.queue_free()
		await _frames(1)


## Waits [param count] physics ticks and then for the end of that frame, so that the
## session has processed the last tick.
func _after_ticks(count: int) -> void:
	await _ticks(count)
	await _frames(1)


# TC-SES-18
func test_idle_pause_after_7200_ticks() -> void:
	var session: GameSession = await _playing()
	await _after_ticks(7199)
	assert_eq(session.state, S.PLAYING, "after 7199 ticks")
	await _after_ticks(1)
	assert_eq(session.state, S.PAUSED, "after 7200 ticks")
	assert_false(GameSession.keeps_screen_on(session.state))


# TC-SES-18 with a touch at tick 7000.
func test_a_touch_resets_the_idle_count() -> void:
	var session: GameSession = await _playing()
	await _after_ticks(7000)
	TestSupport.tap(SessionRig.centre_of(_rig.playfield()))
	assert_eq(FakeGame.latest().touches, 1, "the game received the touch")
	await _after_ticks(200)
	assert_eq(session.state, S.PLAYING, "still playing at tick 7200")
	await _after_ticks(6999)
	assert_eq(session.state, S.PLAYING)
	await _after_ticks(1)
	assert_eq(session.state, S.PAUSED, "paused at tick 14200")


# TC-REC-03, the session part: restart, exit and failure never submit.
func test_restart_exit_and_failure_leave_records() -> void:
	for way: StringName in [&"restart", &"exit", &"failure"]:
		FakeGame.reset()
		_rig.records.submit(&"fake_game", 5)
		var writes: int = _rig.store.writes.get(&"records", 0)
		var document: Dictionary = _rig.store.documents[&"records"].duplicate(true)
		var session: GameSession = await _paused_with_score(50)
		match way:
			&"restart":
				(_rig.screen() as PauseScreen).restart_pressed.emit()
			&"exit":
				(_rig.screen() as PauseScreen).library_pressed.emit()
			&"failure":
				FakeGame.latest().fail()
		await _frames(1)
		assert_eq(_rig.store.writes.get(&"records", 0), writes, String(way))
		assert_eq(_rig.store.documents[&"records"], document, String(way))
		session.queue_free()
		await _frames(1)
		get_tree().paused = false


# TC-REC-04: the record is stored before the card appears.
func test_record_saved_before_the_card() -> void:
	_rig.records.submit(&"fake_game", 5)
	_rig.ads.allow_after_run = true
	await _playing()
	FakeGame.latest().set_score(12)
	FakeGame.latest().finish(12)
	await _frames(1)
	assert_eq(_rig.session.state, S.RUN_OVER)
	assert_true(_rig.run_over().visible, "Game over is shown")
	assert_eq(_rig.store.documents[&"records"]["best"]["fake_game"], 12)


## An ad before the result (docs/architecture/game-lifecycle.md#an-ad-before-the-result):
## closed, not opened, no sign after the return, ad_finished without the foreground,
## foreground lost during the card. Each ends in RESULT with the right score.
func test_every_way_out_of_an_ad_reaches_the_result() -> void:
	for way: StringName in [&"closed", &"refused", &"no_sign", &"away", &"card"]:
		FakeGame.reset()
		_rig.ads.allow_after_run = true
		_rig.ads.show_succeeds = way != &"refused"
		var session: GameSession = await _playing()
		FakeGame.latest().set_score(21)
		FakeGame.latest().finish(21)
		await _frames(1)
		assert_eq(session.state, S.RUN_OVER, String(way))
		if way == &"card":
			session.foreground_lost()
		else:
			await _frames(61)
		match way:
			&"closed":
				assert_eq(session.state, S.AD)
				_rig.ads.ad_finished.emit()
			&"no_sign":
				session.foreground_lost()
				session.foreground_gained()
				await _frames(61)
			&"away":
				session.foreground_lost()
				_rig.ads.ad_finished.emit()
		assert_eq(session.state, S.RESULT, String(way))
		assert_eq((_rig.screen() as ResultScreen).get_node("Middle/Score").text, "21")
		session.queue_free()
		await _frames(1)
		get_tree().paused = false


# TC-VIS-04, the session part: with Reduced and Off nothing moves, and the countdown,
# the card and the guard last as long as with Full.
func test_reduced_motion_keeps_the_times() -> void:
	for level: Settings.ScreenEffects in [
		Settings.ScreenEffects.REDUCED, Settings.ScreenEffects.OFF
	]:
		FakeGame.reset()
		_rig.settings.screen_effects = level
		_rig.ads.allow_after_run = true
		var session := _rig.open()
		assert_eq(_rig.screen().modulate.a, 1.0, "no entrance motion")
		await _frames(2)
		(_rig.screen() as ReadyScreen).play_pressed.emit()
		_rig.hud().pause_pressed.emit()
		await _frames(2)
		(_rig.screen() as PauseScreen).resume_pressed.emit()
		var label: Label = _rig.countdown().get_node("Number")
		assert_eq(label.scale, Vector2.ONE, "no change of size")
		await _frames(119)
		assert_eq(session.state, S.COUNTDOWN, "the countdown lasts 2 s")
		await _frames(3)
		assert_eq(session.state, S.PLAYING)
		FakeGame.latest().finish(4)
		await _frames(1)
		await _frames(58)
		assert_eq(session.state, S.RUN_OVER, "the card lasts 1 s")
		await _frames(2)
		assert_eq(session.state, S.AD)
		_rig.ads.ad_finished.emit()
		await _frames(29)
		assert_false(_rig.screen().accepts_input, "the guard lasts 0.5 s")
		await _frames(3)
		assert_true(_rig.screen().accepts_input)
		session.queue_free()
		await _frames(1)
		get_tree().paused = false
