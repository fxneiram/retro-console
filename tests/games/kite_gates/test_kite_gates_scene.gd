extends GutTest
## The scene of Kite Gates (docs/games/kite-gates.md#test-scenarios): KG-14 to KG-16.

const DEFINITION := "res://games/kite_gates/definition.tres"
const DRIVER := "res://tests/games/kite_gates/driver.gd"


class Run:
	extends RefCounted
	var game: KiteGates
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


func _game(reduced_motion: bool, run: Run) -> void:
	run.driver = load(DRIVER).new()
	var definition: GameDefinition = load(DEFINITION)
	run.game = (load(definition.scene_path) as PackedScene).instantiate()
	run.game.setup(GameContext.new(run.driver.run_seed, reduced_motion))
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


func _tick(run: Run) -> void:
	var snapshot := run.game.debug_snapshot()
	for event in run.driver.touches(snapshot["tick"], snapshot):
		run.game._gui_input(event)
	run.game._physics_process(1.0 / 60.0)
	run.ticks += 1
	run.snapshots.append(run.game.debug_snapshot())
	if run.over_at < 0 and run.snapshots.back()["is_over"]:
		run.over_at = run.ticks


func _run(reduced_motion: bool, pause_at: int = -1) -> Run:
	var run := Run.new()
	_game(reduced_motion, run)
	while run.finished == 0 and run.ticks < run.driver.max_ticks:
		if run.ticks == pause_at:
			run.game.on_pause()
			for frame in 300:
				run.game.queue_redraw()
			run.game.on_resume()
		_tick(run)
	return run


# KG-14
func test_kg14_finished_once_after_the_end() -> void:
	var run := _run(false)
	assert_gt(run.over_at, 0)
	assert_eq(run.finished, 1)
	assert_eq(run.finished_at - run.over_at, KiteGatesTuning.END_TICKS)
	assert_eq(run.result.score, 20)
	assert_eq(run.cues.count(&"good"), 20)
	assert_gt(run.cues.count(&"flap"), 20)
	assert_eq(run.result.details.size(), 2)


# KG-15
func test_kg15_reduced_motion_changes_only_the_picture() -> void:
	var full := _run(false)
	var reduced := _run(true)
	assert_eq(reduced.snapshots, full.snapshots)
	var sky: KiteGatesSky = reduced.game.get_node(^"Sky")
	assert_eq(sky.tilt(), 0.0)
	assert_false(sky.shows_ground_marks())
	assert_true((full.game.get_node(^"Sky") as KiteGatesSky).shows_ground_marks())


# KG-16
func test_kg16_pause_in_flight() -> void:
	var plain := _run(false)
	var paused := _run(false, 400)
	assert_eq(paused.snapshots, plain.snapshots)


# The status is never sent; Sky ignores touches and clips.
func test_no_status_and_sky_before_start() -> void:
	var definition: GameDefinition = load(DEFINITION)
	var game: KiteGates = (load(definition.scene_path) as PackedScene).instantiate()
	game.setup(GameContext.new(1_234_567_891, false))
	var statuses: Array = []
	game.status_changed.connect(
		func(key: StringName, value: String) -> void: statuses.append([key, value])
	)
	add_child_autofree(game)
	assert_eq(statuses, [])
	var sky := game.get_node(^"Sky") as Control
	assert_eq(sky.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(sky.clip_contents)
