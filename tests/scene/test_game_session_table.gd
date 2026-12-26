extends GutTest
## TC-SES-02: every cell of the state table except n/a
## (docs/architecture/game-lifecycle.md#state-and-event-table), with the fake game and
## FakeAdsService. A cell names the next state, ignore (nothing changes) or illegal
## (nothing changes and illegal_event is recorded; a debug build asserts).

const S := GameSession.State
const STATES: Array[S] = [
	S.READY, S.PLAYING, S.COUNTDOWN, S.PAUSED, S.ENDING, S.RUN_OVER, S.AD, S.RESULT, S.CLOSED
]
const NA := "n/a"
const IGNORE := "ignore"
const ILLEGAL := "illegal"
## One row per event, one column per state in the order of STATES.
const TABLE := {
	&"play": ["PLAYING", NA, NA, NA, IGNORE, NA, NA, NA, IGNORE],
	&"pause_button": [NA, "PAUSED", "PAUSED", NA, IGNORE, IGNORE, IGNORE, NA, IGNORE],
	&"back": ["CLOSED", "PAUSED", "PAUSED", "COUNTDOWN", IGNORE, IGNORE, IGNORE, "CLOSED", IGNORE],
	&"resume": [NA, NA, NA, "COUNTDOWN", IGNORE, NA, NA, NA, IGNORE],
	&"restart": [NA, NA, NA, "PLAYING", IGNORE, NA, NA, NA, IGNORE],
	&"library": ["CLOSED", NA, NA, "CLOSED", IGNORE, NA, NA, "CLOSED", IGNORE],
	&"play_again": [NA, NA, NA, NA, NA, NA, NA, "PLAYING", IGNORE],
	&"settings": [NA, NA, NA, "PAUSED", IGNORE, NA, NA, NA, IGNORE],
	&"countdown_elapsed":
	[NA, ILLEGAL, "PLAYING", ILLEGAL, IGNORE, ILLEGAL, ILLEGAL, ILLEGAL, IGNORE],
	&"foreground_lost":
	["READY", "PAUSED", "PAUSED", "PAUSED", "ENDING", "RESULT", "AD", "RESULT", IGNORE],
	&"foreground_gained":
	["READY", "PLAYING", "COUNTDOWN", "PAUSED", "ENDING", "RUN_OVER", "AD", "RESULT", IGNORE],
	&"finished_valid": [ILLEGAL, "ENDING", ILLEGAL, ILLEGAL, ILLEGAL, NA, NA, NA, NA],
	&"finished_invalid": [ILLEGAL, "ENDING", ILLEGAL, ILLEGAL, ILLEGAL, NA, NA, NA, NA],
	&"failed": ["ENDING", "ENDING", "ENDING", "ENDING", ILLEGAL, NA, NA, NA, NA],
	&"score": [ILLEGAL, "PLAYING", ILLEGAL, ILLEGAL, IGNORE, NA, NA, NA, NA],
	&"status": ["READY", "PLAYING", ILLEGAL, ILLEGAL, IGNORE, NA, NA, NA, NA],
	&"sound": [ILLEGAL, "PLAYING", ILLEGAL, ILLEGAL, IGNORE, NA, NA, NA, NA],
	&"ad_finished": [IGNORE, IGNORE, IGNORE, IGNORE, IGNORE, IGNORE, "RESULT", IGNORE, IGNORE],
	&"run_over_elapsed": [NA, ILLEGAL, ILLEGAL, ILLEGAL, ILLEGAL, "AD", ILLEGAL, ILLEGAL, IGNORE],
	&"return_timer": [NA, NA, NA, NA, NA, NA, "RESULT", NA, NA],
	&"idle_limit": [NA, "PAUSED", NA, NA, NA, NA, NA, NA, NA],
}

var _rig: SessionRig


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()
	await _frames(1)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


