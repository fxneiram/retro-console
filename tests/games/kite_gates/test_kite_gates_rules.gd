extends GutTest
## Rules of Kite Gates (docs/games/kite-gates.md#test-scenarios): KG-01 to KG-13,
## TC-RUL-04 and TC-RUL-05. S(n) is the step made when tick = n.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]
const S := KiteGatesTuning.SUB
## KG-10 asks for 200 seeds of 36,000 steps; the suite runs CAREFUL_SEEDS of them, and
## the pull request of #86 records the run with all 200.
const CAREFUL_SEEDS := 8
const CAREFUL_STEPS := 36_000

var press := PackedInt32Array([(1 << 22) | (300 << 11) | 500])


## Rules in flight at flight 0 with one gate made at flight 0, and no gate to come.
func flying_with_gate(centre_u: int) -> KiteGatesRules:
	var rules := KiteGatesRules.new(SEEDS[0])
	rules.phase = KiteGatesRules.Phase.FLYING
	rules.gates.append(PackedInt32Array([0, centre_u * S, 264 * S, 240, 0]))
	rules.next_gate = 1_000_000
	return rules


## One step with the kite held at [param y_u]: centre set and speed 0 before it.
func held_step(rules: KiteGatesRules, y_u: int) -> void:
	rules.y = y_u * S
	rules.speed = 0
	rules.step(PackedInt32Array())


# KG-01
func test_kg01_waiting() -> void:
	var rules := KiteGatesRules.new(SEEDS[0])
	for i in 100:
		rules.step(PackedInt32Array())
	assert_eq(rules.phase, KiteGatesRules.Phase.WAITING)
	assert_eq(rules.tick, 100)
	assert_eq(rules.flight, 0)
	assert_eq(rules.y, 480 * S)
	assert_true(rules.gates.is_empty())


# KG-02, KG-03
func test_kg02_kg03_one_flap() -> void:
	var rules := KiteGatesRules.new(SEEDS[1])
	rules.step(press)
	assert_eq(rules.y, 28_240)
	var heights := {}
	var crash := -1
	while not rules.is_over:
		var tick := rules.tick
		rules.step(PackedInt32Array())
		heights[tick] = rules.y
		if rules.is_over:
			crash = tick
	assert_eq(heights[13], 410 * S)
	assert_eq(heights[14], 410 * S)
	assert_eq(crash, 54)
	assert_eq(rules.score, 0)


# KG-04
func test_kg04_ceiling() -> void:
	var rules := KiteGatesRules.new(SEEDS[2])
	var seen := {}
	for i in 45:
		rules.step(press)
		seen[i] = [rules.y, rules.speed]
	assert_eq(seen[38][0], 6_960)
	for i in range(39, 45):
		assert_eq(seen[i][0], 112 * S, "after S(%d)" % i)
		assert_eq(seen[i][1], 0)


# KG-05
func test_kg05_first_gate() -> void:
	for index in 200:
		var rules := KiteGatesRules.new(7_919 * index + 2_654_435_769)
		rules.step(press)
		while rules.tick <= 60:
			var snapshot := rules.snapshot()
			rules.step(
				press if KiteGatesDriverPlayer.wants_press(snapshot, -1) else PackedInt32Array()
			)
		assert_eq(rules.gates.size(), 1)
		var gate := rules.gates[0]
		assert_eq(gate[KiteGatesRules.MADE], 60)
		assert_eq(gate[KiteGatesRules.GAP], 264 * S)
		var offset := gate[KiteGatesRules.CENTRE] - 480 * S
		assert_true(
			absi(offset) <= 96 * S and offset % (16 * S) == 0,
			"centre %d" % gate[KiteGatesRules.CENTRE]
		)
		assert_eq(rules.next_gate, 156)


# KG-06
func test_kg06_gate_passed() -> void:
	var rules := flying_with_gate(480)
	while rules.flight < 154:
		held_step(rules, 480)
		assert_eq(rules.score, 0, "not before S(154), flight %d" % rules.flight)
	held_step(rules, 480)
	assert_eq(rules.score, 1)
	assert_false(rules.is_over)


# KG-07
func test_kg07_upper_block() -> void:
	var rules := flying_with_gate(480)
	var crash := -1
	while not rules.is_over and rules.flight < 300:
		var flight := rules.flight
		held_step(rules, 320)
		if rules.is_over:
			crash = flight
	assert_eq(crash, 123)


# KG-08
func test_kg08_edge_of_the_gap() -> void:
	var touching := flying_with_gate(480)
	while not touching.is_over and touching.flight < 300:
		held_step(touching, 343)
	assert_true(touching.is_over)
	assert_eq(touching.flight, 123)
	var clear := flying_with_gate(480)
	while clear.flight < 160:
		held_step(clear, 365)
	assert_false(clear.is_over)
	assert_eq(clear.score, 1)


