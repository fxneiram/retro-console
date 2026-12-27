extends GutTest
## TC-ADS-02 to TC-ADS-04, TC-ADS-14 and TC-ADS-15 (docs/services/advertising.md).

const S := AdsService.State
const CS := AdProvider.ConsentStatus
const ALL_STATES: Array[AdsService.State] = [
	S.OFF,
	S.CONSENT,
	S.FORM_LOADING,
	S.FORM_READY,
	S.FORM_OPEN,
	S.STARTING,
	S.LOADING,
	S.READY,
	S.SHOWING,
	S.EMPTY,
	S.WAITING,
]
const EVENTS: Array[StringName] = [
	&"begin",
	&"consent_updated",
	&"consent_form_loaded_true",
	&"consent_form_loaded_false",
	&"present_consent_form",
	&"consent_form_closed",
	&"initialized_true",
	&"initialized_false",
	&"ad_loaded",
	&"ad_load_failed",
	&"show_ad",
	&"ad_opened",
	&"ad_closed",
	&"ad_open_failed",
	&"open_limit",
	&"privacy_true",
	&"privacy_false",
]

var _clock: FakeClock
var _diagnostics: Diagnostics
var _signals: Array[StringName] = []


func before_each() -> void:
	_clock = FakeClock.new()
	_diagnostics = Diagnostics.new(
		FakeLocalStore.new(), "test", _clock.ticks_msec, _clock.unix_seconds
	)
	_signals.clear()


func _service(provider: AdProvider) -> AdsService:
	var ads := AdsService.new()
	ads.setup(provider, _diagnostics, _clock.ticks_msec, _clock.unix_seconds)
	ads.add_child(provider)
	add_child_autofree(ads)
	ads.ad_finished.connect(func() -> void: _signals.append(&"ad_finished"))
	ads.consent_form_ready.connect(func() -> void: _signals.append(&"consent_form_ready"))
	ads.privacy_options_finished.connect(
		func(ok: bool) -> void: _signals.append(&"privacy_%s" % ok)
	)
	return ads


# Brings a new service with a scripted provider into [param state].
func _in_state(state: AdsService.State) -> Array:
	var provider := ScriptedAdProvider.new()
	var ads := _service(provider)
	match state:
		S.FORM_LOADING, S.FORM_READY, S.FORM_OPEN:
			provider.status = CS.REQUIRED
		S.WAITING:
			provider.status = CS.UNKNOWN
		_:
			provider.status = CS.NOT_REQUIRED
	if state != S.OFF:
		ads.begin()
	if state not in [S.OFF, S.CONSENT]:
		provider.consent_updated.emit(true)
	if state in [S.FORM_READY, S.FORM_OPEN]:
		provider.consent_form_loaded.emit(true)
	if state == S.FORM_OPEN:
		ads.present_consent_form()
	if state in [S.LOADING, S.READY, S.SHOWING, S.EMPTY]:
		provider.initialized.emit(true)
	if state in [S.READY, S.SHOWING]:
		provider.ad_loaded.emit()
	if state == S.EMPTY:
		provider.ad_load_failed.emit("none")
	if state == S.SHOWING:
		_clock.advance(AdPolicy.MIN_WAIT_MSEC)
		for i in AdPolicy.FIRST_RUNS:
			ads.run_finished()
		assert_true(ads.show_ad(), "reached SHOWING")
	assert_eq(ads._state, state, "prepared %s" % S.keys()[state])
	provider.calls.clear()
	_signals.clear()
	return [ads, provider]


func _apply(ads: AdsService, provider: ScriptedAdProvider, event: StringName) -> void:
	match event:
		&"begin":
			ads.begin()
		&"consent_updated":
			provider.consent_updated.emit(true)
		&"consent_form_loaded_true":
			provider.consent_form_loaded.emit(true)
		&"consent_form_loaded_false":
			provider.consent_form_loaded.emit(false)
		&"present_consent_form":
			ads.present_consent_form()
		&"consent_form_closed":
			provider.consent_form_closed.emit(true)
		&"initialized_true":
			provider.initialized.emit(true)
		&"initialized_false":
			provider.initialized.emit(false)
		&"ad_loaded":
			provider.ad_loaded.emit()
		&"ad_load_failed":
			provider.ad_load_failed.emit("none")
		&"show_ad":
			if ads._state == S.READY:
				_clock.advance(AdPolicy.MIN_WAIT_MSEC)
				for i in AdPolicy.FIRST_RUNS:
					ads.run_finished()
				provider.calls.clear()
			ads.show_ad()
		&"ad_opened":
			provider.ad_opened.emit()
		&"ad_closed":
			provider.ad_closed.emit()
		&"ad_open_failed":
			provider.ad_open_failed.emit("none")
		&"open_limit":
			ads._on_open_limit()
		&"privacy_true":
			provider.privacy_options_closed.emit(true)
		&"privacy_false":
			provider.privacy_options_closed.emit(false)


