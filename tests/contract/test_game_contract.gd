extends GutTest
## CT-01 to CT-20 (docs/architecture/contracts.md#contract-tests), for every game of
## GameList and the fake contract games. Each test receives a definition path; the
## game's driver supplies the inputs of a complete run. A new game needs no change
## here, only its tests/games/<id>/driver.gd.

const PROBE_TICK := 30
const AFTER_END_FRAMES := 60
const PAUSE_FRAMES := 120
const SHORT_TICKS := 60
const CORNERS: Array[Vector2i] = [
	Vector2i(336, 480), Vector2i(0, 0), Vector2i(671, 0), Vector2i(0, 959), Vector2i(671, 959)
]
const STATUS_LABEL_LENGTH := 12
const STATUS_VALUE_LENGTH := 10
const DETAIL_LABEL_LENGTH := 22
const TEXTS := "res://texts/texts.csv"


func after_each() -> void:
	get_tree().paused = false


func _rig() -> ContractRig:
	var rig := ContractRig.new()
	add_child_autofree(rig)
	return rig


## A rig whose game is initialized with the driver's seed and started, tree paused.
func _started(path: String, driver: GameDriver, reduced_motion := false) -> ContractRig:
	var rig := _rig()
	get_tree().paused = true
	rig.create(path, driver.run_seed, reduced_motion)
	rig.drive(driver.touches)
	rig.start()
	return rig


## A complete run with the driver. Pauses come before the ticks named.
func _run(
	path: String, pauses: Array[int] = [], during_pause := Callable(), reduced_motion := false
) -> ContractRig:
	var driver := ContractGames.driver(path)
	var rig := _started(path, driver, reduced_motion)
	await rig.play(driver.max_ticks, pauses, during_pause)
	assert_true(rig.ended(), "%s ended within %d ticks" % [path, driver.max_ticks])
	return rig


## A run without the driver: only the probe touches in [param extra], by tick, for
## [param ticks] ticks, with one freeze before [param pause_before] if it is not -1.
func _probe(
	path: String,
	extra: Dictionary[int, Array],
	ticks: int,
	pause_before := -1,
	during_pause := Callable()
) -> ContractRig:
	var rig := _started(path, ContractGames.driver(path))
	rig.drive(Callable())
	rig.feeder.extra = extra
	var pauses: Array[int] = []
	if pause_before >= 0:
		pauses.append(pause_before)
	await rig.play(ticks, pauses, during_pause)
	return rig


func _orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _details(result: GameResult) -> Array:
	var found := []
	for detail in result.details:
		found.append([detail.label_key, detail.value])
	return found


## The ticks, after the first and before the last, before which no finger is down.
func _free_ticks(rig: ContractRig) -> Array[int]:
	var free: Array[int] = []
	for tick in range(1, rig.recorder.ticks):
		if rig.feeder.free_after[tick - 1]:
			free.append(tick)
	return free


## Three free ticks near a quarter, a half and three quarters of the run.
func _three_pauses(rig: ContractRig) -> Array[int]:
	var free := _free_ticks(rig)
	var chosen: Array[int] = []
	for quarter: int in [1, 2, 3]:
		var wanted: int = rig.recorder.ticks * quarter / 4
		for tick in free:
			if tick >= wanted and not tick in chosen:
				chosen.append(tick)
				break
	assert_eq(chosen.size(), 3, "three ticks without a held finger")
	return chosen


## The two runs had the same snapshot in every tick.
func _assert_same_ticks(run: ContractRig, reference: ContractRig) -> void:
	var a := run.recorder.snapshots
	var b := reference.recorder.snapshots
	assert_eq(a.size(), b.size(), "same number of ticks")
	for tick in mini(a.size(), b.size()):
		if a[tick] != b[tick]:
			fail_test("tick %d differs: %s against %s" % [tick, a[tick], b[tick]])
			return


