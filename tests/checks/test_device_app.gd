extends GutTest
## The test app of docs/testing/strategy.md#test-app, as far as a computer can check
## it before DV-01 to DV-03: the main scene of the feature device_tests, the menu,
## the GUT set of the Tests screen, and the timed actions with few repetitions.

const PROJECT := "res://project.godot"
const MENU := "res://tests/device/device_menu.tscn"
const DeviceTests := preload("res://tests/device/device_tests.gd")


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()


func test_feature_names_the_menu() -> void:
	var project := ConfigFile.new()
	assert_eq(project.load(PROJECT), OK)
	assert_eq(project.get_value("application", "run/main_scene.device_tests", ""), MENU)
	assert_eq(project.get_value("application", "run/main_scene", ""), "res://app/app.tscn")


func test_menu_has_two_buttons() -> void:
	var menu: Control = autofree(load(MENU).instantiate())
	var buttons := menu.get_node(^"Buttons")
	assert_eq(buttons.get_child_count(), 2)
	assert_eq((buttons.get_node(^"TestsButton") as Button).text, "Tests")
	assert_eq((buttons.get_node(^"TimingsButton") as Button).text, "Timings")
	for path: String in [menu.get(&"TESTS"), menu.get(&"TIMINGS")]:
		assert_true(ResourceLoader.exists(path), path)


func test_tests_screen_runs_the_device_set() -> void:
	var options := DeviceTests.options()
	assert_eq(options["junit_xml_file"], "user://device_tests.xml")
	assert_eq(options["dirs"], [])
	assert_false(options["should_exit"])
	assert_eq(options["tests"].size(), 4)
	for path: String in options["tests"]:
		assert_true(FileAccess.file_exists(path), path)
		assert_true(path.get_file().begins_with("test_"), path)
	assert_true(FileAccess.file_exists(options["pre_run_script"]))


func test_timing_stats() -> void:
	var stats := TimingStats.of(PackedInt64Array([5000, 1000, 3000, 2000, 4000]))
	assert_eq(stats.count, 5)
	assert_eq(stats.median_usec, 3000)
	assert_eq(stats.p95_usec, 5000)
	assert_eq(stats.max_usec, 5000)
	assert_eq(TimingStats.rank(20, 95), 19)
	assert_eq(TimingStats.rank(10_000, 95), 9500)
	assert_eq(TimingStats.rank(1, 50), 1)
	assert_eq(TimingStats.of(PackedInt64Array()).count, 0)
	assert_string_contains(stats.line("x"), "median 3.00  p95 5.00  max 5.00 ms")


# More steps than one replay has, so the entries repeat.
func test_step_timings_for_every_game() -> void:
	for path in GameList.DEFINITION_PATHS:
		var times := DeviceTimings.time_steps(path, 8000)
		assert_eq(times.size(), 8000, path)
		assert_true(Array(times).all(func(t: int) -> bool: return t >= 0), path)


func test_record_write_timings() -> void:
	var directory := TestSupport.new_directory()
	var times := DeviceTimings.time_record_writes(directory, 3)
	assert_eq(times.size(), 3)
	var records := Records.new(LocalStore.new(directory))
	assert_eq(records.best(&"reflex_grid"), 2)
	assert_eq(records.best(&"neon_dodge"), 1_234_567)


func test_navigation_timings_with_two_repetitions() -> void:
	var timings := DeviceTimings.new()
	timings.navigation_repetitions = 2
	add_child_autofree(timings)
	var times: Dictionary = await timings.time_navigation(GameList.DEFINITION_PATHS[0])
	for key: String in ["ready", "again", "library"]:
		var series: PackedInt64Array = times[key]
		assert_eq(series.size(), 2, key)
		assert_true(Array(series).all(func(t: int) -> bool: return t > 0), key)
