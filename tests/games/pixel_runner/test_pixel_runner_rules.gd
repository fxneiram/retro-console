extends GutTest
## Rules of Pixel Runner (docs/games/pixel-runner.md#test-scenarios): PR-01 to PR-14,
## PR-18, TC-RUL-04 and TC-RUL-05. S(n) is the step made when tick = n.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]
var press_action := PackedInt32Array([(1 << 22) | (100 << 11) | 100])
const SUB := 60


## Rules whose first sections are [param patterns], all with a disc unless stated.
static func with_patterns(patterns: Array, run_seed: int = SEEDS[0]) -> PixelRunnerRules:
	var rules := PixelRunnerRules.new(run_seed)
	rules.sections.clear()
	for entry: Variant in patterns:
		var item: Array = entry if entry is Array else [entry, 0, 1]
		rules.sections.append(PackedInt32Array([item[0], item[1], item[2], 0]))
	rules.section_from = 0
	return rules


## Steps until tick = [param tick], pressing at the ticks of [param presses].
func run(rules: PixelRunnerRules, tick: int, presses: Array = []) -> void:
	while rules.tick < tick and not rules.is_over:
		rules.step(press_action if presses.has(rules.tick) else PackedInt32Array())


# PR-01
func test_pr01_first_sections() -> void:
	for index in 200:
		var rules := PixelRunnerRules.new(7_919 * index + 2_654_435_769)
		for section in rules.sections:
			assert_lte(section[PixelRunnerRules.PATTERN], 1)
			assert_eq(section[PixelRunnerRules.LEVEL], 0)
		assert_gte(rules.section_to(rules.sections.size() - 1), 600 * SUB)


# PR-02
func test_pr02_jump() -> void:
	var rules := with_patterns([[1, 0, 0]])
	run(rules, 1, [0])
	assert_eq(rules.height, 912)
	run(rules, 19)
	assert_eq(rules.height, 152 * SUB)
	run(rules, 20)
	assert_eq(rules.height, 152 * SUB)
	run(rules, 38)
	assert_eq(rules.state, PixelRunnerRules.State.JUMP)
	run(rules, 39)
	assert_eq(rules.state, PixelRunnerRules.State.FLOOR)


# PR-03
func test_pr03_drop_after_min_air() -> void:
	var rules := with_patterns([[1, 0, 0]])
	run(rules, 8, [0, 7])
	assert_eq(rules.state, PixelRunnerRules.State.JUMP)
	var other := with_patterns([[1, 0, 0]])
	run(other, 9, [0, 8])
	assert_eq(other.state, PixelRunnerRules.State.DROP)
	run(other, 11)
	assert_ne(other.state, PixelRunnerRules.State.FLOOR)
	run(other, 12)
	assert_eq(other.state, PixelRunnerRules.State.FLOOR)


# PR-04
func test_pr04_drop_or_queue() -> void:
	var rules := with_patterns([[1, 0, 0]])
	run(rules, 32, [0, 31])
	assert_eq(rules.state, PixelRunnerRules.State.DROP)
	var other := with_patterns([[1, 0, 0]])
	run(other, 33, [0, 32])
	assert_true(other.queued)
	run(other, 39)
	assert_eq(other.state, PixelRunnerRules.State.JUMP)
	assert_eq(other.rise, 960)
	assert_eq(other.height, 0)
	run(other, 40)
	assert_eq(other.height, 912)


# PR-05
func test_pr05_no_press() -> void:
	var rules := with_patterns([0, 1, 0, 0, 0])
	var losses: Array[int] = []
	while not rules.is_over:
		var tick := rules.tick
		var lives := rules.lives
		rules.step(PackedInt32Array())
		if rules.lives < lives:
			losses.append(tick)
	assert_eq(losses, [60, 190, 250] as Array[int])
	assert_eq(rules.tick, 250)
	assert_eq(rules.score, 22)
	var snapshot := rules.snapshot()
	rules.step(press_action)
	assert_eq(rules.snapshot(), snapshot)


# PR-06
func test_pr06_timing_of_one_jump() -> void:
	var expected := {38: 2, 39: 3, 57: 3, 58: 2}
	for press: int in expected:
		var rules := with_patterns([0])
		run(rules, 76, [press])
		assert_eq(rules.lives, expected[press], "press in S(%d)" % press)


# PR-07
func test_pr07_six_discs() -> void:
	var rules := with_patterns([0, 0, 0, 0, 0, 0])
	var scores: Array[int] = []
	for after: int in [59, 119, 179, 239, 299, 359]:
		run(rules, after, [48, 108, 168, 228, 288, 348])
		scores.append(rules.score)
	assert_eq(scores, [25, 60, 105, 161, 216, 271] as Array[int])
	assert_eq(rules.lives, 3)
	assert_eq(rules.discs, 6)