func _event(kind: GameDriver.Step, finger: int, at: Vector2i) -> InputEvent:
	return GameDriver.event(kind, finger, at)


# CT-01
func test_ct01_root_is_a_mini_game_of_playfield_size(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var scene := load(ContractGames.definition(path).scene_path) as PackedScene
	var root := scene.instantiate()
	assert_true(root is MiniGame, "the root is a MiniGame")
	if root is Control:
		assert_eq((root as Control).size, Vector2(672, 960), "672 × 960")
	root.free()


# CT-02
func test_ct02_setup_while_paused_emits_at_most_status(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var rig := _rig()
	get_tree().paused = true
	rig.create(path, ContractGames.driver(path).run_seed)
	await TestSupport.process_frames(get_tree(), 3)
	for entry in rig.signals:
		assert_eq(entry[1], &"status_changed", "only status_changed after setup")


# CT-03
func test_ct03_no_signal_without_start(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var rig := _rig()
	get_tree().paused = true
	rig.create(path, ContractGames.driver(path).run_seed)
	await TestSupport.process_frames(get_tree(), 1)
	rig.signals.clear()
	get_tree().paused = false
	await TestSupport.physics_frames(get_tree(), SHORT_TICKS)
	assert_eq(rig.signals, [], "no signal in 60 ticks without start")


# CT-04
func test_ct04_free_without_start_leaves_nothing(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var before := _orphans()
	var rig := _rig()
	get_tree().paused = true
	rig.create(path, ContractGames.driver(path).run_seed)
	await TestSupport.process_frames(get_tree(), 2)
	rig.discard()
	await TestSupport.process_frames(get_tree(), 3)
	assert_eq(_orphans(), before, "no orphan node")


# CT-05
func test_ct05_start_and_sixty_ticks(path: String = use_parameters(ContractGames.paths())) -> void:
	var rig := _started(path, ContractGames.driver(path))
	rig.drive(Callable())
	get_tree().paused = false
	await TestSupport.physics_frames(get_tree(), SHORT_TICKS)
	assert_gt(rig.recorder.ticks, SHORT_TICKS - 2, "the game ticked")


# CT-06
func test_ct06_start_does_not_end_the_run(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var rig := _rig()
	get_tree().paused = true
	rig.create(path, ContractGames.driver(path).run_seed)
	rig.start()
	assert_eq(rig.count(&"finished") + rig.count(&"failed"), 0, "nothing ends inside start")


# CT-07
func test_ct07_driver_ends_with_one_valid_result(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var rig := await _run(path)
	assert_eq(rig.count(&"finished"), 1, "finished once")
	assert_eq(rig.count(&"failed"), 0, "never failed")
	assert_true(GameSession.is_valid_result(rig.result()), "a valid result")


# CT-08
func test_ct08_result_equals_last_score(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var rig := await _run(path)
	var scores := rig.arguments(&"score_changed")
	var last: int = scores.back()[0] if not scores.is_empty() else 0
	assert_not_null(rig.result())
	if rig.result() != null:
		assert_eq(rig.result().score, last, "the result's score is the last score_changed")


# CT-09
func test_ct09_nothing_after_the_end(path: String = use_parameters(ContractGames.paths())) -> void:
	var rig := await _run(path)
	var count := rig.signals.size()
	get_tree().paused = false
	await TestSupport.physics_frames(get_tree(), AFTER_END_FRAMES)
	assert_eq(rig.signals.size(), count, "no signal in 60 frames after the end")


# CT-10
func test_ct10_pause_keeps_state_and_silence(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var driver := ContractGames.driver(path)
	var rig := _started(path, driver)
	await rig.play(SHORT_TICKS)
	get_tree().paused = true
	var before := rig.game.debug_snapshot().duplicate(true)
	assert_false(before.is_empty(), "debug_snapshot is not empty")
	rig.game.on_pause()
	var count := rig.signals.size()
	await TestSupport.process_frames(get_tree(), PAUSE_FRAMES)
	assert_eq(rig.signals.size(), count, "no signal while paused")
	assert_eq(rig.game.debug_snapshot(), before, "the snapshot did not change")


# CT-11. Reference: the same touch released before the tick at which the other run
# was frozen. With a correct forget, both runs take the same actions in every tick.
func test_ct11_touch_held_over_a_pause_is_forgotten(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var at := ContractGames.driver(path).probe_at
	var moved := at + Vector2i(30, 30)
	var frozen_at := PROBE_TICK + 10
	var after: Dictionary[int, Array] = {
		PROBE_TICK: [_event(GameDriver.Step.PRESS, 0, at)],
		frozen_at + 2: [_event(GameDriver.Step.MOVE, 0, moved)],
		frozen_at + 4: [_event(GameDriver.Step.RELEASE, 0, moved)],
	}
	var release_while_frozen := func() -> void:
		Input.parse_input_event(_event(GameDriver.Step.RELEASE, 0, at))
		Input.flush_buffered_events()
	var held := await _probe(path, after, frozen_at + 30, frozen_at, release_while_frozen)
	var reference_touches := after.duplicate()
	reference_touches[frozen_at] = [_event(GameDriver.Step.RELEASE, 0, at)]
	var reference := await _probe(path, reference_touches, frozen_at + 30)
	_assert_same_ticks(held, reference)


# CT-12
func test_ct12_pauses_do_not_change_the_result(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var plain := await _run(path)
	var paused := await _run(path, _three_pauses(plain))
	assert_eq(paused.result().score, plain.result().score, "equal scores")
	assert_eq(_details(paused.result()), _details(plain.result()), "equal details")


# CT-13
func test_ct13_two_instances_give_one_result(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var first := await _run(path)
	var second := await _run(path)
	assert_ne(first.game, second.game, "two instances")
	assert_eq(second.result().score, first.result().score, "equal scores")
	assert_eq(_details(second.result()), _details(first.result()), "equal details")


# CT-14
func test_ct14_free_in_the_middle_of_a_run(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var before := _orphans()
	var driver := ContractGames.driver(path)
	var rig := _started(path, driver)
	await rig.play(SHORT_TICKS)
	var count := rig.signals.size()
	rig.discard()
	get_tree().paused = false
	await TestSupport.physics_frames(get_tree(), SHORT_TICKS)
	assert_eq(rig.signals.size(), count, "no later signal")
	assert_eq(_orphans(), before, "no orphan node")


# CT-15
func test_ct15_reduced_motion_changed_in_a_pause(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var plain := await _run(path)
	var middle: Array[int] = [_three_pauses(plain)[1]]
	var changed: Array[ContractRig] = []
	var flip := func() -> void: changed[0].context.reduced_motion = true
	var driver := ContractGames.driver(path)
	var rig := _started(path, driver)
	changed.append(rig)
	await rig.play(driver.max_ticks, middle, flip)
	assert_true(rig.context.reduced_motion, "changed during the pause")
	assert_eq(rig.result().score, plain.result().score, "same score")


# CT-16
func test_ct16_contract_keys_have_texts(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var rig := await _run(path)
	var texts := _texts()
	var limits: Dictionary[StringName, int] = {}
	for status in rig.arguments(&"status_changed"):
		limits[status[0]] = STATUS_LABEL_LENGTH
		assert_lte((status[1] as String).length(), STATUS_VALUE_LENGTH, "status value length")
	for detail in rig.result().details:
		limits[detail.label_key] = mini(limits.get(detail.label_key, 999), DETAIL_LABEL_LENGTH)
	for language in Languages.ACTIVE:
		for key in limits:
			var text: String = texts.get(language, {}).get(String(key), "")
			assert_false(text.is_empty(), "%s has a text in %s" % [key, language])
			assert_lte(text.length(), limits[key], "%s fits in %s" % [key, language])


func _texts() -> Dictionary:
	var by_language := {}
	var file := FileAccess.open(TEXTS, FileAccess.READ)
	var header := file.get_csv_line()
	for column in range(1, header.size()):
		by_language[StringName(header[column])] = {}
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() < header.size():
			continue
		for column in range(1, header.size()):
			by_language[StringName(header[column])][line[0]] = line[column]
	return by_language


# CT-17
func test_ct17_sounds_are_declared(path: String = use_parameters(ContractGames.paths())) -> void:
	var rig := await _run(path)
	var declared := ContractGames.definition(path).sound_cues
	for sound in rig.arguments(&"sound_requested"):
		assert_has(declared, sound[0], "%s is declared" % sound[0])


# CT-18
func test_ct18_no_forbidden_names(path: String = use_parameters(ContractGames.paths())) -> void:
	var found := ForbiddenNames.search(path)
	assert_eq(found, [], "no forbidden name in the game's files")


# CT-19
func test_ct19_only_the_root_takes_touches(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var driver := ContractGames.driver(path)
	var rig := _started(path, driver)
	var presses := [0]
	rig.game.gui_input.connect(
		func(event: InputEvent) -> void:
			if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
				presses[0] += 1
	)
	await rig.play(2)
	await _press_everywhere(rig, presses, "at the start")
	await rig.play(driver.max_ticks)
	await _press_everywhere(rig, presses, "at the end")
	assert_eq(rig.touchable, [], "no control created during the run takes touches")


func _press_everywhere(rig: ContractRig, presses: Array, when: String) -> void:
	assert_eq(rig.touchable_now(), [], "no control takes touches " + when)
	get_tree().paused = false
	presses[0] = 0
	for corner in CORNERS:
		TestSupport.tap(Vector2(corner) + Vector2(0.5, 0.5), 3)
		await TestSupport.physics_frames(get_tree(), 1)
	assert_eq(presses[0], CORNERS.size(), "the root received five presses " + when)


# CT-20. Reference: in a press game a tap alone at the same tick and place; in any
# other game no second finger at all.
func test_ct20_second_finger(path: String = use_parameters(ContractGames.paths())) -> void:
	var driver := ContractGames.driver(path)
	var at := driver.probe_at
	var second := at + Vector2i(40, 0)
	var two_fingers: Dictionary[int, Array] = {
		PROBE_TICK: [_event(GameDriver.Step.PRESS, 0, at)],
		PROBE_TICK + 5: [_event(GameDriver.Step.PRESS, 1, second)],
		PROBE_TICK + 6: [_event(GameDriver.Step.MOVE, 1, second + Vector2i(60, 60))],
		PROBE_TICK + 7: [_event(GameDriver.Step.RELEASE, 1, second + Vector2i(60, 60))],
		PROBE_TICK + 12: [_event(GameDriver.Step.RELEASE, 0, at)],
	}
	var reference_touches: Dictionary[int, Array] = {
		PROBE_TICK: [_event(GameDriver.Step.PRESS, 0, at)],
		PROBE_TICK + 12: [_event(GameDriver.Step.RELEASE, 0, at)],
	}
	var press_game := driver.gesture == GameTouch.Gesture.PRESS and not driver.report_release
	if press_game:
		reference_touches[PROBE_TICK + 1] = [_event(GameDriver.Step.RELEASE, 0, at)]
		reference_touches[PROBE_TICK + 5] = [_event(GameDriver.Step.PRESS, 0, second)]
		reference_touches[PROBE_TICK + 7] = [_event(GameDriver.Step.RELEASE, 0, second)]
		reference_touches.erase(PROBE_TICK + 12)
	var ticks := PROBE_TICK + 40
	var both := await _probe(path, two_fingers, ticks)
	var reference := await _probe(path, reference_touches, ticks)
	_assert_same_ticks(both, reference)
