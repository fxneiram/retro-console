extends GutTest
## TC-REC-01, TC-REC-02, TC-REC-07 and the rules of Settings
## (docs/architecture/data-models.md).

var _dir: String


func before_each() -> void:
	_dir = TestSupport.new_directory()


# TC-REC-01
func test_new_record_rules() -> void:
	var records := Records.new(LocalStore.new(_dir))
	var zero := records.submit(&"reflex_grid", 0)
	assert_false(zero.is_new)
	assert_eq(records.best(&"reflex_grid"), Records.NO_RECORD, "after 0 there is still no record")
	assert_true(records.submit(&"reflex_grid", 1).is_new)
	var nine := records.submit(&"memory_grid", 9)
	assert_true(nine.is_new)
	assert_false(records.submit(&"memory_grid", 9).is_new, "equal is not new")
	assert_true(records.submit(&"memory_grid", 10).is_new)
	assert_false(records.submit(&"memory_grid", 9).is_new)
	var eleven := records.submit(&"memory_grid", 11)
	assert_true(eleven.is_new)
	assert_eq(eleven.best, 11)


# TC-REC-02
func test_record_survives_a_new_store() -> void:
	Records.new(LocalStore.new(_dir)).submit(&"reflex_grid", 11)
	assert_eq(Records.new(LocalStore.new(_dir)).best(&"reflex_grid"), 11)


# TC-REC-07
func test_invalid_stored_entries_are_dropped() -> void:
	var text := (
		JSON
		. stringify(
			{
				"best":
				{
					"reflex_grid": 4120,
					"memory_grid": "text",
					"pixel_runner": -1,
					"number_merge": 6.5,
					"neon_dodge": 10_000_000,
					"future_game": 77,
				},
				"version": 1,
			}
		)
	)
	TestSupport.write_file(_dir, "records.json", text)
	var records := Records.new(LocalStore.new(_dir))
	records.submit(&"reflex_grid", 5000)
	var again := Records.new(LocalStore.new(_dir))
	assert_eq(again.best(&"reflex_grid"), 5000)
	assert_eq(again.best(&"future_game"), 77, "a valid entry of an unknown game remains")
	for id: StringName in [&"memory_grid", &"pixel_runner", &"number_merge", &"neon_dodge"]:
		assert_eq(again.best(id), Records.NO_RECORD, id)


func test_a_score_without_record_writes_nothing() -> void:
	var store := FakeLocalStore.new()
	var records := Records.new(store)
	records.submit(&"reflex_grid", 0)
	assert_eq(store.writes.get(&"records", 0), 0)
	watch_signals(records)
	records.submit(&"reflex_grid", 5)
	assert_eq(store.writes[&"records"], 1)
	assert_signal_emit_count(records, "changed", 1)


func test_record_stays_in_memory_when_saving_fails() -> void:
	var store := FakeLocalStore.new()
	store.fail_writes = true
	var records := Records.new(store)
	assert_true(records.submit(&"reflex_grid", 5).is_new)
	assert_eq(records.best(&"reflex_grid"), 5)


func test_erase_all_in_memory_only() -> void:
	var store := FakeLocalStore.new()
	store.fail_erase = true
	var records := Records.new(store)
	records.submit(&"reflex_grid", 5)
	assert_false(records.erase_all())
	assert_eq(records.best(&"reflex_grid"), Records.NO_RECORD)


func test_settings_defaults() -> void:
	var settings := Settings.new(LocalStore.new(_dir), [&"es"])
	assert_eq(settings.music_level, 6)
	assert_eq(settings.effects_level, 8)
	assert_eq(settings.screen_effects, Settings.ScreenEffects.FULL)
	assert_eq(settings.language, &"auto")
	assert_eq(settings.languages, [&"es"] as Array[StringName])
	assert_false(settings.reduced_motion())


func test_settings_invalid_stored_values_take_defaults_alone() -> void:
	var text := (
		JSON
		. stringify(
			{
				"effects_level": 11,
				"language": "fr",
				"music_level": 2.0,
				"screen_effects": "reduced",
				"version": 1,
			}
		)
	)
	TestSupport.write_file(_dir, "settings.json", text)
	var settings := Settings.new(LocalStore.new(_dir), [&"es"])
	assert_eq(settings.music_level, 2)
	assert_eq(settings.effects_level, 8)
	assert_eq(settings.screen_effects, Settings.ScreenEffects.REDUCED)
	assert_eq(settings.language, &"auto", "a language that is not active becomes auto")
	assert_true(settings.reduced_motion())
	assert_eq(TestSupport.read_file(_dir, "settings.json"), text, "nothing is written")


func test_settings_assignment_saves_then_emits() -> void:
	var store := FakeLocalStore.new()
	var settings := Settings.new(store, [&"es", &"en"])
	var saved_before_signal := []
	settings.changed.connect(
		func(field: StringName) -> void:
			saved_before_signal.append([field, store.writes.get(&"settings", 0)])
	)
	settings.music_level = 3
	settings.music_level = 3
	settings.screen_effects = Settings.ScreenEffects.OFF
	settings.language = &"en"
	assert_eq(saved_before_signal, [[&"music_level", 1], [&"screen_effects", 2], [&"language", 3]])
	assert_eq(
		store.documents[&"settings"],
		{
			"effects_level": 8,
			"language": "en",
			"music_level": 3,
			"screen_effects": "off",
			"version": 1,
		}
	)


func test_settings_invalid_assignment_is_ignored() -> void:
	var store := FakeLocalStore.new()
	var settings := Settings.new(store, [&"es"])
	settings.music_level = 11
	assert_engine_error_count(1)
	assert_eq(settings.music_level, 6)
	assert_eq(store.writes.get(&"settings", 0), 0)


func test_settings_round_trip() -> void:
	var settings := Settings.new(LocalStore.new(_dir), [&"es"])
	settings.effects_level = 0
	settings.screen_effects = Settings.ScreenEffects.REDUCED
	var again := Settings.new(LocalStore.new(_dir), [&"es"])
	assert_eq(again.effects_level, 0)
	assert_eq(again.screen_effects, Settings.ScreenEffects.REDUCED)
