extends GutTest
## The replay runner (docs/testing/strategy.md#replays) for every game of GameList
## and the fake contract games: TC-RUL-01 on the rules, TC-RUL-02 in the scene at
## one tick per frame with and without pauses, and TC-RUL-06. The other frame rates
## are rate_replays.gd, the slow frame real_replays.gd. TC-RUL-04 and TC-RUL-05
## need each game's own values and are in tests/games/<id>/.

const MIN_ENTRIES := 3


func after_each() -> void:
	get_tree().paused = false


func _entries(path: String) -> Array:
	var entries := ContractGames.replays(path)
	assert_gte(entries.size(), MIN_ENTRIES, "%s has at least three replays" % path)
	return entries


# TC-RUL-01
func test_rul01_replays_on_the_rules(path: String = use_parameters(ContractGames.paths())) -> void:
	var rules := ContractGames.rules_script(path)
	var ends := 0
	for entry: Dictionary in _entries(path):
		var outcome := ReplayRunner.run_rules(rules, entry)
		var label := "%s seed %d" % [path, int(entry["seed"])]
		assert_eq(outcome["score"], int(entry["score"]), "score of " + label)
		assert_eq(outcome["hash"], entry["hash"], "hash of " + label)
		if outcome["over"]:
			ends += 1
	assert_gt(ends, 0, "one replay reaches the end of a run")


# The touches made from a replay give back exactly its actions in every tick.
func test_replay_touches_give_back_the_actions(
	path: String = use_parameters(ContractGames.paths())
) -> void:
	var driver := ContractGames.driver(path)
	for entry: Dictionary in _entries(path):
		var touches := ReplayTouches.new(driver.gesture, driver.report_release)
		var touch := GameTouch.new(driver.gesture, driver.report_release)
		var by_tick := ReplayRunner.actions_by_tick(entry)
		var differing := 0
		for tick in int(entry["ticks"]):
			var actions: PackedInt32Array = by_tick.get(tick, PackedInt32Array())
			for event in touches.for_actions(actions):
				touch.handle(event)
			if touch.take_actions() != actions:
				differing += 1
		assert_eq(differing, 0, "%s seed %d: ticks with other actions" % [path, entry["seed"]])


# TC-RUL-02, one tick per frame, without and with a freeze at three places.
func test_rul02_replays_in_the_scene(path: String = use_parameters(ContractGames.paths())) -> void:
	for entry: Dictionary in _entries(path):
		var ticks := int(entry["ticks"])
		var pauses := _three_free_ticks(path, entry)
		var none: Array[int] = []
		for with_pauses: bool in [false, true]:
			var rig := ContractRig.new()
			add_child_autofree(rig)
			var outcome: Dictionary = await rig.replay(path, entry, pauses if with_pauses else none)
			var label := "%s seed %d, pauses %s" % [path, int(entry["seed"]), with_pauses]
			assert_eq(outcome["ticks"], ticks, "ticks of " + label)
			assert_eq(outcome["score"], int(entry["score"]), "score of " + label)
			assert_eq(outcome["hash"], entry["hash"], "hash of " + label)
			assert_eq(rig.count(&"failed"), 0, "no failure in " + label)
			rig.queue_free()


## Three ticks near a quarter, a half and three quarters of the entry before which
## no finger is down, because a freeze forgets a held finger on purpose.
func _three_free_ticks(path: String, entry: Dictionary) -> Array[int]:
	var driver := ContractGames.driver(path)
	var touches := ReplayTouches.new(driver.gesture, driver.report_release)
	var by_tick := ReplayRunner.actions_by_tick(entry)
	var ticks := int(entry["ticks"])
	var chosen: Array[int] = []
	var quarter := 1
	for tick in ticks:
		touches.for_actions(by_tick.get(tick, PackedInt32Array()))
		if quarter < 4 and tick + 1 >= ticks * quarter / 4 and touches.is_free():
			chosen.append(tick + 1)
			quarter += 1
	assert_eq(chosen.size(), 3, "three ticks without a held finger")
	return chosen


# TC-RUL-06
func test_rul06_milliseconds_to_ticks() -> void:
	var expected := {0: 0, 1: 1, 16: 1, 17: 2, 500: 30, 1000: 60}
	for ms: int in expected:
		assert_eq(GameTime.ticks_from_ms(ms), expected[ms], "%d ms" % ms)
	assert_eq(GameTime.ms_from_ticks(30), 500, "30 ticks are 500 ms")
	assert_eq(GameTime.ms_from_ticks(1), 17, "1 tick is shown as 17 ms")
