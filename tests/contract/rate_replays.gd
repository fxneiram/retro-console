extends GutTest
## TC-RUL-02 at other frame rates: ci/check.sh runs this file with --fixed-fps 30
## (2 ticks in each frame) and with --fixed-fps 7 (8 or more). The replays give the
## stored score and hash, and the frames really had those ticks.

## The rate given with --fixed-fps. The engine consumes that argument, so
## ci/check.sh passes the same value in FIXED_FPS.
var _fps := int(OS.get_environment("FIXED_FPS"))


func after_each() -> void:
	get_tree().paused = false


func test_rul02_replays_at_this_frame_rate(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	assert_gt(_fps, 0, "FIXED_FPS is set")
	if _fps <= 0:
		return
	# 60 / 30 is exactly 2. At 7 frames per second a frame has 8 or 9 ticks: with
	# --fixed-fps the engine does not apply the limit of 8 (docs/testing/strategy.md).
	var fewest := GameTime.TICKS_PER_SECOND / _fps
	var most := (GameTime.TICKS_PER_SECOND + _fps - 1) / _fps
	for entry: Dictionary in ContractGames.replays(path):
		var rig := ContractRig.new()
		add_child_autofree(rig)
		var outcome: Dictionary = await rig.replay(path, entry)
		var label := "%s seed %d" % [path, int(entry["seed"])]
		assert_eq(outcome["score"], int(entry["score"]), "score of " + label)
		assert_eq(outcome["hash"], entry["hash"], "hash of " + label)
		var per_frame := rig.recorder.ticks_per_frame()
		# The first and the last frame of a run may hold fewer ticks.
		var inner := Array(per_frame.slice(1, per_frame.size() - 1))
		assert_gte(inner.min(), fewest, "fewest ticks in one frame, " + label)
		assert_lte(inner.max(), most, "most ticks in one frame, " + label)
		rig.queue_free()
