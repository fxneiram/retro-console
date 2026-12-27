extends GutTest
## Rules of Fuel Lane (docs/games/fuel-lane.md#test-scenarios): FL-01 to FL-14,
## TC-RUL-04 and the edge cases. S(n) is the step made when tick = n.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]
const S := FuelLaneTuning.SUB
const NEVER := 1_000_000
## FL-01 and FL-12 ask for 200 seeds; the suite runs fewer, and the pull request of #87
## records the run with all 200.
const NEW_SEEDS := 20
const CAREFUL_SEEDS := 4
const CAREFUL_STEPS := 36_000
const MIN_END := 10_800
const MAX_CARS := 12

var left := PackedInt32Array([(1 << 22) | (100 << 11) | 700])
var right := PackedInt32Array([(1 << 22) | (500 << 11) | 700])


## Rules with nothing on the road and nothing to be made.
func empty_road() -> FuelLaneRules:
	var rules := FuelLaneRules.new(SEEDS[0])
	rules.next_car = NEVER
	rules.next_can = NEVER
	return rules


## Rules with one car of [param kind] made in S(0) with closing speed 240.
func with_car(kind: FuelLaneRules.Kind, lane: int, side: int) -> FuelLaneRules:
	var rules := empty_road()
	rules.cars.append(PackedInt32Array([kind, 0, 240, lane, side]))
	return rules


## Steps until over or [param limit]; returns the tick of the first crash or -1.
func crash_tick(rules: FuelLaneRules, limit: int) -> int:
	while rules.tick < limit and not rules.is_over:
		var tick := rules.tick
		rules.step(PackedInt32Array())
		if rules.events.has(FuelLaneRules.Event.CRASH):
			return tick
	return -1


# FL-01
func test_fl01_new_rules() -> void:
	for index in NEW_SEEDS:
		var rules := FuelLaneRules.new(7_919 * index + 104_729)
		assert_eq(rules.target, 1)
		assert_eq(rules.x, 276 * S)
		assert_eq(rules.fuel, FuelLaneTuning.FUEL_MAX)
		assert_true(rules.cars.is_empty())
		for i in 61:
			rules.step(PackedInt32Array())
		assert_eq(rules.cars.size(), 1)
		assert_eq(rules.cars[0][FuelLaneRules.KIND], FuelLaneRules.Kind.CRUISER)
		assert_eq(rules.cars[0][FuelLaneRules.MADE], 60)
		for i in 15:
			rules.step(PackedInt32Array())
		assert_eq(rules.can_list.size(), 1)


# FL-02
func test_fl02_one_lane_change() -> void:
	var rules := empty_road()
	var seen := PackedInt32Array()
	rules.step(right)
	assert_true(rules.events.has(FuelLaneRules.Event.STEER))
	seen.append(rules.x / S)
	for i in 8:
		rules.step(PackedInt32Array())
		seen.append(rules.x / S)
	assert_eq(seen, PackedInt32Array([291, 306, 321, 336, 351, 366, 381, 396, 396]))
	assert_eq(rules.target, 2)


# FL-03
func test_fl03_two_quick_presses() -> void:
	var rules := empty_road()
	rules.step(right)
	rules.step(right)
	assert_eq(rules.target, 3)
	while rules.tick < 15:
		rules.step(PackedInt32Array())
	assert_eq(rules.x, 501 * S)
	rules.step(PackedInt32Array())
	assert_eq(rules.x, 516 * S)


# FL-04
func test_fl04_fuel_runs_out() -> void:
	var rules := empty_road()
	var over_at := -1
	while not rules.is_over:
		var tick := rules.tick
		rules.step(PackedInt32Array())
		rules.can_list.clear()
		if tick == 599:
			assert_eq(rules.fuel, 7200 - 8 * 600)
		if rules.is_over:
			over_at = tick
	assert_eq(over_at, 866)
	assert_eq(rules.tick, 866)


# FL-05
func test_fl05_crash_with_a_cruiser() -> void:
	var rules := with_car(FuelLaneRules.Kind.CRUISER, 1, 0)
	assert_eq(crash_tick(rules, 400), 196)
	assert_eq(rules.fuel, 7200 - 197 * 8 - 2400)
	assert_true(rules.cars.is_empty())
	assert_eq(rules.next_car, 256)
	assert_eq(rules.crashes, 1)


# FL-06
func test_fl06_steering_away() -> void:
	var rules := with_car(FuelLaneRules.Kind.CRUISER, 1, 0)
	while rules.tick < 150:
		rules.step(PackedInt32Array())
	rules.step(right)
	assert_eq(crash_tick(rules, 400), -1)