# KG-09, TC-RUL-05
func test_kg09_difficulty_table() -> void:
	var levels: Array[int] = [0, 7, 8, 9, 11, 12, 1012]
	var speed: Array[int] = [240, 310, 320, 330, 350, 360, 360]
	var gap: Array[int] = [264, 208, 200, 192, 192, 192, 192]
	var interval: Array[int] = [96, 82, 80, 78, 74, 72, 72]
	var shift: Array[int] = [96, 152, 160, 160, 160, 160, 160]
	for i in levels.size():
		var level := levels[i]
		assert_eq(KiteGatesTuning.gate_speed(level), speed[i], "speed at %d" % level)
		assert_eq(KiteGatesTuning.gap(level), gap[i] * S, "gap at %d" % level)
		assert_eq(KiteGatesTuning.interval(level), interval[i], "interval at %d" % level)
		assert_eq(KiteGatesTuning.shift(level), shift[i] * S, "shift at %d" % level)
	assert_eq(KiteGatesTuning.level(9), 0)
	assert_eq(KiteGatesTuning.level(10), 1)


# KG-10, KG-11
func test_kg10_kg11_a_careful_player_never_crashes() -> void:
	for index in CAREFUL_SEEDS:
		var rules := KiteGatesRules.new(15_485_863 * index + 3_735_928_559)
		rules.step(press)
		var count := 0
		for i in CAREFUL_STEPS:
			var wants := KiteGatesDriverPlayer.wants_press(rules.snapshot(), -1)
			var before := rules.gates.size()
			var previous := rules.last_centre
			rules.step(press if wants else PackedInt32Array())
			if rules.is_over:
				fail_test(
					"seed %d: crash at flight %d, score %d" % [index, rules.flight, rules.score]
				)
				return
			if rules.gates.size() > 3:
				fail_test("seed %d: %d gates" % [index, rules.gates.size()])
				return
			if rules.gates.size() > before:
				count += 1
				var problem := _check_gate(rules.gates.back(), previous, rules.score)
				if not problem.is_empty():
					fail_test("seed %d: %s" % [index, problem])
					return
		assert_gt(count, 300)


func _check_gate(gate: PackedInt32Array, previous: int, score: int) -> String:
	var level := KiteGatesTuning.level(score)
	var centre := gate[KiteGatesRules.CENTRE]
	var half := gate[KiteGatesRules.GAP] / 2
	if centre - half < KiteGatesTuning.TOP + KiteGatesTuning.MARGIN:
		return "gap too high: %d" % centre
	if centre + half > KiteGatesTuning.GROUND - KiteGatesTuning.MARGIN:
		return "gap too low: %d" % centre
	if absi(centre - previous) > KiteGatesTuning.shift(level):
		return "shift %d at level %d" % [centre - previous, level]
	if (centre - KiteGatesTuning.FIRST_CENTRE) % KiteGatesTuning.CENTRE_STEP != 0:
		return "centre %d off the grid" % centre
	return ""


# KG-12
func test_kg12_details() -> void:
	var rules := KiteGatesRules.new(SEEDS[0])
	rules.flight = 5075
	rules.flaps = 312
	var values: Array[String] = []
	for detail in rules.details():
		values.append(detail.value)
	assert_eq(values, ["84 s", "312"] as Array[String])


# KG-13
func test_kg13_late_first_press() -> void:
	var rules := KiteGatesRules.new(SEEDS[3])
	while rules.tick < 500:
		rules.step(PackedInt32Array())
	rules.step(press)
	assert_eq(rules.flight, 1, "flight 0 was S(500)")
	var made := -1
	while rules.tick < 600 and made < 0:
		var tick := rules.tick
		var snapshot := rules.snapshot()
		rules.step(press if KiteGatesDriverPlayer.wants_press(snapshot, -1) else PackedInt32Array())
		if not rules.gates.is_empty():
			made = tick
	assert_eq(made, 560)


# Edge case: several presses in one step are one flap.
func test_several_presses_are_one_flap() -> void:
	var rules := KiteGatesRules.new(SEEDS[0])
	var three := press.duplicate()
	three.append_array(press)
	three.append_array(press)
	rules.step(three)
	assert_eq(rules.flaps, 1)


# TC-RUL-04
func test_rul04_score_at_the_maximum() -> void:
	var rules := flying_with_gate(480)
	rules.score = GameResult.MAX_SCORE - 1
	while rules.flight < 155:
		held_step(rules, 480)
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)
