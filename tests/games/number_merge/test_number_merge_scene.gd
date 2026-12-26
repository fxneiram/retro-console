extends GutTest
## The scene of Number Merge (docs/games/number-merge.md#test-scenarios): NM-15 to NM-17.

const DEFINITION := "res://games/number_merge/definition.tres"
const DRIVER := "res://tests/games/number_merge/driver.gd"


class Run:
	extends RefCounted
	var game: NumberMerge
	var driver: GameDriver
	var finished := 0
	var result: GameResult
	var cues_by_tick: Array[Array] = []
	var snapshots: Array[Dictionary] = []
	var over_at := -1
	var finished_at := -1
	var ticks := 0
	var step_cues: Array[StringName] = []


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
	run.game.sound_requested.connect(func(cue: StringName) -> void: run.step_cues.append(cue))
	add_child_autofree(run.game)
	run.game.set_physics_process(false)
	run.game.start()


func _tick(run: Run) -> void:
	var snapshot := run.game.debug_snapshot()
	for event in run.driver.touches(snapshot["tick"], snapshot):
		run.game._gui_input(event)
	run.step_cues = []
	run.game._physics_process(1.0 / 60.0)
	run.cues_by_tick.append(run.step_cues)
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
	return run


# NM-15
func test_nm15_finished_once_and_one_cue_a_step() -> void:
	var run := _run(false)
	assert_gt(run.over_at, 0)
	assert_eq(run.finished, 1)
	assert_eq(run.finished_at - run.over_at, NumberMergeTuning.END_TICKS)
	var sevens := 0
	var goods := 0
	for cues: Array in run.cues_by_tick:
		assert_false(cues.has(&"seven") and cues.has(&"good"), "seven and good in one step")
		sevens += cues.count(&"seven")
		goods += cues.count(&"good")
	assert_eq(sevens, run.snapshots.back()["sevens"])
	assert_gt(goods, 0)
	assert_eq(run.result.score, run.snapshots.back()["score"])


# NM-16
func test_nm16_reduced_motion_changes_only_the_picture() -> void:
	var shares: Array[float] = []
	var record := func(run: Run) -> void:
		var board: NumberMergeBoard = run.game.get_node(^"Board")
		shares.append(board.pull_share())
	var full := _run(false)
	var reduced := _run(true, record)
	assert_eq(reduced.snapshots, full.snapshots)
	assert_eq(shares.max(), 0.0, "pulled numbers do not move with reduced motion")
	var moving: Array[float] = []
	var record_full := func(run: Run) -> void:
		var board: NumberMergeBoard = run.game.get_node(^"Board")
		moving.append(board.pull_share())
	_run(false, record_full)
	assert_gt(moving.max(), 0.0, "pulled numbers move with full motion")


## Ticks from the press of the first move until the phase leaves PULL.
func _wave_ticks(pause_frames: int) -> int:
	var run := Run.new()
	_game(false, run)
	while run.snapshots.is_empty() or run.snapshots.back()["phase"] != NumberMergeRules.Phase.PULL:
		_tick(run)
	run.game.on_pause()
	for frame in pause_frames:
		run.game.queue_redraw()
	run.game.on_resume()
	var counted := 0
	while run.snapshots.back()["phase"] == NumberMergeRules.Phase.PULL:
		run.game._physics_process(1.0 / 60.0)
		run.snapshots.append(run.game.debug_snapshot())
		counted += 1
	return counted


# NM-17
func test_nm17_pause_during_a_wave() -> void:
	var without := _wave_ticks(0)
	assert_eq(_wave_ticks(300), without)
	assert_eq(without % NumberMergeTuning.PULL_TICKS, 0)


# The status shows 0 sevens from the start, and Board ignores touches.
func test_status_and_board_before_start() -> void:
	var definition: GameDefinition = load(DEFINITION)
	var game: NumberMerge = (load(definition.scene_path) as PackedScene).instantiate()
	game.setup(GameContext.new(1_234_567_891, false))
	var statuses: Array = []
	game.status_changed.connect(
		func(key: StringName, value: String) -> void: statuses.append([key, value])
	)
	add_child_autofree(game)
	assert_eq(statuses, [[&"NUMBER_MERGE_SEVENS", "0"]])
	assert_eq(game.get_node(^"Board").mouse_filter, Control.MOUSE_FILTER_IGNORE)