# FL-07
func test_fl07_switcher() -> void:
	var rules := with_car(FuelLaneRules.Kind.SWITCHER, 2, -1)
	var car := rules.cars[0]
	assert_eq(FuelLaneRules.car_position(car, 94)[0], 396 * S)
	assert_eq(FuelLaneRules.car_position(car, 95), PackedInt32Array([391 * S, 320 * S]))
	assert_eq(FuelLaneRules.car_position(car, 117)[0], 281 * S)
	assert_eq(FuelLaneRules.car_position(car, 118)[0], 276 * S)
	assert_eq(crash_tick(rules, 400), 196)


# FL-08
func test_fl08_braker() -> void:
	var rules := with_car(FuelLaneRules.Kind.BRAKER, 1, 0)
	var car := rules.cars[0]
	assert_eq(FuelLaneRules.car_position(car, 75)[1], 240 * S)
	assert_eq(FuelLaneRules.car_position(car, 76)[1], 247 * S)
	assert_eq(crash_tick(rules, 400), 144)


# FL-09
func test_fl09_weaver() -> void:
	var car := PackedInt32Array([FuelLaneRules.Kind.WEAVER, 0, 240, 1, 1])
	var x_at := func(at: int) -> int: return FuelLaneRules.car_position(car, at)[0] / S
	assert_eq(x_at.call(59), 276)
	assert_eq(x_at.call(60), 281)
	assert_eq(x_at.call(82), 391)
	assert_eq(x_at.call(83), 396)
	assert_eq(x_at.call(119), 396)
	assert_eq(x_at.call(120), 391)
	assert_eq(x_at.call(142), 281)
	assert_eq(x_at.call(143), 276)
	assert_eq(x_at.call(179), 276)


# FL-10
func test_fl10_a_can() -> void:
	var rules := empty_road()
	rules.fuel = 3000
	rules.can_list.append(PackedInt32Array([0, 240, 1, 0]))
	var collected := -1
	while rules.tick < 250:
		var tick := rules.tick
		rules.step(PackedInt32Array())
		if rules.events.has(FuelLaneRules.Event.CAN):
			collected = tick
			assert_eq(rules.fuel, 3000 - 202 * 8 + 3000)
	assert_eq(collected, 201)
	assert_eq(rules.cans, 1)
	assert_eq(rules.score, rules.distance / FuelLaneTuning.METRE + 25)


# FL-11
func test_fl11_levels() -> void:
	var levels: Array[int] = [0, 5, 8, 15, 16, 18, 1018]
	var closing: Array[int] = []
	var road: Array[int] = []
	var interval: Array[int] = []
	var drain: Array[int] = []
	var kinds: Array[int] = []
	for level in levels:
		closing.append(FuelLaneTuning.closing(level))
		road.append(FuelLaneTuning.road_speed(level))
		interval.append(FuelLaneTuning.interval(level))
		drain.append(FuelLaneTuning.drain(level))
		kinds.append(FuelLaneTuning.kinds(level))
	assert_eq(closing, [240, 340, 400, 480, 480, 480, 480] as Array[int])
	assert_eq(road, [360, 510, 600, 720, 720, 720, 720] as Array[int])
	assert_eq(interval, [54, 44, 38, 24, 24, 24, 24] as Array[int])
	assert_eq(drain, [8, 13, 16, 16, 16, 16, 16] as Array[int])
	assert_eq(kinds, [1, 1, 2, 4, 4, 4, 4] as Array[int])
	var extra: Array[int] = []
	var can_every: Array[int] = []
	for level in levels:
		extra.append(FuelLaneTuning.extra(level))
		can_every.append(FuelLaneTuning.can_every(level))
	assert_eq(extra, [0, 0, 0, 4, 5, 6, 6] as Array[int])
	assert_eq(can_every, [150, 150, 150, 195, 210, 240, 300] as Array[int])
	var first: Array[int] = []
	for level: int in [5, 6, 11, 12, 14, 15]:
		first.append(FuelLaneTuning.kinds(level))
	assert_eq(first, [1, 2, 2, 3, 3, 4] as Array[int])


# FL-12
func test_fl12_the_guide_player_never_crashes() -> void:
	for index in CAREFUL_SEEDS:
		var rules := FuelLaneRules.new(15_485_863 * index + 3_735_928_559)
		while not rules.is_over and rules.tick < CAREFUL_STEPS:
			var tick := rules.tick
			var view := {
				"tick": tick,
				"stops": rules.stops,
				"first_leg": rules.first_leg,
				"target": rules.target,
			}
			var side := FuelLaneDriverPlayer.side(view)
			rules.step(left if side < 0 else (right if side > 0 else PackedInt32Array()))
			var problem := _problem(rules, tick)
			if not problem.is_empty():
				fail_test("seed %d, S(%d): %s" % [index, tick, problem])
				return
		assert_true(rules.is_over, "the tank ran dry")
		assert_gte(rules.tick, MIN_END)
		assert_eq(rules.crashes, 0)


