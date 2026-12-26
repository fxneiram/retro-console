extends GutTest
## TC-DIA-03 to TC-DIA-07 and the counters of docs/services/diagnostics.md.

var _clock: FakeClock
var _store: FakeLocalStore


func before_each() -> void:
	_clock = FakeClock.new()
	_store = FakeLocalStore.new()


func _new() -> Diagnostics:
	return Diagnostics.new(_store, "1.0.0", _clock.ticks_msec, _clock.unix_seconds)


func _saved() -> Dictionary:
	return _store.documents.get(&"diagnostics", {})


# TC-DIA-03
func test_foreground_time() -> void:
	var diagnostics := _new()
	_clock.advance(3000)
	diagnostics.set_foreground(false)
	_clock.advance(10_000)
	diagnostics.set_foreground(true)
	_clock.advance(2000)
	diagnostics.run_ended(&"reflex_grid", Diagnostics.RunOutcome.FINISHED)
	assert_eq(_saved()["foreground_seconds"], 5)


func test_partial_seconds_stay_in_memory() -> void:
	var diagnostics := _new()
	_clock.advance(1500)
	diagnostics.run_ended(&"reflex_grid", Diagnostics.RunOutcome.FINISHED)
	assert_eq(_saved()["foreground_seconds"], 1)
	_clock.advance(600)
	diagnostics.run_ended(&"reflex_grid", Diagnostics.RunOutcome.FINISHED)
	assert_eq(_saved()["foreground_seconds"], 2)


# TC-DIA-04
func test_repeated_and_different_errors() -> void:
	var diagnostics := _new()
	for i in 1000:
		diagnostics.record_error(&"load_failed", "error %d" % i)
	var total := 0
	for code: String in _saved()["errors"]:
		total += int(_saved()["errors"][code])
	assert_eq(_saved()["recent"].size(), 20)
	assert_eq(total, 1000)
	var writes: int = _store.writes[&"diagnostics"]
	for i in 1000:
		diagnostics.record_error(&"contract", "same")
	assert_eq(_store.writes[&"diagnostics"], writes + 1, "one write")
	var latest: Dictionary = _saved()["recent"][19]
	assert_eq(latest["code"], "contract", "one more entry")
	diagnostics.run_ended(&"reflex_grid", Diagnostics.RunOutcome.FINISHED)
	assert_eq(_saved()["recent"][19]["count"], 1000)
	assert_eq(_saved()["errors"]["contract"], 1000)


func test_a_repeated_error_from_an_earlier_process_is_a_new_entry() -> void:
	_new().record_error(&"load_failed", "x")
	var second := _new()
	second.record_error(&"load_failed", "x")
	assert_eq(_saved()["recent"].size(), 2)


# TC-DIA-05
func test_worst_case_document_is_below_40_kib() -> void:
	var diagnostics := _new()
	var control := "".join(
		PackedStringArray(range(200).map(func(i: int) -> String: return char(1 + i % 31)))
	)
	for i in 32:
		var game := StringName("game_%02d" % i)
		for outcome: Diagnostics.RunOutcome in Diagnostics.RunOutcome.values():
			diagnostics.run_ended(game, outcome)
		diagnostics.replay_chosen(game)
		diagnostics.record_error(StringName("code_%02d" % i), control + str(i))
	var data := _saved().duplicate(true)
	for id: String in data["games"]:
		for key: String in data["games"][id]:
			data["games"][id][key] = Diagnostics.MAX_COUNTER
	for key: String in data["ads"]:
		data["ads"][key] = Diagnostics.MAX_COUNTER
	for key: String in data["errors"]:
		data["errors"][key] = Diagnostics.MAX_COUNTER
	data["foreground_seconds"] = Diagnostics.MAX_COUNTER
	data["processes"] = Diagnostics.MAX_COUNTER
	for entry: Dictionary in data["recent"]:
		entry["count"] = Diagnostics.MAX_COUNTER
	assert_eq(data["games"].size(), 32)
	assert_eq(data["recent"].size(), 20)
	var bytes := JSON.stringify(data, "\t").to_utf8_buffer().size()
	assert_lt(bytes, 40 * 1024, "%d bytes" % bytes)


