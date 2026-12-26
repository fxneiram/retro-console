extends GutTest
## Rules of Neon Dodge (docs/games/neon-dodge.md#test-scenarios): ND-01 to ND-15,
## TC-RUL-04 and TC-RUL-05. S(n) is the step made when tick = n.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]
const S := NeonDodgeTuning.SUB
## ND-09 asks for 200 seeds of 36,000 steps; the suite runs FOLLOW_SEEDS of them, and
## the pull request of #57 records the run with all 200.
const FOLLOW_SEEDS := 6
const FOLLOW_STEPS := 36_000


## Rules without waves (next_wave far away) and with the given waves and discs.
static func with_waves(waves: Array, discs: Array = [], run_seed: int = SEEDS[0]) -> NeonDodgeRules:
	var rules := NeonDodgeRules.new(run_seed)
	rules.waves.clear()
	for wave: Array in waves:
		rules.waves.append(PackedInt32Array(wave))
	rules.disc_list.clear()
	for disc: Array in discs:
		rules.disc_list.append(PackedInt32Array(disc))
	rules.next_wave = 1_000_000
	return rules


static func lane(side: int, number: int) -> Array:
	return [side, 0, 210, NeonDodgeTuning.Pattern.SINGLE, number]


static func drag(dx: int, dy: int) -> PackedInt32Array:
	return PackedInt32Array([GameTouch.encode(GameTouch.Kind.DRAG, dx + 1024, dy + 1024)])


## Steps until a life is lost or [param limit]; returns the tick of the loss or -1.
static func loss_tick(rules: NeonDodgeRules, limit: int) -> int:
	while rules.tick < limit and not rules.is_over:
		var tick := rules.tick
		var lives := rules.lives
		rules.step(PackedInt32Array())
		if rules.lives < lives:
			return tick
	return -1


## One step with the circle and its goal on the guide.
static func step_on_guide(rules: NeonDodgeRules) -> void:
	var g := rules.guide(rules.tick)
	rules.x = g[0]
	rules.y = g[1]
	rules.goal_x = g[0]
	rules.goal_y = g[1]
	rules.step(PackedInt32Array())


# ND-01
func test_nd01_first_wave() -> void:
	for index in 200:
		var rules := NeonDodgeRules.new(7_919 * index + 2_654_435_769)
		for i in 61:
			rules.step(PackedInt32Array())
		assert_eq(rules.waves.size(), 1)
		var wave := rules.waves[0]
		assert_lte(wave[NeonDodgeRules.PATTERN], NeonDodgeTuning.Pattern.AIMED)
		assert_eq(wave.size(), NeonDodgeRules.LANES + 1)
		var expected := 162 if wave[NeonDodgeRules.SIDE] == NeonDodgeTuning.Side.BOTTOM else 132
		assert_eq(wave[NeonDodgeRules.ENTER], expected)
		assert_eq(rules.next_wave, 144)


# ND-02
func test_nd02_drag_with_max_step() -> void:
	var rules := with_waves([])
	var seen: Array[int] = []
	for i in 6:
		rules.step(drag(100, 0) if i == 0 else PackedInt32Array())
		seen.append(rules.x / S)
	assert_eq(seen, [366, 396, 426, 436, 436, 436] as Array[int])


# ND-03
func test_nd03_goal_at_the_limit() -> void:
	var rules := with_waves([])
	while rules.tick < 9:
		rules.step(drag(-600, 0) if rules.tick == 0 else PackedInt32Array())
	assert_eq(rules.x, 76 * S)
	while rules.tick < 21:
		rules.step(drag(10, 0) if rules.tick == 20 else PackedInt32Array())
	assert_eq(rules.x, 86 * S)


# ND-04
func test_nd04_shards_from_the_top() -> void:
	for number: int in [5, 6]:
		var rules := with_waves([lane(NeonDodgeTuning.Side.TOP, number)])
		assert_eq(loss_tick(rules, 400), 121, "lane %d" % number)
		assert_true(rules.waves.is_empty())
		assert_eq(rules.next_wave, 181)
	for number: int in [4, 7]:
		var rules := with_waves([lane(NeonDodgeTuning.Side.TOP, number)])
		assert_eq(loss_tick(rules, 400), -1, "lane %d" % number)