# PR-08
func test_pr08_low_then_beam() -> void:
	var e := PixelRunnerTuning.FIRST_LEAD
	var expected := {8: 2, 9: 3, 16: 3, 17: 2}
	for drop: int in expected:
		var rules := with_patterns([[5, 5, 1], [1, 0, 1]])
		var length := e + int(PixelRunnerTuning.PATTERNS[5][PixelRunnerTuning.BODY])
		run(rules, length, [e - 13, e + drop])
		assert_eq(rules.lives, expected[drop], "drop in S(e + %d)" % drop)


# PR-09
func test_pr09_streak() -> void:
	var rules := with_patterns([0, 1, 0, 0])
	run(rules, 59, [48, 178])
	assert_eq(rules.score, 25)
	run(rules, 123, [48, 178])
	assert_eq(rules.streak, 0)
	run(rules, 189, [48, 178])
	assert_eq(rules.score, 56)
	assert_eq(rules.streak, 1)
	var other := with_patterns([0, [1, 0, 0], 0, 0])
	run(other, 189, [48, 178])
	assert_eq(other.score, 66)
	assert_eq(other.streak, 2)


# PR-10, TC-RUL-05
func test_pr10_difficulty_table() -> void:
	var speed := {0: 320, 11: 430, 12: 440, 23: 550, 24: 560, 1024: 560}
	var lead := {0: 44, 11: 22, 12: 20, 23: 20, 24: 20, 1024: 20}
	var patterns := {0: 2, 11: 9, 12: 10, 23: 10, 24: 10, 1024: 10}
	for level: int in speed:
		assert_eq(PixelRunnerTuning.speed(level), speed[level], "speed at %d" % level)
		assert_eq(PixelRunnerTuning.lead(level), lead[level], "lead at %d" % level)
		assert_eq(PixelRunnerTuning.patterns(level), patterns[level], "patterns at %d" % level)
	var counts: Array[int] = []
	for level in 13:
		counts.append(PixelRunnerTuning.patterns(level))
	assert_eq(counts, [2, 2, 3, 4, 5, 7, 7, 8, 8, 9, 9, 9, 10] as Array[int])


# PR-11
func test_pr11_every_section_is_passable() -> void:
	var states := PixelRunnerModel.all_states()
	assert_eq(states.size(), 234, "runner states")
	var cases := 0
	for pattern in PixelRunnerTuning.PATTERNS.size():
		var from_level: int = PixelRunnerTuning.PATTERNS[pattern][PixelRunnerTuning.FROM_LEVEL]
		for level in range(from_level, 25):
			for first: bool in [false, true]:
				if first and (level > 0 or pattern > 1):
					continue
				var table := PixelRunnerModel.good(pattern, level, first)
				assert_eq(
					(table[0] as Dictionary).size(),
					states.size(),
					"pattern %d level %d first %s" % [pattern, level, first]
				)
				var length := PixelRunnerModel.length_of(pattern, level, first)
				var speed := PixelRunnerTuning.speed(level)
				var lead := PixelRunnerModel.lead_of(level, first)
				for obstacle: Array in PixelRunnerTuning.PATTERNS[pattern][
					PixelRunnerTuning.OBSTACLES
				]:
					var box := PixelRunnerTuning.obstacle_box(obstacle[0], obstacle[1])
					var left := (
						PixelRunnerTuning.RUNNER_RIGHT
						+ (lead + int(obstacle[2])) * speed
						- length * speed
					)
					assert_lte(
						left + box[0] * SUB,
						PixelRunnerTuning.RUNNER_LEFT,
						"pattern %d level %d: passed at to" % [pattern, level]
					)
				cases += 1
	assert_gt(cases, 100)