# [new state, provider calls, signals] for each cell of the event table. A missing
# cell means: ignored, with no call and no signal.
func _expected(state: AdsService.State, event: StringName) -> Variant:
	var table := {
		[S.OFF, &"begin"]: [S.CONSENT, [&"update_consent"], []],
		[S.CONSENT, &"consent_updated"]: [S.STARTING, [&"initialize"], []],
		[S.FORM_LOADING, &"consent_form_loaded_true"]: [S.FORM_READY, [], [&"consent_form_ready"]],
		[S.FORM_LOADING, &"consent_form_loaded_false"]: [S.WAITING, [], []],
		[S.FORM_READY, &"present_consent_form"]: [S.FORM_OPEN, [&"show_consent_form"], []],
		[S.FORM_OPEN, &"consent_form_closed"]: [S.WAITING, [], []],
		[S.STARTING, &"initialized_true"]: [S.LOADING, [&"load_ad"], []],
		[S.STARTING, &"initialized_false"]: [S.WAITING, [], []],
		[S.LOADING, &"ad_loaded"]: [S.READY, [], []],
		[S.LOADING, &"ad_load_failed"]: [S.EMPTY, [], []],
		[S.READY, &"show_ad"]: [S.SHOWING, [&"show_ad"], []],
		[S.SHOWING, &"ad_opened"]: [S.SHOWING, [], []],
		[S.SHOWING, &"ad_closed"]: [S.LOADING, [&"release_ad", &"load_ad"], [&"ad_finished"]],
		[S.SHOWING, &"ad_open_failed"]: [S.EMPTY, [], [&"ad_finished"]],
		[S.SHOWING, &"open_limit"]: [S.EMPTY, [], [&"ad_finished"]],
		[S.EMPTY, &"privacy_true"]: [S.LOADING, [&"release_ad", &"load_ad"], [&"privacy_true"]],
		[S.LOADING, &"privacy_true"]: [S.LOADING, [&"release_ad", &"load_ad"], [&"privacy_true"]],
		[S.READY, &"privacy_true"]: [S.LOADING, [&"release_ad", &"load_ad"], [&"privacy_true"]],
		[S.WAITING, &"privacy_true"]: [S.WAITING, [], [&"privacy_true"]],
		[S.FORM_LOADING, &"privacy_true"]:
		[S.FORM_LOADING, [&"load_consent_form"], [&"privacy_true"]],
		[S.FORM_READY, &"privacy_true"]:
		[S.FORM_LOADING, [&"load_consent_form"], [&"privacy_true"]],
	}
	var key := [state, event]
	if table.has(key):
		return table[key]
	if event == &"privacy_true" or event == &"privacy_false":
		return [state, [], [event]]
	return [state, [], []]


# TC-ADS-02: each event of the event table in each state, also those it ignores.
func test_event_table() -> void:
	for state in ALL_STATES:
		for event in EVENTS:
			var made := _in_state(state)
			var ads: AdsService = made[0]
			var provider: ScriptedAdProvider = made[1]
			_apply(ads, provider, event)
			var expected: Array = _expected(state, event)
			var where := "%s + %s" % [S.keys()[state], event]
			assert_eq(ads._state, expected[0], where + ": state")
			assert_eq(provider.calls, expected[1] as Array[StringName], where + ": calls")
			assert_eq(_signals, expected[2] as Array[StringName], where + ": signals")
			ads.queue_free()


func test_show_ad_never_emits_inside_the_call() -> void:
	var made := _in_state(S.READY)
	var ads: AdsService = made[0]
	_clock.advance(AdPolicy.MIN_WAIT_MSEC)
	for i in AdPolicy.FIRST_RUNS:
		ads.run_finished()
	assert_true(ads.show_ad())
	assert_eq(_signals, [] as Array[StringName])


