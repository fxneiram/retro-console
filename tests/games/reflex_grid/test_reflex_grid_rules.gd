extends GutTest
## Rules of Reflex Grid (docs/games/reflex-grid.md#test-scenarios): RG-01 to RG-13,
## TC-RUL-04 and TC-RUL-05. S(n) is the step made when tick = n.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]


static func press(cell: int) -> PackedInt32Array:
	var at := centre(cell)
	return PackedInt32Array([GameTouch.encode(GameTouch.Kind.PRESS, at.x, at.y)])


static func centre(cell: int) -> Vector2i:
	return Vector2i(
		(
			(cell % ReflexGridTuning.COLUMNS) * ReflexGridTuning.CELL_WIDTH
			+ ReflexGridTuning.CELL_WIDTH / 2
		),
		(
			(cell / ReflexGridTuning.COLUMNS) * ReflexGridTuning.CELL_HEIGHT
			+ ReflexGridTuning.CELL_HEIGHT / 2
		)
	)


## Steps without presses until tick = [param tick].
static func until(rules: ReflexGridRules, tick: int) -> void:
	while rules.tick < tick and not rules.is_over:
		rules.step(PackedInt32Array())


## A cell that is EMPTY, not locked, and has no item.
static func free_cell(rules: ReflexGridRules) -> int:
	return rules.empty_cells()[0]


## Hits each new target with [param reaction] until [param count] hits.
static func hit_targets(rules: ReflexGridRules, count: int, reaction: int) -> void:
	while rules.hits < count and not rules.is_over:
		var actions := PackedInt32Array()
		for item in rules.items:
			if (
				item[ReflexGridRules.KIND] == ReflexGridRules.Kind.TARGET
				and rules.tick - item[ReflexGridRules.BORN] == reaction
			):
				actions = press(item[ReflexGridRules.CELL])
				break
		rules.step(actions)


# RG-01
func test_rg01_first_target() -> void:
	for run_seed in SEEDS:
		var rules := ReflexGridRules.new(run_seed)
		until(rules, 30)
		assert_true(rules.items.is_empty())
		rules.step(PackedInt32Array())
		assert_eq(rules.items.size(), 1)
		var item := rules.items[0]
		assert_eq(item[ReflexGridRules.KIND], ReflexGridRules.Kind.TARGET)
		assert_eq(item[ReflexGridRules.BORN], 30)
		assert_eq(item[ReflexGridRules.LIFETIME], 108)
		assert_eq(rules.next_spawn, 84)


# RG-02
func test_rg02_hit() -> void:
	var rules := ReflexGridRules.new(SEEDS[0])
	until(rules, 31)
	var cell := rules.items[0][ReflexGridRules.CELL]
	until(rules, 60)
	rules.step(press(cell))
	assert_eq(rules.hits, 1)
	assert_eq(rules.reaction_sum, 30)
	assert_eq(rules.score, 70)
	assert_eq(rules.streak, 1)
	assert_eq(rules.locked_until[cell], 90)
	assert_eq(
		rules.events,
		PackedInt32Array([ReflexGridRules.Mark.HIT * ReflexGridRules.MARK_BASE + cell])
	)


# RG-03
func test_rg03_five_hits() -> void:
	for run_seed in SEEDS:
		var rules := ReflexGridRules.new(run_seed)
		var scores: Array[int] = []
		while rules.hits < 5:
			var before := rules.hits
			hit_targets(rules, before + 1, 30)
			scores.append(rules.score)
		assert_eq(scores, [70, 140, 210, 280, 357] as Array[int])
		assert_eq(rules.streak, 5)


# RG-04
func test_rg04_tie_and_expiry() -> void:
	var rules := ReflexGridRules.new(SEEDS[1])
	until(rules, 31)
	var cell := rules.items[0][ReflexGridRules.CELL]
	until(rules, 138)
	rules.step(press(cell))
	assert_eq(rules.hits, 1)
	assert_eq(rules.score, 20)
	var other := ReflexGridRules.new(SEEDS[1])
	until(other, 139)
	assert_eq(other.lives, 2)
	assert_true(other.items.is_empty())
	assert_eq(other.next_spawn, 183)


# RG-05
func test_rg05_no_press() -> void:
	var rules := ReflexGridRules.new(SEEDS[2])
	var losses: Array[int] = []
	while not rules.is_over:
		var tick := rules.tick
		var lives := rules.lives
		rules.step(PackedInt32Array())
		if rules.lives < lives:
			losses.append(tick)
	assert_eq(losses, [138, 291, 444] as Array[int])
	assert_eq(rules.tick, 444)
	var snapshot := rules.snapshot()
	for i in 10:
		rules.step(press(0))
	assert_eq(rules.snapshot(), snapshot)


