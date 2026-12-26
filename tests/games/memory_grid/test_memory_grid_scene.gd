extends GutTest
## The scene of Memory Grid (docs/games/memory-grid.md#test-scenarios): MG-15 to MG-17.

const DEFINITION := "res://games/memory_grid/definition.tres"
const DRIVER := "res://tests/games/memory_grid/driver.gd"


class Run:
	extends RefCounted
	var game: MemoryGrid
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


# MG-15
func test_mg15_finished_once_after_the_end() -> void:
	var run := _run(false)
	assert_gt(run.over_at, 0)
	assert_eq(run.finished, 1)
	assert_eq(run.finished_at - run.over_at, MemoryGridTuning.END_TICKS)
	var misses := MemoryGridTuning.tries(1)
	assert_eq(run.cues.count(&"bad"), misses - 1, "no bad for the last miss")
	assert_eq(run.cues.count(&"level_up"), 1)
	assert_eq(run.cues.count(&"good"), 6)
	assert_eq(run.result.score, run.snapshots.back()["score"])
	assert_eq(run.result.details[0].value, "1")


# MG-16
func test_mg16_reduced_motion_changes_only_the_picture() -> void:
	var weights: Array[float] = []
	var record := func(run: Run) -> void:
		var board: MemoryGridBoard = run.game.get_node(^"Board")
		for card: int in board._matches:
			weights.append(board.match_weight(card))
	var full := _run(false)
	var reduced := _run(true, record)
	assert_eq(reduced.snapshots, full.snapshots)
	assert_false(weights.is_empty())
	assert_eq(weights.min(), 1.0, "no fade with reduced motion")
	var faded: Array[float] = []
	var record_full := func(run: Run) -> void:
		var board: MemoryGridBoard = run.game.get_node(^"Board")
		for card: int in board._matches:
			faded.append(board.match_weight(card))
	_run(false, record_full)
	assert_lt(faded.min(), 1.0, "a fade with full motion")


## Ticks from the start of a miss on the second board until its cards close.
func _ticks_to_close(pause_frames: int) -> int:
	var run := Run.new()
	_game(false, run)
	while run.ticks < run.driver.max_ticks:
		_tick(run)
		var snapshot: Dictionary = run.snapshots.back()
		if snapshot["level"] == 1 and snapshot["phase"] == MemoryGridRules.Phase.COMPARE:
			break
	run.game.on_pause()
	for frame in pause_frames:
		run.game.queue_redraw()
	run.game.on_resume()
	var counted := 0
	while run.snapshots.back()["phase"] == MemoryGridRules.Phase.COMPARE:
		run.game._physics_process(1.0 / 60.0)
		run.ticks += 1
		run.snapshots.append(run.game.debug_snapshot())
		counted += 1
	return counted


# MG-17
func test_mg17_pause_keeps_the_remaining_view() -> void:
	var without := _ticks_to_close(0)
	var with_pause := _ticks_to_close(300)
	assert_eq(with_pause, without)
	assert_eq(without, MemoryGridTuning.show_ticks(1))


# The status shows the tries from the start, and Board ignores touches.
func test_status_and_board_before_start() -> void:
	var definition: GameDefinition = load(DEFINITION)
	var game: MemoryGrid = (load(definition.scene_path) as PackedScene).instantiate()
	game.setup(GameContext.new(1_234_567_891, false))
	var statuses: Array = []
	game.status_changed.connect(
		func(key: StringName, value: String) -> void: statuses.append([key, value])
	)
	add_child_autofree(game)
	assert_eq(statuses, [[&"MEMORY_GRID_TRIES", "10"]])
	assert_eq(game.get_node(^"Board").mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(game.get_node(^"Board").texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_not_null((game.get_node(^"Board") as MemoryGridBoard).symbols)
