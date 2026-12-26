extends GutTest
## The scene of Pixel Runner (docs/games/pixel-runner.md#test-scenarios): PR-15 to PR-17.

const DEFINITION := "res://games/pixel_runner/definition.tres"
const DRIVER := "res://tests/games/pixel_runner/driver.gd"


class Run:
	extends RefCounted
	var game: PixelRunner
	var driver: GameDriver
	var finished := 0
	var result: GameResult
	var cues: Array[StringName] = []
	var snapshots: Array[Dictionary] = []
	var over_at := -1
	var finished_at := -1
	var ticks := 0


func after_each() -> void:
	get_tree().paused = false
	await TestSupport.process_frames(get_tree(), 2)


func _game(reduced_motion: bool, run: Run, run_seed: int = GameDriver.SEED) -> void:
	run.driver = load(DRIVER).new()
	var definition: GameDefinition = load(DEFINITION)
	run.game = (load(definition.scene_path) as PackedScene).instantiate()
	run.game.setup(GameContext.new(run_seed, reduced_motion))
	run.game.finished.connect(
		func(result: GameResult) -> void:
			run.finished += 1
			run.result = result
			# Emitted inside the tick that the loop counts after the call.
			run.finished_at = run.ticks + 1
	)
	run.game.sound_requested.connect(func(cue: StringName) -> void: run.cues.append(cue))
	add_child_autofree(run.game)
	run.game.set_physics_process(false)
	run.game.set_process(false)
	run.game.start()


func _tick(run: Run, events: Array[InputEvent] = []) -> void:
	var snapshot := run.game.debug_snapshot()
	var given := events if not events.is_empty() else run.driver.touches(snapshot["tick"], snapshot)
	for event in given:
		run.game._gui_input(event)
	run.game._physics_process(1.0 / 60.0)
	run.ticks += 1
	run.snapshots.append(run.game.debug_snapshot())
	if run.over_at < 0 and run.snapshots.back()["is_over"]:
		run.over_at = run.ticks


func _run(reduced_motion: bool, on_tick: Callable = Callable()) -> Run:
	var run := Run.new()
	_game(reduced_motion, run)
	while run.finished == 0 and run.ticks < run.driver.max_ticks:
		_tick(run)
		if on_tick.is_valid():
			on_tick.call(run)
	for i in 40:
		run.game._physics_process(1.0 / 60.0)
	return run


# PR-15
func test_pr15_finished_once_after_the_end() -> void:
	var run := _run(false)
	assert_gt(run.over_at, 1200, "the run lasts past the driver's presses")
	for snapshot: Dictionary in run.snapshots.slice(0, 1200):
		if snapshot["lives"] < 3:
			fail_test("life lost at tick %d" % snapshot["tick"])
			break
	assert_eq(run.finished, 1)
	assert_eq(run.finished_at - run.over_at, PixelRunnerTuning.END_TICKS)
	assert_eq(run.cues.count(&"bad"), 2, "no bad for the last life")
	assert_gt(run.cues.count(&"jump"), 0)
	assert_eq(run.result.score, run.snapshots.back()["score"])
	assert_eq(run.result.details.size(), 3)


# PR-16
func test_pr16_reduced_motion_changes_only_the_picture() -> void:
	var full := _run(false)
	var reduced := _run(true)
	assert_eq(reduced.snapshots, full.snapshots)
	var reduced_track: PixelRunnerTrack = reduced.game.get_node(^"Track")
	var full_track: PixelRunnerTrack = full.game.get_node(^"Track")
	assert_false(reduced_track.shows_floor_marks())
	assert_true(full_track.shows_floor_marks())
	var turns := {}
	for distance in range(0, 48 * 60 * 8, 48 * 60):
		assert_eq(reduced_track.notch_turn(distance), 0, "still notch")
		turns[full_track.notch_turn(distance)] = true
	assert_eq(turns.size(), 4, "the notch turns with full motion")


## Snapshots of a run with a jump in tick 0 and a queue in tick 33, paused for
## [param pause_frames] frames after tick 35.
func _queued_jump(pause_frames: int) -> Array[Dictionary]:
	var run := Run.new()
	_game(false, run, 1_234_567_891)
	var press := GameDriver.event(GameDriver.Step.PRESS, 0, Vector2i(300, 800))
	var release := GameDriver.event(GameDriver.Step.RELEASE, 0, Vector2i(300, 800))
	var pressing: Array[InputEvent] = [press, release]
	var none: Array[InputEvent] = [GameDriver.event(GameDriver.Step.MOVE, 5, Vector2i(1, 1))]
	for tick in 80:
		if tick == 36:
			run.game.on_pause()
			for frame in pause_frames:
				run.game.queue_redraw()
			run.game.on_resume()
		_tick(run, pressing if tick == 0 or tick == 33 else none)
	return run.snapshots


# PR-17
func test_pr17_pause_during_a_queued_jump() -> void:
	var without := _queued_jump(0)
	var paused := _queued_jump(300)
	assert_true(without[34]["queued"], "the jump is queued")
	assert_eq(paused, without)
	assert_eq(without[38]["state"], PixelRunnerRules.State.JUMP, "the queued jump follows")
	assert_eq(without[38]["rise"], PixelRunnerTuning.JUMP_SPEED)


# The status shows the lives from the start, and Track ignores touches and clips.
func test_status_and_track_before_start() -> void:
	var definition: GameDefinition = load(DEFINITION)
	var game: PixelRunner = (load(definition.scene_path) as PackedScene).instantiate()
	game.setup(GameContext.new(1_234_567_891, false))
	var statuses: Array = []
	game.status_changed.connect(
		func(key: StringName, value: String) -> void: statuses.append([key, value])
	)
	add_child_autofree(game)
	assert_eq(statuses, [[&"PIXEL_RUNNER_LIVES", "3"]])
	var track := game.get_node(^"Track") as Control
	assert_eq(track.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(track.clip_contents)
