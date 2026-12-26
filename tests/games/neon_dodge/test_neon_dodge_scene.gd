extends GutTest
## The scene of Neon Dodge (docs/games/neon-dodge.md#test-scenarios): ND-16 to ND-18.

const DEFINITION := "res://games/neon_dodge/definition.tres"
const DRIVER := "res://tests/games/neon_dodge/driver.gd"
const S := NeonDodgeTuning.SUB


class Run:
	extends RefCounted
	var game: NeonDodge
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


func _tick(run: Run, events: Array[InputEvent] = [], use_driver := true) -> void:
	var snapshot := run.game.debug_snapshot()
	var given := events
	if use_driver:
		given = run.driver.touches(snapshot["tick"], snapshot)
	for event in given:
		run.game._gui_input(event)
	run.game._physics_process(1.0 / 60.0)
	run.ticks += 1
	run.snapshots.append(run.game.debug_snapshot())
	if run.over_at < 0 and run.snapshots.back()["is_over"]:
		run.over_at = run.ticks


func _run(reduced_motion: bool) -> Run:
	var run := Run.new()
	_game(reduced_motion, run)
	while run.finished == 0 and run.ticks < run.driver.max_ticks:
		_tick(run)
	return run


# ND-16
func test_nd16_finished_once_after_the_end() -> void:
	var run := _run(false)
	assert_gt(run.over_at, 1200, "the run lasts past the driver's drags")
	for snapshot: Dictionary in run.snapshots.slice(0, 1200):
		if snapshot["lives"] < 3:
			fail_test("life lost at tick %d while following the guide" % snapshot["tick"])
			break
	assert_eq(run.finished, 1)
	assert_eq(run.finished_at - run.over_at, NeonDodgeTuning.END_TICKS)
	assert_eq(run.cues.count(&"bad"), 2, "no bad for the last life")
	assert_gt(run.cues.count(&"good"), 0)
	assert_eq(run.result.score, run.snapshots.back()["score"])


# ND-17
func test_nd17_reduced_motion_changes_only_the_picture() -> void:
	var full := _run(false)
	var reduced := _run(true)
	assert_eq(reduced.snapshots, full.snapshots)


# ND-18
func test_nd18_pause_with_the_finger_held() -> void:
	var run := Run.new()
	_game(false, run, 1_234_567_891)
	var start_x: int = run.game.debug_snapshot()["x"]
	var press: Array[InputEvent] = [GameDriver.event(GameDriver.Step.PRESS, 0, Vector2i(300, 700))]
	var move: Array[InputEvent] = [GameDriver.event(GameDriver.Step.MOVE, 0, Vector2i(500, 700))]
	var none: Array[InputEvent] = []
	_tick(run, press, false)
	_tick(run, move, false)
	_tick(run, none, false)
	var goal: int = run.snapshots.back()["goal_x"]
	assert_eq(goal, start_x + 200 * S)
	assert_lt(run.snapshots.back()["x"], goal, "the goal is not reached yet")
	run.game.on_pause()
	var moved: Array[InputEvent] = [GameDriver.event(GameDriver.Step.MOVE, 0, Vector2i(100, 700))]
	for event in moved:
		run.game._gui_input(event)
	run.game.on_resume()
	for i in 10:
		_tick(run, none, false)
	assert_eq(run.snapshots.back()["x"], goal, "the circle reaches the old goal")
	assert_eq(run.snapshots.back()["goal_x"], goal, "the moved finger did nothing")
	var later: Array[InputEvent] = [GameDriver.event(GameDriver.Step.MOVE, 0, Vector2i(150, 700))]
	_tick(run, later, false)
	assert_eq(run.snapshots.back()["goal_x"], goal, "nothing until it is pressed again")
	var again: Array[InputEvent] = [
		GameDriver.event(GameDriver.Step.PRESS, 0, Vector2i(150, 700)),
		GameDriver.event(GameDriver.Step.MOVE, 0, Vector2i(130, 700)),
	]
	_tick(run, again, false)
	assert_eq(run.snapshots.back()["goal_x"], goal - 20 * S, "a new press moves it again")


# The status shows the lives from the start; Arena ignores touches and clips.
func test_status_and_arena_before_start() -> void:
	var definition: GameDefinition = load(DEFINITION)
	var game: NeonDodge = (load(definition.scene_path) as PackedScene).instantiate()
	game.setup(GameContext.new(1_234_567_891, false))
	var statuses: Array = []
	game.status_changed.connect(
		func(key: StringName, value: String) -> void: statuses.append([key, value])
	)
	add_child_autofree(game)
	assert_eq(statuses, [[&"NEON_DODGE_LIVES", "3"]])
	var arena := game.get_node(^"Arena") as Control
	assert_eq(arena.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(arena.clip_contents)
	assert_eq(arena.position, Vector2(48, 48))
	assert_eq(arena.size, Vector2(576, 864))