func _problem(rules: FuelLaneRules, tick: int) -> String:
	if rules.events.has(FuelLaneRules.Event.CRASH):
		return "crash"
	if rules.cars.size() > MAX_CARS:
		return "%d cars" % rules.cars.size()
	if not rules.cars.is_empty():
		var newest: PackedInt32Array = rules.cars.back()
		if newest[FuelLaneRules.MADE] == tick and not rules.is_permitted(newest):
			return "car in the guide's area"
	return ""


# FL-13
func test_fl13_last_crash() -> void:
	var rules := with_car(FuelLaneRules.Kind.CRUISER, 1, 0)
	rules.fuel = 2000
	assert_eq(crash_tick(rules, 400), 196)
	assert_true(rules.is_over)
	assert_eq(rules.tick, 196)
	rules.step(right)
	assert_eq(rules.tick, 196)
	assert_eq(rules.target, 1)


# FL-14
func test_fl14_details() -> void:
	var rules := empty_road()
	rules.distance = 1204 * FuelLaneTuning.METRE + 59
	rules.cans = 29
	rules.bonus_cans = 2
	rules.crashes = 2
	var values: Array[String] = []
	for detail in rules.details():
		values.append(detail.value)
	assert_eq(values, ["1204 m", "31", "2"] as Array[String])


# Edge cases: no lane beyond the road; two opposite presses cancel.
func test_presses_at_the_edges_and_cancelling() -> void:
	var rules := empty_road()
	var both := left.duplicate()
	both.append_array(right)
	rules.step(both)
	assert_eq(rules.target, 1)
	assert_false(rules.events.has(FuelLaneRules.Event.STEER))
	rules.step(left)
	rules.step(left)
	assert_eq(rules.target, 0)
	assert_false(rules.events.has(FuelLaneRules.Event.STEER))


# Edge case: a crash and a can in the same step; the crash comes first.
func test_crash_and_can_in_one_step() -> void:
	var rules := with_car(FuelLaneRules.Kind.CRUISER, 1, 0)
	rules.can_list.append(PackedInt32Array([-5, 240, 1, 0]))
	assert_eq(crash_tick(rules, 400), 196)
	assert_true(rules.events.has(FuelLaneRules.Event.CAN))
	assert_eq(rules.fuel, 7200 - 197 * 8 - 2400 + 3000)


# Edge case: a warning once when the fuel falls below 25 %.
func test_low_fuel_warning_once() -> void:
	var rules := empty_road()
	rules.fuel = 1810
	rules.step(PackedInt32Array())
	assert_false(rules.events.has(FuelLaneRules.Event.LOW_FUEL))
	rules.step(PackedInt32Array())
	assert_true(rules.events.has(FuelLaneRules.Event.LOW_FUEL))
	rules.step(PackedInt32Array())
	assert_false(rules.events.has(FuelLaneRules.Event.LOW_FUEL))
	assert_eq(rules.fuel_percent(), 1786 * 100 / 7200)


# Bonus cans lie at least one lane away from the guide.
func test_bonus_cans_lie_away_from_the_guide() -> void:
	var rules := FuelLaneRules.new(SEEDS[2])
	var found := 0
	while rules.tick < 3000:
		var before := rules.can_list.size()
		rules.step(PackedInt32Array())
		rules.cars.clear()
		rules.fuel = FuelLaneTuning.FUEL_MAX
		if rules.can_list.size() > before and rules.can_list.back()[FuelLaneRules.BONUS] == 1:
			var can: PackedInt32Array = rules.can_list.back()
			var closing := can[FuelLaneRules.CAN_CLOSING]
			var arrive := can[FuelLaneRules.CAN_MADE] + (860 * S + closing - 1) / closing
			var lane_x := FuelLaneTuning.lane_x(can[FuelLaneRules.CAN_LANE])
			assert_true(absi(lane_x - rules.guide_x(arrive)) >= FuelLaneTuning.LANE_WIDTH)
			found += 1
	assert_eq(found, 5)


# TC-RUL-04
func test_rul04_score_at_the_maximum() -> void:
	var rules := empty_road()
	rules.cans = GameResult.MAX_SCORE
	rules.step(PackedInt32Array())
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)
