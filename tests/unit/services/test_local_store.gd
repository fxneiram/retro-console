extends GutTest
## TC-STO-01 to TC-STO-09 (docs/services/persistence.md).

const DOCUMENTS: Array[StringName] = [&"settings", &"records", &"diagnostics"]
const OLD := {"value": 1, "version": 1}
const NEW := {"value": 2, "version": 1}

var _dir: String
var _reports: Array[Array] = []


func before_each() -> void:
	_dir = TestSupport.new_directory()
	_reports.clear()


func _store() -> LocalStore:
	var store := LocalStore.new(_dir)
	store.failed.connect(
		func(doc: StringName, error: GameError) -> void: _reports.append([doc, error.code])
	)
	return store


func _write(document: StringName, suffix: String, text: String) -> void:
	TestSupport.write_file(_dir, document + ".json" + suffix, text)


func _json(data: Dictionary) -> String:
	return JSON.stringify(data, "\t")


func _value(data: Dictionary) -> Variant:
	return data.get("value")


# TC-STO-01: each row of the reading table, for each document.
func test_reading_table() -> void:
	var rows := [
		# [name, main, tmp, bak, expected value, report, at risk]
		["missing", null, null, null, null, false, false],
		["normal", _json(OLD), null, null, 1, false, false],
		["partial write", _json(OLD), '{"val', null, 1, false, false],
		["between renames", null, _json(NEW), _json(OLD), 2, false, false],
		["corrupt main, tmp usable", "{oops", _json(NEW), null, 2, true, false],
		["corrupt main, bak usable", "{oops", null, _json(OLD), 1, true, false],
		["main missing, only bak", null, null, _json(OLD), 1, true, false],
		["all unusable", "{", "[]", '{"version": 0}', null, true, true],
		["newer version", _json({"value": 9, "version": 2}), null, null, null, true, true],
		["invalid value", _json({"value": "loud", "version": 1}), null, null, "loud", false, false],
	]
	for document in DOCUMENTS:
		for row: Array in rows:
			_dir = TestSupport.new_directory()
			_reports.clear()
			for i in 3:
				if row[i + 1] != null:
					_write(document, ["", ".tmp", ".bak"][i], row[i + 1])
			var store := _store()
			var data := store.read_document(document, 1)
			var where := "%s, %s" % [document, row[0]]
			assert_eq(_value(data), row[4], where + ": data")
			assert_eq(_reports.size(), 1 if row[5] else 0, where + ": report")
			if row[5]:
				assert_eq(_reports[0][1], LocalStore.READ_CODE, where + ": code")
			assert_eq(store.is_at_risk(document), row[6], where + ": at risk")


func test_used_tmp_becomes_the_main_file() -> void:
	_write(&"records", ".tmp", _json(NEW))
	_store().read_document(&"records", 1)
	assert_eq(TestSupport.read_file(_dir, "records.json"), _json(NEW))
	assert_false(FileAccess.file_exists(_dir.path_join("records.json.tmp")))


# TC-STO-02: the files after each step of writing, whole and half written.
func test_state_after_each_writing_step() -> void:
	var half := _json(NEW).left(_json(NEW).length() / 2)
	var states := [
		["tmp half written", _json(OLD), half, null],
		["tmp written", _json(OLD), _json(NEW), null],
		["main renamed to bak", null, _json(NEW), _json(OLD)],
		["tmp renamed to main", _json(NEW), null, _json(OLD)],
	]
	for state: Array in states:
		_dir = TestSupport.new_directory()
		for i in 3:
			if state[i + 1] != null:
				_write(&"records", ["", ".tmp", ".bak"][i], state[i + 1])
		var value: Variant = _value(_store().read_document(&"records", 1))
		assert_true(value == 1 or value == 2, "%s: old or new data, got %s" % [state[0], value])


func test_a_complete_write_leaves_main_and_backup() -> void:
	_write(&"records", "", _json(OLD))
	var store := _store()
	store.read_document(&"records", 1)
	assert_true(store.write_document(&"records", NEW))
	assert_eq(TestSupport.read_file(_dir, "records.json"), _json(NEW))
	assert_eq(TestSupport.read_file(_dir, "records.json.bak"), _json(OLD))
	assert_false(FileAccess.file_exists(_dir.path_join("records.json.tmp")))