# TC-ADS-19: one long run is enough; the time of play starts again after an ad.
func test_long_play_counts_like_several_runs() -> void:
	var made := _in_state(S.READY)
	var ads: AdsService = made[0]
	var provider: ScriptedAdProvider = made[1]
	_clock.advance(AdPolicy.MIN_WAIT_MSEC)
	assert_false(ads.run_finished(AdPolicy.LONG_PLAY_MSEC - 1), "a run just short of it")
	assert_true(ads.run_finished(1), "the second run brings the sum to three minutes")
	assert_true(ads.show_ad())
	provider.ad_opened.emit()
	provider.ad_closed.emit()
	_clock.advance(AdPolicy.MIN_WAIT_MSEC)
	provider.ad_loaded.emit()
	assert_false(ads.run_finished(AdPolicy.LONG_PLAY_MSEC - 1), "counted from the last ad")
	assert_true(ads.run_finished(AdPolicy.LONG_PLAY_MSEC), "a long run alone")


func test_open_limit_ends_the_ad_after_one_second() -> void:
	var made := _in_state(S.SHOWING)
	var ads: AdsService = made[0]
	await wait_process_frames(30)
	assert_eq(_signals, [] as Array[StringName], "not yet after 0.5 s")
	await wait_process_frames(40)
	assert_eq(_signals, [&"ad_finished"] as Array[StringName])
	assert_eq(ads._state, S.EMPTY)


# TC-ADS-03: random sequences with fixed seeds.
func test_random_sequences_keep_the_rules() -> void:
	var events: Array[StringName] = EVENTS.duplicate()
	events.erase(&"show_ad")
	events.append_array([&"run_finished", &"show_ad_call", &"time", &"status"])
	for sequence in 1000:
		var random := RandomNumberGenerator.new()
		random.seed = sequence
		_clock = FakeClock.new()
		var provider := ScriptedAdProvider.new()
		provider.status = [CS.UNKNOWN, CS.REQUIRED, CS.NOT_REQUIRED, CS.OBTAINED][
			random.randi() % 4
		]
		var ads := AdsService.new()
		ads.setup(provider, _diagnostics, _clock.ticks_msec, _clock.unix_seconds)
		ads.add_child(provider)
		add_child(ads)
		var finished := [0]
		ads.ad_finished.connect(func() -> void: finished[0] += 1)
		var true_shows := 0
		var runs_since_ad := 0
		var last_ad_end := 0
		var ad_open := false
		for step in 60:
			var event := events[random.randi() % events.size()]
			var calls_before := provider.calls.size()
			var finished_before: int = finished[0]
			match event:
				&"run_finished":
					runs_since_ad += 1
					ads.run_finished()
				&"show_ad_call":
					var shown := ads.show_ad()
					assert_eq(finished[0], finished_before, "never inside the call")
					if shown:
						assert_false(ad_open, "one ad at a time")
						assert_gt(runs_since_ad, 0, "a finished run between two ads")
						assert_true(
							_clock.msec - last_ad_end >= AdPolicy.MIN_WAIT_MSEC,
							"distance %d" % (_clock.msec - last_ad_end)
						)
						true_shows += 1
						runs_since_ad = 0
						ad_open = true
				&"time":
					_clock.advance(random.randi_range(1, 120) * 1000)
				&"status":
					provider.status = [CS.UNKNOWN, CS.REQUIRED, CS.NOT_REQUIRED, CS.OBTAINED][
						random.randi() % 4
					]
				_:
					_apply(ads, provider, event)
			if finished[0] > finished_before:
				ad_open = false
				last_ad_end = _clock.msec
			for i in range(calls_before, provider.calls.size()):
				if provider.calls[i] == &"load_ad":
					assert_true(ads._permitted(), "seed %d: load_ad with permission" % sequence)
		# Close any ad still open, then every true show_ad has had one ad_finished.
		ads._on_open_limit()
		assert_eq(finished[0], true_shows, "seed %d: one ad_finished per true show_ad" % sequence)
		ads.free()