# RG-06
func test_rg06_empty_taps() -> void:
	var rules := ReflexGridRules.new(SEEDS[0])
	hit_targets(rules, 1, 30)
	assert_eq(rules.score, 70)
	var cell := free_cell(rules)
	rules.step(press(cell))
	assert_eq(rules.score, 50)
	assert_eq(rules.streak, 0)
	for i in 2:
		rules.step(press(free_cell(rules)))
	assert_eq(rules.score, 10)
	for i in 4:
		rules.step(press(free_cell(rules)))
	assert_eq(rules.score, 0)
	assert_eq(rules.lives, 3)
	assert_eq(rules.empty_taps, 7)


# RG-07
func test_rg07_locked_cell() -> void:
	var rules := ReflexGridRules.new(SEEDS[3])
	until(rules, 31)
	var cell := rules.items[0][ReflexGridRules.CELL]
	until(rules, 60)
	rules.step(press(cell))
	rules.step(press(cell))
	assert_eq(rules.empty_taps, 0)
	until(rules, 89)
	rules.step(press(cell))
	assert_eq(rules.empty_taps, 0)
	assert_eq(rules.tick, 90)
	if rules.item_in(cell) < 0:
		rules.step(press(cell))
		assert_eq(rules.empty_taps, 1)


## Rules with a decoy present, and also a target if [param with_target]; every
## target is hit with reaction [param reaction] until then.
func _with_decoy(run_seed: int, with_target := false, reaction := 20) -> ReflexGridRules:
	var rules := ReflexGridRules.new(run_seed)
	while not rules.is_over:
		var kinds: Array[int] = []
		for item in rules.items:
			kinds.append(item[ReflexGridRules.KIND])
		if (
			kinds.has(ReflexGridRules.Kind.DECOY)
			and (kinds.has(ReflexGridRules.Kind.TARGET) or not with_target)
		):
			return rules
		var actions := PackedInt32Array()
		for item in rules.items:
			if item[ReflexGridRules.KIND] == ReflexGridRules.Kind.TARGET:
				if rules.tick - item[ReflexGridRules.BORN] == reaction:
					actions.append_array(press(item[ReflexGridRules.CELL]))
		rules.step(actions)
	return rules


# RG-08
func test_rg08_decoy_tapped() -> void:
	for run_seed in SEEDS:
		var rules := _with_decoy(run_seed)
		assert_gte(ReflexGridTuning.level(rules.tick), 1)
		var cells: Array[int] = []
		var decoy := -1
		for item in rules.items:
			cells.append(item[ReflexGridRules.CELL])
			if item[ReflexGridRules.KIND] == ReflexGridRules.Kind.DECOY:
				decoy = item[ReflexGridRules.CELL]
		var tick := rules.tick
		rules.step(press(decoy))
		assert_eq(rules.lives, 2)
		assert_true(rules.items.is_empty())
		for cell in cells:
			assert_eq(rules.locked_until[cell], tick + ReflexGridTuning.LOCK)
		assert_eq(rules.next_spawn, tick + ReflexGridTuning.BREAK_AFTER_LOSS)
		assert_eq(rules.decoy_taps, 1)


# RG-09
func test_rg09_decoy_left_alone() -> void:
	for run_seed in SEEDS:
		var rules := _with_decoy(run_seed)
		var decoy: PackedInt32Array
		for item in rules.items:
			if item[ReflexGridRules.KIND] == ReflexGridRules.Kind.DECOY:
				decoy = item
		var streak := rules.streak
		var gone := decoy[ReflexGridRules.BORN] + decoy[ReflexGridRules.LIFETIME]
		# Targets keep being hit, so only the decoy can leave unpressed.
		while rules.tick <= gone:
			var actions := PackedInt32Array()
			for item in rules.items:
				if (
					item[ReflexGridRules.KIND] == ReflexGridRules.Kind.TARGET
					and rules.tick - item[ReflexGridRules.BORN] == 20
				):
					actions = press(item[ReflexGridRules.CELL])
			rules.step(actions)
		var index := rules.item_in(decoy[ReflexGridRules.CELL])
		var still := (
			index >= 0 and rules.items[index][ReflexGridRules.BORN] == decoy[ReflexGridRules.BORN]
		)
		assert_false(still, "the decoy has left")
		assert_eq(rules.lives, 3)
		assert_gte(rules.streak, streak)