# TC-DIA-06
func test_each_wrong_field_is_lost_alone() -> void:
	var valid := {
		"ads": {"requested": 9, "shown": 5},
		"errors": {"load_failed": 1},
		"foreground_seconds": 5230,
		"games": {"reflex_grid": {"finished": 31, "replays": 24}},
		"processes": 12,
		"recent":
		[{"app": "1.0.0", "code": "load_failed", "count": 1, "message": "m", "time": 1798000000}],
		"version": 1,
	}
	for field: String in ["ads", "errors", "foreground_seconds", "games", "processes", "recent"]:
		var data := valid.duplicate(true)
		data[field] = "wrong"
		_store = FakeLocalStore.new()
		_store.documents[&"diagnostics"] = data
		_new().replay_chosen(&"reflex_grid")
		_new().record_error(&"x_check", field)
		var saved := _saved()
		for other: String in ["foreground_seconds", "processes"]:
			if other != field:
				assert_gt(int(saved[other]), 0, "%s kept when %s is wrong" % [other, field])
		if field != "games":
			assert_eq(saved["games"]["reflex_grid"]["finished"], 31, "games kept: " + field)
		if field != "ads":
			assert_eq(saved["ads"]["requested"], 9, "ads kept: " + field)
		if field != "errors":
			assert_eq(saved["errors"]["load_failed"], 1, "errors kept: " + field)
		if field != "recent":
			assert_eq(saved["recent"][0]["code"], "load_failed", "recent kept: " + field)


# TC-DIA-07
func test_erase_all_during_an_open_run() -> void:
	_store.documents[&"diagnostics"] = {
		"processes": 5, "games": {"reflex_grid": {"finished": 3}}, "version": 1
	}
	var diagnostics := _new()
	diagnostics.record_error(&"load_failed", "before")
	assert_true(diagnostics.erase_all())
	assert_false(_store.documents.has(&"diagnostics"), "files deleted")
	diagnostics.run_ended(&"memory_grid", Diagnostics.RunOutcome.FINISHED)
	var saved := _saved()
	assert_eq(saved["processes"], 1)
	assert_eq(saved["games"].keys(), ["memory_grid"])
	assert_eq(saved["games"]["memory_grid"]["finished"], 1)
	assert_eq(saved["recent"].size(), 0)
	assert_eq(saved["errors"].size(), 0)


func test_counters_and_saves() -> void:
	var diagnostics := _new()
	diagnostics.ad_event(Diagnostics.AdEvent.REQUESTED)
	diagnostics.replay_chosen(&"reflex_grid")
	assert_eq(_store.writes.get(&"diagnostics", 0), 0, "ads and replays wait for the next save")
	diagnostics.run_ended(&"reflex_grid", Diagnostics.RunOutcome.RESTARTED)
	diagnostics.run_ended(&"reflex_grid", Diagnostics.RunOutcome.EXITED)
	assert_eq(_store.writes[&"diagnostics"], 2)
	var saved := _saved()
	assert_eq(saved["ads"]["requested"], 1)
	assert_eq(saved["processes"], 1, "rises once per process")
	assert_eq(
		saved["games"]["reflex_grid"],
		{"exited": 1, "failed": 0, "finished": 0, "replays": 1, "restarted": 1}
	)
	assert_eq(saved["recent"], [])


func test_more_than_32_games_and_codes() -> void:
	var diagnostics := _new()
	for i in 40:
		diagnostics.run_ended(StringName("game_%02d" % i), Diagnostics.RunOutcome.FINISHED)
		diagnostics.record_error(StringName("code_%02d" % i), "m")
	var saved := _saved()
	assert_eq(saved["games"].size(), 32, "a new game beyond 32 is not counted")
	assert_eq(saved["errors"].size(), 33)
	assert_eq(saved["errors"]["other"], 8)
