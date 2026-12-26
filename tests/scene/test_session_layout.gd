extends GutTest
## TC-LAY-01 and TC-LAY-02 for the screens of the session (docs/design/screens.md#validation):
## Ready, Play with its HUD, Countdown, Run over, Pause and Result, at the four sizes,
## with and without margins, measured with LayoutCheck.

const WINDOWS: Array[Vector2i] = [
	Vector2i(720, 1120), Vector2i(720, 1280), Vector2i(720, 1680), Vector2i(960, 1280)
]
const MARGINS: Array[Vector2i] = [Vector2i.ZERO, Vector2i(100, 60)]

var _rig: SessionRig


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()
	TestSupport.set_window_size(get_tree(), Vector2i(720, 1280))
	await _frames(1)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


func _check(what: String) -> void:
	var display := Rect2(Vector2.ZERO, _rig.display.get_viewport_rect().size)
	var found := LayoutCheck.problems(_rig.column, _rig.column.get_global_rect(), display)
	assert_eq(found, [] as Array[String], what + "\n" + "\n".join(found))


func test_session_screens_fit_at_every_size() -> void:
	var detail := ResultDetail.new(&"UI_SOUND_EFFECTS", "1234567890")
	for window: Vector2i in WINDOWS:
		for margins: Vector2i in MARGINS:
			FakeGame.reset()
			TestSupport.set_window_size(get_tree(), window)
			_rig = SessionRig.new()
			_rig.safe_px = Rect2i(0, margins.x, window.x, window.y - margins.x - margins.y)
			_rig.records.submit(&"fake_game", 9_999_998)
			_rig.ads.allow_after_run = true
			add_child_autofree(_rig)
			var where := "%s, margins %s" % [window, margins]
			var session := _rig.open()
			await _frames(3)
			_check("Ready at " + where)
			(_rig.screen() as ReadyScreen).play_pressed.emit()
			var game := FakeGame.latest()
			game.set_score(9_999_999)
			game.status_changed.emit(&"UI_BEST", "1234567890")
			await _frames(2)
			_check("Play at " + where)
			assert_true(
				_rig.column.get_global_rect().encloses(_rig.playfield().get_global_rect()),
				"playfield inside the safe area at " + where
			)
			_rig.hud().pause_pressed.emit()
			await _frames(2)
			_check("Pause at " + where)
			(_rig.screen() as PauseScreen).resume_pressed.emit()
			await _frames(2)
			_check("Countdown at " + where)
			await _frames(125)
			game.finish(9_999_999, [detail, detail, detail])
			await _frames(2)
			assert_eq(session.state, GameSession.State.RUN_OVER)
			_check("Run over at " + where)
			_rig.ads.show_succeeds = false
			await _frames(62)
			assert_eq(session.state, GameSession.State.RESULT)
			_check("Result with a new record and three details at " + where)
			_rig.queue_free()
			await _frames(1)
			get_tree().paused = false