# RG-10, TC-RUL-05
func test_rg10_difficulty_table() -> void:
	var spawn := {0: 54, 10: 24, 11: 21, 1011: 21}
	var lifetime := {0: 108, 10: 48, 11: 42, 1011: 42}
	for level_now: int in spawn:
		assert_eq(
			ReflexGridTuning.spawn_interval(level_now), spawn[level_now], "spawn at %d" % level_now
		)
		assert_eq(
			ReflexGridTuning.item_lifetime(level_now),
			lifetime[level_now],
			"lifetime at %d" % level_now
		)
	var decoys := {0: 0, 7: 28, 8: 32, 1008: 32}
	for level_now: int in decoys:
		assert_eq(
			ReflexGridTuning.decoy_percent(level_now), decoys[level_now], "decoys at %d" % level_now
		)
	assert_eq(ReflexGridTuning.level(599), 0)
	assert_eq(ReflexGridTuning.level(600), 1)


# RG-11
func test_rg11_placement() -> void:
	var most := 0
	for index in 200:
		var rules := ReflexGridRules.new(1_000_003 * index + 2_654_435_769)
		while rules.tick < 36_000 and not rules.is_over:
			var count := rules.items.size()
			var actions := PackedInt32Array()
			for item in rules.items:
				if item[ReflexGridRules.KIND] == ReflexGridRules.Kind.TARGET:
					if rules.tick - item[ReflexGridRules.BORN] == 20:
						actions = press(item[ReflexGridRules.CELL])
			rules.step(actions)
			var newest: PackedInt32Array = (
				rules.items.back() if not rules.items.is_empty() else PackedInt32Array()
			)
			if not newest.is_empty() and newest[ReflexGridRules.BORN] == rules.tick - 1:
				# The state of the appearance: the step before, without the new item.
				rules.items.pop_back()
				rules.tick -= 1
				var permitted := rules.permitted_cells()
				rules.tick += 1
				rules.items.append(newest)
				if permitted.is_empty() or not permitted.has(newest[ReflexGridRules.CELL]):
					fail_test(
						"seed %d tick %d: %s not in %s" % [index, rules.tick, newest, permitted]
					)
					return
			most = maxi(most, rules.items.size())
			if rules.items.size() > 3 or count > 3:
				fail_test("seed %d: more than 3 items" % index)
				return
	assert_between(most, 1, 3)


# RG-12
func test_rg12_details() -> void:
	var rules := ReflexGridRules.new(SEEDS[0])
	hit_targets(rules, 1, 25)
	rules.step(press(free_cell(rules)))
	var values: Array[String] = []
	var keys: Array[StringName] = []
	for detail in rules.details():
		keys.append(detail.label_key)
		values.append(detail.value)
	assert_eq(values, ["417 ms", "50 %", "1"] as Array[String])
	assert_eq(
		keys,
		(
			[&"REFLEX_GRID_REACTION", &"REFLEX_GRID_ACCURACY", &"REFLEX_GRID_BEST_STREAK"]
			as Array[StringName]
		)
	)
	var empty := ReflexGridRules.new(SEEDS[0])
	assert_eq(empty.details().size(), 1)


# RG-13
func test_rg13_decoy_then_target_on_last_life() -> void:
	for run_seed in SEEDS:
		var rules := _with_decoy(run_seed, true, 40)
		rules.lives = 1
		var decoy := -1
		var target := -1
		for item in rules.items:
			if item[ReflexGridRules.KIND] == ReflexGridRules.Kind.DECOY:
				decoy = item[ReflexGridRules.CELL]
			else:
				target = item[ReflexGridRules.CELL]
		if target < 0:
			continue
		var score := rules.score
		var actions := press(decoy)
		actions.append_array(press(target))
		rules.step(actions)
		assert_true(rules.is_over)
		assert_eq(rules.score, score)
		return
	fail_test("no seed had a decoy and a target together")


# TC-RUL-04
func test_rul04_score_at_the_maximum() -> void:
	var rules := ReflexGridRules.new(SEEDS[0])
	rules.score = 9_999_990
	hit_targets(rules, 1, 1)
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)


# Edge case: an empty tap with a score of 5 gives 0.
func test_empty_tap_never_below_zero() -> void:
	var rules := ReflexGridRules.new(SEEDS[0])
	rules.score = 5
	rules.step(press(free_cell(rules)))
	assert_eq(rules.score, 0)
