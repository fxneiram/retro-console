extends GutTest
## TC-ADS-01, TC-ADS-19 and TC-ADS-18 (docs/testing/test-cases.md#advertising).

const D := AdPolicy.Decision


# TC-ADS-01: each row of the decision values, twice; TC-ADS-19: with a time of play.
func test_decision_values() -> void:
	var rows := [
		[false, 0, false, 0, false, D.NO_PERMISSION],
		[false, 9, false, 999_999, true, D.NO_PERMISSION],
		[true, 0, false, 0, false, D.TOO_FEW_RUNS],
		[true, 2, false, 180_000, true, D.TOO_FEW_RUNS],
		[true, 3, false, 179_999, true, D.TOO_SOON],
		[true, 3, false, 180_000, false, D.NOT_READY],
		[true, 3, false, 180_000, true, D.ALLOW],
		[true, 1, true, 180_000, true, D.TOO_FEW_RUNS],
		[true, 2, true, 179_999, false, D.TOO_SOON],
		[true, 2, true, 180_000, false, D.NOT_READY],
		[true, 2, true, 180_000, true, D.ALLOW],
	]
	# The same table with a time of play: three minutes count as enough runs.
	var played_rows := [
		[true, 1, false, 180_000, true, 179_999, D.TOO_FEW_RUNS],
		[true, 1, false, 180_000, true, 180_000, D.ALLOW],
		[true, 0, true, 180_000, true, 180_000, D.ALLOW],
		[true, 1, true, 179_999, true, 600_000, D.TOO_SOON],
		[true, 1, false, 180_000, false, 600_000, D.NOT_READY],
		[false, 1, false, 180_000, true, 600_000, D.NO_PERMISSION],
	]
	for row: Array in played_rows:
		var decision := AdPolicy.decide(row[0], row[1], row[2], row[3], row[4], row[5])
		assert_eq(decision, row[6], str(row))
	for row: Array in rows:
		for attempt in 2:
			var decision := AdPolicy.decide(row[0], row[1], row[2], row[3], row[4])
			assert_eq(decision, row[5], "%s, attempt %d" % [str(row), attempt + 1])


func test_freshness_limits() -> void:
	assert_true(AdPolicy.is_fresh(0))
	assert_true(AdPolicy.is_fresh(3299))
	assert_false(AdPolicy.is_fresh(3300))
	assert_false(AdPolicy.is_fresh(-1))


# TC-ADS-18
func test_ad_unit_selection() -> void:
	assert_eq(AdUnits.select(true, false), AdUnits.TEST_INTERSTITIAL)
	assert_eq(AdUnits.select(true, true), AdUnits.TEST_INTERSTITIAL)
	assert_eq(AdUnits.select(false, false), AdUnits.TEST_INTERSTITIAL)
	assert_eq(AdUnits.select(false, true), AdUnits.LIVE_INTERSTITIAL)
	assert_eq(AdUnits.TEST_INTERSTITIAL, "ca-app-pub-3940256099942544/1033173712")
	assert_true(AdUnits.is_usable(AdUnits.TEST_INTERSTITIAL))
	assert_false(AdUnits.is_usable(""), "an empty identifier contacts no provider")


func test_consent_test_values_are_off_in_git() -> void:
	assert_eq(AdUnits.CONSENT_TEST_REGION, 0)
	assert_eq(AdUnits.CONSENT_TEST_DEVICES.size(), 0)
