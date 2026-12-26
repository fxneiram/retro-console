extends GutTest
## TC-RUL-03, without --fixed-fps: after a frame blocked for 500 ms, the next frame
## runs exactly 8 ticks of a running game, and later frames do not catch up.

const BLOCK_MS := 500


func after_each() -> void:
	get_tree().paused = false


func test_rul03_slow_frame_runs_eight_ticks(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var driver := ContractGames.driver(path)
	var rig := ContractRig.new()
	add_child_autofree(rig)
	get_tree().paused = true
	rig.create(path, driver.run_seed)
	rig.drive(driver.touches)
	rig.start()
	get_tree().paused = false
	await TestSupport.process_frames(get_tree(), 10)
	OS.delay_msec(BLOCK_MS)
	var before := rig.recorder.ticks
	await TestSupport.process_frames(get_tree(), 1)
	assert_eq(
		rig.recorder.ticks - before, GameTime.MAX_TICKS_PER_FRAME, "8 ticks in the next frame"
	)
	assert_eq(rig.count(&"failed"), 0, "no failure")
