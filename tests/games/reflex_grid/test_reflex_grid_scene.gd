extends GutTest
## The scene of Reflex Grid (docs/games/reflex-grid.md#test-scenarios): RG-14, RG-15,
## and TC-SES-05 and TC-SES-15 for this game.

const DEFINITION := "res://games/reflex_grid/definition.tres"
const DRIVER := "res://tests/games/reflex_grid/driver.gd"


class Run:
	extends RefCounted
	var game: ReflexGrid
	var driver: GameDriver
	var touch_tick := 0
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


## The game with the driver's seed, stepped by the test one tick at a time.
func _run(reduced_motion: bool, on_tick: Callable = Callable()) -> Run:
	var run := Run.new()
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
	run.game.start()
	while run.finished == 0 and run.ticks < run.driver.max_ticks:
		var snapshot := run.game.debug_snapshot()
		for event in run.driver.touches(snapshot["tick"], snapshot):
			run.game._gui_input(event)
		run.game._physics_process(1.0 / 60.0)
		run.ticks += 1
		run.snapshots.append(run.game.debug_snapshot())
		if run.over_at < 0 and run.snapshots.back()["is_over"]:
			run.over_at = run.ticks
		if on_tick.is_valid():
			on_tick.call(run)
	for i in 40:
		run.game._physics_process(1.0 / 60.0)
	return run


# RG-14
func test_rg14_finished_once_after_the_end() -> void:
	var run := _run(false)
	assert_gt(run.over_at, 0)
	assert_eq(run.finished, 1)
	assert_eq(run.finished_at - run.over_at, ReflexGridTuning.END_TICKS)
	var lives_lost := 0
	for i in range(1, run.snapshots.size()):
		if run.snapshots[i]["lives"] < run.snapshots[i - 1]["lives"]:
			lives_lost += 1
	assert_eq(lives_lost, 3)
	assert_eq(run.cues.count(&"bad"), 2, "no bad for the last life")
	assert_gt(run.cues.count(&"good"), 0)
	assert_eq(run.result.score, run.snapshots.back()["score"])
	assert_eq(run.result.details.size(), 3)


# RG-15
func test_rg15_reduced_motion_changes_only_the_picture() -> void:
	var alphas: Array[float] = []
	var record := func(run: Run) -> void:
		var board: ReflexGridBoard = run.game.get_node(^"Board")
		for cell: int in board._marks:
			if board._marks[cell][0] == ReflexGridRules.Mark.HIT:
				alphas.append(board._mark_alpha(board._marks[cell]))
	var full := _run(false)
	var reduced := _run(true, record)
	assert_eq(reduced.snapshots, full.snapshots)
	assert_false(alphas.is_empty())
	assert_eq(alphas.min(), 1.0, "marks do not fade with reduced motion")
	var faded: Array[float] = []
	var record_full := func(run: Run) -> void:
		var board: ReflexGridBoard = run.game.get_node(^"Board")
		for cell: int in board._marks:
			if board._marks[cell][0] == ReflexGridRules.Mark.HIT:
				faded.append(board._mark_alpha(board._marks[cell]))
	_run(false, record_full)
	assert_lt(faded.min(), 1.0, "marks fade with full motion")


# The status shows the lives from the start.
func test_status_and_board_before_start() -> void:
	var definition: GameDefinition = load(DEFINITION)
	var game: ReflexGrid = (load(definition.scene_path) as PackedScene).instantiate()
	game.setup(GameContext.new(1_234_567_891, false))
	var statuses: Array = []
	game.status_changed.connect(
		func(key: StringName, value: String) -> void: statuses.append([key, value])
	)
	add_child_autofree(game)
	assert_eq(statuses, [[&"REFLEX_GRID_LIVES", "3"]])
	assert_eq(game.get_node(^"Board").mouse_filter, Control.MOUSE_FILTER_IGNORE)