# ND-05
func test_nd05_other_sides() -> void:
	var cases := [
		[lane(NeonDodgeTuning.Side.BOTTOM, 5), 121],
		[lane(NeonDodgeTuning.Side.RIGHT, 8), 79],
		[lane(NeonDodgeTuning.Side.LEFT, 8), 79],
	]
	for case: Array in cases:
		var rules := with_waves([case[0]])
		assert_eq(loss_tick(rules, 400), case[1], str(case[0]))


# ND-06
func test_nd06_waves_leave() -> void:
	var cases := [
		[lane(NeonDodgeTuning.Side.TOP, 0), 259], [lane(NeonDodgeTuning.Side.LEFT, 0), 176]
	]
	for case: Array in cases:
		var rules := with_waves([case[0]])
		var gone := -1
		while gone < 0 and rules.tick < 400:
			var tick := rules.tick
			rules.step(PackedInt32Array())
			if rules.waves.is_empty():
				gone = tick
		assert_eq(gone, case[1], str(case[0]))


# ND-07
func test_nd07_disc_at_the_circle() -> void:
	var rules := with_waves([], [[6, 9, 180]])
	rules.step(PackedInt32Array())
	assert_eq(rules.score, 20)
	assert_eq(rules.streak, 1)
	assert_true(rules.disc_list.is_empty())


# ND-08
func test_nd08_disc_missed() -> void:
	var rules := with_waves([], [[1, 1, 180]])
	rules.streak = 3
	while rules.tick < 180:
		rules.step(PackedInt32Array())
	assert_true(_has_disc(rules, 1, 1, 180), "present after S(179)")
	rules.step(PackedInt32Array())
	assert_false(_has_disc(rules, 1, 1, 180), "gone after S(180)")
	assert_eq(rules.streak, 0)


func _has_disc(rules: NeonDodgeRules, column: int, row: int, until: int) -> bool:
	for disc in rules.disc_list:
		if disc[0] == column and disc[1] == row and disc[2] == until:
			return true
	return false


# ND-09
func test_nd09_the_guide_is_safe() -> void:
	for index in FOLLOW_SEEDS:
		var rules := NeonDodgeRules.new(15_485_863 * index + 3_735_928_559)
		var made := 0
		for i in FOLLOW_STEPS:
			var count := rules.waves.size()
			var streak := rules.streak
			step_on_guide(rules)
			if rules.lives < 3 or rules.streak < streak:
				fail_test(
					(
						"seed %d tick %d: lives %d, streak %d to %d"
						% [index, rules.tick, rules.lives, streak, rules.streak]
					)
				)
				return
			if rules.waves.size() > count:
				made += 1
				if rules.permitted_count < 6:
					fail_test(
						(
							"seed %d tick %d: %d permitted lanes"
							% [index, rules.tick, rules.permitted_count]
						)
					)
					return
		assert_gt(made, 1000)


# ND-10
func test_nd10_twenty_seconds_on_the_guide() -> void:
	for run_seed in SEEDS:
		var rules := NeonDodgeRules.new(run_seed)
		for i in 1200:
			step_on_guide(rules)
		assert_eq(rules.discs, 10)
		assert_eq(rules.score, 639)


# ND-11, TC-RUL-05
func test_nd11_difficulty_table() -> void:
	var levels: Array[int] = [0, 9, 10, 11, 12, 16, 17, 1017]
	var interval: Array[int] = [84, 39, 34, 29, 24, 24, 24, 24]
	var speed: Array[int] = [210, 390, 410, 430, 450, 530, 540, 540]
	var warning: Array[int] = [72, 45, 42, 42, 42, 42, 42, 42]
	for i in levels.size():
		assert_eq(
			NeonDodgeTuning.wave_interval(levels[i]), interval[i], "interval at %d" % levels[i]
		)
		assert_eq(NeonDodgeTuning.shard_speed(levels[i]), speed[i], "speed at %d" % levels[i])
		assert_eq(NeonDodgeTuning.warning(levels[i]), warning[i], "warning at %d" % levels[i])
	var counts: Array[int] = []
	for level in 8:
		counts.append(NeonDodgeTuning.patterns(level))
	assert_eq(counts, [2, 3, 3, 4, 4, 5, 5, 6] as Array[int])