## A new rig with its session in [param state].
func _reach(state: S) -> void:
	FakeGame.reset()
	_rig = SessionRig.new()
	_rig.ads.allow_after_run = state in [S.RUN_OVER, S.AD]
	add_child_autofree(_rig)
	var session := _rig.open()
	await _frames(2)
	if state == S.READY:
		return
	if state == S.CLOSED:
		(_rig.screen() as ReadyScreen).library_pressed.emit()
		return
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	match state:
		S.COUNTDOWN:
			_rig.hud().pause_pressed.emit()
			await _frames(2)
			(_rig.screen() as PauseScreen).resume_pressed.emit()
		S.PAUSED:
			_rig.hud().pause_pressed.emit()
			await _frames(2)
		S.ENDING:
			FakeGame.latest().finish(1)
		S.RUN_OVER:
			FakeGame.latest().finish(1)
			await _frames(1)
		S.AD:
			FakeGame.latest().finish(1)
			await _frames(62)
		S.RESULT:
			FakeGame.latest().finish(1)
			await _frames(33)
	assert_eq(session.state, state, "reached %s" % S.keys()[state])


func _cause(event: StringName) -> void:
	var session := _rig.session
	var game := FakeGame.latest()
	match event:
		&"play":
			session._on_play_pressed()
		&"pause_button":
			_rig.hud().pause_pressed.emit()
		&"back":
			session.handle_back()
		&"resume":
			session._on_resume_pressed()
		&"restart":
			session._on_restart_pressed()
		&"library":
			match session.state:
				S.READY:
					session._on_ready_library_pressed()
				S.RESULT:
					session._on_result_library_pressed()
				_:
					session._on_pause_library_pressed()
		&"play_again":
			session._on_play_again_pressed()
		&"settings":
			session._on_settings_pressed()
		&"countdown_elapsed":
			_rig.countdown().elapsed.emit()
		&"foreground_lost":
			session.foreground_lost()
		&"foreground_gained":
			session.foreground_gained()
		&"finished_valid":
			game.finish(1)
		&"finished_invalid":
			game.finished.emit(GameResult.new(-1))
		&"failed":
			game.fail()
		&"score":
			game.set_score(3)
		&"status":
			game.status_changed.emit(&"UI_BEST", "1")
		&"sound":
			game.sound_requested.emit(&"good")
		&"ad_finished":
			_rig.ads.ad_finished.emit()
		&"run_over_elapsed":
			_rig.run_over().elapsed.emit()
		&"return_timer":
			(session.get_node(^"ReturnTimer") as Timer).timeout.emit()
		&"idle_limit":
			session.idle_ticks = GameSession.IDLE_LIMIT_TICKS - 1
			await TestSupport.physics_frames(get_tree(), 1)
			await _frames(1)


func test_every_cell_of_the_state_table() -> void:
	var illegal_cells := 0
	for event: StringName in TABLE:
		var row: Array = TABLE[event]
		for column in STATES.size():
			var expected: String = row[column]
			if expected == NA:
				continue
			var state := STATES[column]
			await _reach(state)
			var cell := "%s in %s" % [event, S.keys()[state]]
			var errors_before := _rig.diagnostics.error_codes().size()
			await _cause(event)
			var errors := _rig.diagnostics.error_codes().slice(errors_before)
			match expected:
				IGNORE:
					assert_eq(_rig.session.state, state, cell)
					assert_eq(errors, [] as Array[StringName], cell)
				ILLEGAL:
					illegal_cells += 1
					assert_eq(_rig.session.state, state, cell)
					assert_eq(errors, [&"illegal_event"] as Array[StringName], cell)
				_:
					assert_eq(S.keys()[_rig.session.state], expected, cell)
					assert_false(errors.has(&"illegal_event"), cell)
			_rig.queue_free()
			await _frames(1)
			get_tree().paused = false
	assert_engine_error_count(illegal_cells, "each illegal cell asserts")