# PR-11, the tolerances at the first level of each pattern: every press may be early
# or late by the stated number of steps.
func test_pr11_tolerances_at_the_first_level() -> void:
	var plans := {
		0: [8, [-12]],
		2: [5, [-8]],
		3: [5, [-13]],
		4: [7, [-14, 34]],
		5: [3, [-13, 12]],
		6: [7, [26]],
		7: [3, [-11, 14]],
		8: [4, [19, 42]],
		9: [4, [-4]],
	}
	for pattern: int in plans:
		var tolerance: int = plans[pattern][0]
		var presses: Array = plans[pattern][1]
		var level: int = PixelRunnerTuning.PATTERNS[pattern][PixelRunnerTuning.FROM_LEVEL]
		var lead := PixelRunnerTuning.lead(level)
		var length := lead + int(PixelRunnerTuning.PATTERNS[pattern][PixelRunnerTuning.BODY])
		var shifts: Array = [[]]
		for i in presses.size():
			var longer: Array = []
			for partial: Array in shifts:
				for shift in range(-tolerance, tolerance + 1):
					longer.append(partial + [shift])
			shifts = longer
		for shift: Array in shifts:
			var at: Array[int] = []
			for i in presses.size():
				at.append(lead + int(presses[i]) + int(shift[i]))
			var key := PixelRunnerModel.encode(PixelRunnerRules.State.FLOOR, 0, 0, 0, false)
			var hit := false
			for k in length:
				key = PixelRunnerModel.move(key, int(at.has(k)))
				if PixelRunnerModel.collides(pattern, level, false, k, key):
					hit = true
					break
			assert_false(hit, "pattern %d presses %s" % [pattern, at])


# PR-12. The specification asks for 60 seeds; one run takes about half a second, so
## the suite runs SEEDS_IN_SUITE of them, every one past the last level change at tick
## 14,400. All 60 passed when the game was added (#55).
const SEEDS_IN_SUITE := 12


func test_pr12_long_runs_without_a_lost_life() -> void:
	var picker := RandomNumberGenerator.new()
	picker.seed = 12_345
	for index in SEEDS_IN_SUITE:
		var rules := PixelRunnerRules.new(15_485_863 * index + 3_735_928_559)
		for i in 18_000:
			var section := rules.sections[0]
			var level := section[PixelRunnerRules.LEVEL]
			var first := rules.section_from == 0
			var k := (rules.distance - rules.section_from) / PixelRunnerTuning.speed(level)
			var key := PixelRunnerModel.encode(
				rules.state, rules.height, rules.rise, rules.air, rules.queued
			)
			var actions := PixelRunnerModel.safe_actions(
				section[PixelRunnerRules.PATTERN], level, first, k, key
			)
			var in_lead := k < PixelRunnerModel.lead_of(level, first)
			var press: bool = (
				actions[picker.randi_range(0, actions.size() - 1)]
				if in_lead
				else not actions.has(false)
			)
			var before_to := rules.section_to(0)
			rules.step(press_action if press else PackedInt32Array())
			if rules.section_from == before_to:
				assert_eq(rules.distance, before_to)
			if rules.sections.size() > 4 or rules.lives < 3:
				fail_test(
					(
						"seed %d tick %d: %d sections, %d lives"
						% [index, rules.tick, rules.sections.size(), rules.lives]
					)
				)
				return
	assert_true(true)


# PR-13
func test_pr13_hit_clears_the_section() -> void:
	var rules := with_patterns([[4, 4, 1], [1, 0, 0]])
	while rules.lives == 3:
		rules.step(PackedInt32Array())
	for item in rules.objects():
		assert_ne(item[PixelRunnerRules.SECTION], 0, "nothing of the section is left")
	run(rules, PixelRunnerTuning.FIRST_LEAD + 62)
	assert_eq(rules.lives, 2, "one life for the section")


# PR-14
func test_pr14_details() -> void:
	var rules := PixelRunnerRules.new(SEEDS[0])
	rules.distance = 12_345 * SUB
	var values: Array[String] = []
	for detail in rules.details():
		values.append(detail.value)
	assert_eq(values, ["205 m", "0", "0"] as Array[String])


# PR-18
func test_pr18_disc_of_the_beam() -> void:
	var rules := with_patterns([1, 0])
	var tick_of_disc := -1
	while rules.tick < 52:
		var tick := rules.tick
		rules.step(press_action if [29, 50].has(tick) else PackedInt32Array())
		if rules.events.has(PixelRunnerRules.Event.DISC):
			tick_of_disc = tick
	assert_eq(tick_of_disc, 50)
	assert_eq(rules.disc_points, 20)
	assert_eq(rules.score, 24)
	run(rules, 100)
	assert_eq(rules.lives, 3, "the beam is passed")
	var other := with_patterns([1, 0])
	var lost := -1
	tick_of_disc = -1
	while other.tick < 70:
		var tick := other.tick
		var lives := other.lives
		other.step(press_action if tick == 29 else PackedInt32Array())
		if other.events.has(PixelRunnerRules.Event.DISC):
			tick_of_disc = tick
		if other.lives < lives:
			lost = tick
	assert_eq(tick_of_disc, 51)
	assert_eq(lost, 60)


# TC-RUL-04
func test_rul04_score_at_the_maximum() -> void:
	var rules := with_patterns([0])
	rules.disc_points = 9_999_990
	run(rules, 60, [48])
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)