# TC-STO-03
func test_damaged_main_does_not_replace_a_good_backup() -> void:
	_write(&"records", "", "{damaged")
	_write(&"records", ".bak", _json(OLD))
	var store := _store()
	assert_eq(_value(store.read_document(&"records", 1)), 1)
	assert_true(store.write_document(&"records", NEW))
	_write(&"records", "", "{damaged again")
	assert_eq(_value(_store().read_document(&"records", 1)), 1)


# TC-STO-04
func test_truncated_document_is_never_accepted() -> void:
	var text := _json({"best": {"reflex_grid": 4120, "number_merge": 20480}, "version": 1})
	for length in text.length():
		_write(&"records", "", text.left(length))
		var store := LocalStore.new(_dir)
		assert_eq(store.read_document(&"records", 1), {}, "length %d" % length)


# TC-STO-05
func test_directory_that_does_not_exist() -> void:
	_dir = "user://tests/does_not_exist_%d" % Time.get_ticks_usec()
	var store := _store()
	var settings := Settings.new(store, [&"es"])
	settings.music_level = 3
	settings.music_level = 4
	assert_eq(_reports, [[&"settings", LocalStore.WRITE_CODE]])
	assert_eq(settings.music_level, 4, "the value stays in memory")
	assert_false(store.write_document(&"settings", NEW))
	assert_true(store.is_at_risk(&"settings"))


# TC-STO-06
func test_newer_version_stays_untouched_until_erased() -> void:
	var newer := _json({"best": {"reflex_grid": 50}, "version": 2})
	_write(&"records", "", newer)
	var store := _store()
	var records := Records.new(store)
	records.submit(&"reflex_grid", 10)
	assert_eq(TestSupport.read_file(_dir, "records.json"), newer, "identical until the erasure")
	assert_true(records.erase_all())
	records.submit(&"reflex_grid", 10)
	var stored := JSON.parse_string(TestSupport.read_file(_dir, "records.json")) as Dictionary
	assert_eq(int(stored["best"]["reflex_grid"]), 10, "writing works after the erasure")


# TC-STO-07
func test_is_integer() -> void:
	var cases := [[6, true], [6.0, true], [6.5, false], [INF, false], ["6", false], [null, false]]
	for case: Array in cases:
		assert_eq(LocalStore.is_integer(case[0]), case[1], str(case[0]))


# TC-STO-08
func test_size_limit() -> void:
	for size: int in [65_537, 65_536]:
		var prefix := '{"version": 1, "pad": "'
		var suffix := '"}'
		var text := prefix + "x".repeat(size - prefix.length() - suffix.length()) + suffix
		assert_eq(text.to_utf8_buffer().size(), size)
		_write(&"records", "", text)
		var data := LocalStore.new(_dir).read_document(&"records", 1)
		assert_eq(data.is_empty(), size > 65_536, "%d bytes" % size)


# TC-STO-09
func test_diagnostics_that_cannot_be_written() -> void:
	_dir = "user://tests/does_not_exist_%d" % Time.get_ticks_usec()
	var store := _store()
	var clock := FakeClock.new()
	var diagnostics := Diagnostics.new(store, "1.0.0", clock.ticks_msec, clock.unix_seconds)
	diagnostics.record_error(&"load_failed", "a")
	diagnostics.record_error(&"contract", "b")
	assert_eq(_reports, [[&"diagnostics", LocalStore.WRITE_CODE]], "at most one report")
	assert_false(store.is_at_risk(&"settings"))
	assert_false(store.is_at_risk(&"records"))


func test_reports_once_per_document_and_code() -> void:
	_dir = "user://tests/does_not_exist_%d" % Time.get_ticks_usec()
	var store := _store()
	for i in 3:
		for document in DOCUMENTS:
			store.write_document(document, NEW)
	assert_eq(_reports.size(), 3)
	assert_eq(store.reported_failures().size(), 3)


func test_erase_deletes_every_copy() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		_write(&"records", suffix, _json(OLD))
	var store := _store()
	assert_true(store.erase_document(&"records"))
	for suffix: String in ["", ".tmp", ".bak"]:
		assert_false(FileAccess.file_exists(_dir.path_join("records.json" + suffix)))


func test_is_identifier() -> void:
	assert_true(LocalStore.is_identifier(&"reflex_grid"))
	assert_true(LocalStore.is_identifier("a" + "b".repeat(31)))
	assert_false(LocalStore.is_identifier("a" + "b".repeat(32)))
	assert_false(LocalStore.is_identifier("Reflex"))
	assert_false(LocalStore.is_identifier("1abc"))
	assert_false(LocalStore.is_identifier(7))