# TC-ADS-04
func test_load_ad_only_with_permission() -> void:
	for status: AdProvider.ConsentStatus in [CS.UNKNOWN, CS.REQUIRED, CS.NOT_REQUIRED, CS.OBTAINED]:
		for update_ok: bool in [true, false]:
			var provider := MockAdProvider.new()
			provider.status = status
			provider.status_after_update = status
			if not update_ok:
				provider.outcomes[&"update_consent"] = MockAdProvider.Outcome.FAIL
			var ads := _service(provider)
			ads.begin()
			for run in 10:
				await wait_process_frames(4)
				_clock.advance(60_000)
				ads.run_finished()
			await wait_process_frames(4)
			var permitted := status == CS.NOT_REQUIRED or status == CS.OBTAINED
			var where := "%s, update %s" % [CS.keys()[status], update_ok]
			assert_eq(provider.calls.has(&"load_ad"), permitted, where)
			ads.queue_free()


# TC-ADS-14
func test_silent_load_retries_at_most_every_minute() -> void:
	var provider := MockAdProvider.new()
	provider.outcomes[&"load_ad"] = MockAdProvider.Outcome.SILENT
	var ads := _service(provider)
	ads.begin()
	await wait_process_frames(4)
	assert_eq(provider.calls.count(&"load_ad"), 1)
	var attempts: Array[int] = [_clock.msec]
	for run in 30:
		_clock.advance(10_000)
		var before := provider.calls.count(&"load_ad")
		ads.run_finished()
		if provider.calls.count(&"load_ad") > before:
			attempts.append(_clock.msec)
		await wait_process_frames(2)
		assert_eq(
			provider.calls.count(&"load_ad"), before + (1 if attempts[-1] == _clock.msec else 0)
		)
	for i in range(1, attempts.size()):
		assert_true(attempts[i] - attempts[i - 1] >= 60_000, "attempts %s" % str(attempts))
	assert_eq(attempts.size(), 6, "one start and one attempt per minute in 300 s")


# TC-ADS-15
func test_age_of_a_loaded_ad() -> void:
	for case: Array in [[3299, true], [3300, false], [-1, false]]:
		_clock = FakeClock.new()
		var made := _in_state(S.READY)
		var ads: AdsService = made[0]
		_clock.msec += AdPolicy.MIN_WAIT_MSEC
		_clock.seconds += case[0]
		var allowed := false
		for i in AdPolicy.FIRST_RUNS:
			allowed = ads.run_finished()
		assert_eq(allowed, case[1], "age %d s" % case[0])
		ads.queue_free()


func test_old_ad_is_released_by_the_upkeep() -> void:
	var made := _in_state(S.READY)
	var ads: AdsService = made[0]
	var provider: ScriptedAdProvider = made[1]
	_clock.advance(60_000)
	_clock.seconds += AdPolicy.MAX_AD_AGE_SECONDS
	ads.run_finished()
	assert_eq(provider.calls, [&"release_ad", &"load_ad"] as Array[StringName])
	assert_eq(ads._state, S.LOADING)


func test_mock_full_cycle_with_diagnostics() -> void:
	var store := FakeLocalStore.new()
	_diagnostics = Diagnostics.new(store, "test", _clock.ticks_msec, _clock.unix_seconds)
	var provider := MockAdProvider.new()
	var ads := _service(provider)
	ads.begin()
	await wait_process_frames(6)
	assert_eq(ads._state, S.READY)
	_clock.advance(AdPolicy.MIN_WAIT_MSEC)
	var allowed := false
	for i in AdPolicy.FIRST_RUNS:
		allowed = ads.run_finished()
	assert_true(allowed)
	assert_true(ads.show_ad())
	await wait_process_frames(6)
	assert_eq(_signals, [&"ad_finished"] as Array[StringName])
	assert_eq(
		provider.calls,
		(
			[&"update_consent", &"initialize", &"load_ad", &"show_ad", &"release_ad", &"load_ad"]
			as Array[StringName]
		)
	)
	_diagnostics.run_ended(&"reflex_grid", Diagnostics.RunOutcome.FINISHED)
	var ads_counts: Dictionary = store.documents[&"diagnostics"]["ads"]
	assert_eq(ads_counts["requested"], 2)
	assert_eq(ads_counts["loaded"], 2)
	assert_eq(ads_counts["shown"], 1)
	assert_eq(ads_counts["closed"], 1)
	assert_false(ads.show_ad(), "no new ad without new runs")