# ND-12: at every level from 0 to 20, four waves are made with stops planned from
# that time on, and each is checked against the lanes permitted at its making.
func test_nd12_every_wave_at_every_level() -> void:
	for index in 200:
		var rules := NeonDodgeRules.new(104_729 * index + 1_103_515_245)
		for level in 21:
			rules.tick = level * NeonDodgeTuning.LEVEL_TICKS + 120
			rules.first_leg = rules.tick / NeonDodgeTuning.LEG
			var last := rules.stops[rules.stops.size() - 1]
			rules.stops = [last]
			rules.waves.clear()
			for wave_index in 4:
				rules._plan_stops()
				rules.next_wave = rules.tick
				rules._make_wave()
				var wave: PackedInt32Array = rules.waves.back()
				var problem := _check_wave(rules, wave)
				if not problem.is_empty():
					fail_test("seed %d level %d: %s" % [index, level, problem])
					return
				rules.tick += 1
	assert_true(true)


## An empty text if the wave is fair; otherwise what is wrong.
func _check_wave(rules: NeonDodgeRules, wave: PackedInt32Array) -> String:
	var side := wave[NeonDodgeRules.SIDE]
	var lead := wave[NeonDodgeRules.ENTER] - rules.tick
	var least := 72 if side == NeonDodgeTuning.Side.BOTTOM else 42
	if lead < least:
		return "warning of %d ticks" % lead
	var permitted := rules.permitted_lanes(
		side, wave[NeonDodgeRules.ENTER], wave[NeonDodgeRules.SPEED]
	)
	var lanes := wave.slice(NeonDodgeRules.LANES)
	for item in lanes:
		if not permitted.has(item):
			return "forbidden lane %d" % item
	if not _fits(wave[NeonDodgeRules.PATTERN], lanes, permitted):
		return "lanes %s for pattern %d" % [lanes, wave[NeonDodgeRules.PATTERN]]
	return ""


func _fits(pattern: int, lanes: PackedInt32Array, permitted: PackedInt32Array) -> bool:
	match pattern:
		NeonDodgeTuning.Pattern.SINGLE, NeonDodgeTuning.Pattern.AIMED:
			return lanes.size() == 1
		NeonDodgeTuning.Pattern.PAIR:
			return lanes.size() == 2 and lanes[0] != lanes[1]
		NeonDodgeTuning.Pattern.BLOCK:
			return lanes.size() == 1 or (lanes.size() == 3 and lanes[2] == lanes[0] + 2)
		NeonDodgeTuning.Pattern.COMB:
			if lanes.is_empty():
				return false
			for item in lanes:
				if item % 3 != lanes[0] % 3:
					return false
			return true
	return lanes == permitted


# ND-13
func test_nd13_one_life_for_two_shards() -> void:
	var rules := with_waves([lane(NeonDodgeTuning.Side.TOP, 5), lane(NeonDodgeTuning.Side.TOP, 6)])
	assert_eq(loss_tick(rules, 400), 121)
	assert_eq(rules.lives, 2)


# ND-14: the circle starts 60 u right of the disc, out of reach, and a drag in S(121)
# brings it onto the disc and into the shard of lane 6 in the same step.
func test_nd14_last_life_and_a_disc() -> void:
	var rules := with_waves([lane(NeonDodgeTuning.Side.TOP, 6)], [[6, 9, 1000]])
	rules.lives = 1
	rules.x = 396 * S
	rules.goal_x = 396 * S
	while rules.tick < 121:
		rules.step(PackedInt32Array())
	assert_false(rules.is_over, "no contact before S(121)")
	assert_eq(rules.discs, 0)
	rules.step(drag(-30, 0))
	assert_true(rules.is_over)
	assert_eq(rules.tick, 121)
	assert_eq(rules.discs, 0, "the disc does not count")


# ND-15
func test_nd15_details() -> void:
	var rules := NeonDodgeRules.new(SEEDS[0])
	rules.tick = 5075
	rules.discs = 33
	rules.best_streak = 12
	var values: Array[String] = []
	for detail in rules.details():
		values.append(detail.value)
	assert_eq(values, ["84 s", "33", "12"] as Array[String])


# TC-RUL-04
func test_rul04_score_at_the_maximum() -> void:
	var rules := with_waves([], [[6, 9, 180]])
	rules.disc_points = 9_999_990
	rules.step(PackedInt32Array())
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)
