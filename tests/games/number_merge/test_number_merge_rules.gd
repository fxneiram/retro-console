extends GutTest
## Rules of Number Merge (docs/games/number-merge.md#test-scenarios): NM-01 to NM-14,
## TC-RUL-04 and TC-RUL-05. S(n) is the step made when tick = n.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]

## The worked examples: board, press (row, column), points of the move.
const EXAMPLES: Array = [
	[[". . . a b", ". . 2 . 1", ". . 1 . 2", ". . . 2 2", "2 a 2 . ."], [3, 3], 30],
	[["b 2 b 1 2", ". . 2 . 1", ". . 1 b 2", ". 1 . 3 .", "2 1 2 . 1"], [4, 1], 320],
	[["2 . 2 1 2", ". . 2 b 1", ". a 1 2 2", ". . . 3 .", ". 5 a . 1"], [0, 0], 30],
	[["3 b . 1 2", ". . 2 2 1", "b 1 1 2 2", ". a . 3 .", ". 5 1 . 1"], [4, 4], 80],
	[["3 2 a 1 2", ". . 2 2 1", "2 1 1 2 .", ". 1 . 3 .", "b 5 b . 3"], [2, 2], 320],
	[["3 2 1 1 2", ". . . 2 1", "a . 5 . .", ". 1 . 3 b", "2 5 2 b 3"], [0, 3], 320],
	[["3 . . 5 .", ". . . . 1", "1 b 5 a .", "a 1 . 3 2", "2 5 2 2 3"], [4, 3], 850],
	[["3 . . a .", "a . . b 1", "1 2 5 1 .", "1 1 . . 2", "2 . . . ."], [2, 0], 180],
	[["3 . . 1 .", "1 . 1 2 1", "4 . 5 1 a", ". 1 . a 2", ". 2 b . 1"], [1, 2], 80],
]
const BEFORE_THE_END := ["3 1 3 6 2", "2 6 a 3 1", "6 1 4 5 2", "4 2 1 6 5", "2 4 3 3 6"]


## Rules with the board of [param rows]; digits are numbers, letters arrivals.
static func with_board(rows: Array, run_seed: int = SEEDS[0]) -> NumberMergeRules:
	var rules := NumberMergeRules.new(run_seed)
	rules.cells.fill(0)
	rules.arrivals.fill(0)
	for row in rows.size():
		var tokens: PackedStringArray = (rows[row] as String).split(" ")
		for column in tokens.size():
			var token := tokens[column]
			var cell := row * 5 + column
			if token.is_empty() or token == ".":
				continue
			if token.is_valid_int():
				rules.cells[cell] = token.to_int()
			else:
				rules.arrivals[cell] = token.unicode_at(0) - "a".unicode_at(0) + 1
	rules.phase = NumberMergeRules.Phase.READY
	return rules


static func press(cell: int) -> PackedInt32Array:
	var at := centre(cell)
	return PackedInt32Array([GameTouch.encode(GameTouch.Kind.PRESS, at.x, at.y)])


static func centre(cell: int) -> Vector2i:
	return Vector2i(
		NumberMergeTuning.X0 + (cell % 5) * NumberMergeTuning.PITCH + 56,
		NumberMergeTuning.Y0 + (cell / 5) * NumberMergeTuning.PITCH + 56
	)


## Presses [param cell] and steps until the move has ended.
static func move(rules: NumberMergeRules, cell: int) -> void:
	rules.step(press(cell))
	while rules.phase == NumberMergeRules.Phase.PULL:
		rules.step(PackedInt32Array())


static func until(rules: NumberMergeRules, tick: int) -> void:
	while rules.tick < tick and not rules.is_over:
		rules.step(PackedInt32Array())


# NM-01
func test_nm01_first_board() -> void:
	for index in 200:
		var rules := NumberMergeRules.new(7_919 * index + 2_654_435_769)
		var numbers := 0
		for value in rules.cells:
			if value != 0:
				numbers += 1
				assert_between(value, 1, 2)
		assert_gte(numbers, 8)
		var arrivals := 0
		for cell in 25:
			if rules.arrivals[cell] != 0:
				arrivals += 1
				assert_eq(rules.cells[cell], 0, "arrival in an empty cell")
		assert_eq(arrivals, mini(3, rules.cells.count(0)))
		assert_false(NumberMergeRules.awake_in(rules.cells).is_empty())
		assert_eq(rules.phase, NumberMergeRules.Phase.READY)


# NM-02
func test_nm02_one_wave() -> void:
	var rules := with_board(["1 . . 1 ."])
	rules.step(press(0))
	until(rules, 20)
	assert_eq(rules.cells[0], 1)
	assert_eq(rules.cells[3], 1)
	assert_eq(rules.score, 0)
	rules.step(PackedInt32Array())
	assert_eq(rules.cells[0], 2)
	assert_eq(rules.cells[3], 0)
	assert_eq(rules.score, 20)
	assert_eq(rules.moves, 1)
	assert_eq(rules.phase, NumberMergeRules.Phase.READY)


# NM-03
func test_nm03_presses_without_effect() -> void:
	var rules := with_board(["1 2 . 1 1"])
	rules.step(press(0))
	rules.step(press(2))
	var gap := PackedInt32Array([GameTouch.encode(GameTouch.Kind.PRESS, 140, 220)])
	rules.step(gap)
	assert_eq(rules.moves, 0)
	assert_eq(rules.phase, NumberMergeRules.Phase.READY)


# NM-04
func test_nm04_four_at_once() -> void:
	var rules := with_board([". . 2 . .", "", "2 . 2 . 2", "", ". . 2 . ."])
	move(rules, 12)
	assert_eq(rules.cells[12], 6)
	assert_eq(rules.score, 240)


# NM-05
func test_nm05_seven_leaves() -> void:
	var rules := with_board([". . 6 . .", "", "6 . 6 . 6", "", ". . 6 . ."])
	rules.step(press(12))
	until(rules, 20)
	var growth_before := rules.arrivals.duplicate()
	rules.step(PackedInt32Array())
	assert_eq(rules.sevens, 1)
	assert_eq(rules.score, 600)
	assert_eq(growth_before[12], 0)
	assert_eq(rules.events, PackedInt32Array([NumberMergeRules.Event.SEVEN * 32 + 12]))


# NM-06
func test_nm06_three_waves() -> void:
	var rules := with_board(EXAMPLES[6][0])
	rules.step(press(23))
	var scores: Array[int] = []
	for after: int in [21, 41, 61]:
		until(rules, after)
		scores.append(rules.score)
	assert_eq(scores, [30, 230, 850] as Array[int])
	assert_eq(rules.sevens, 1)
	assert_eq(rules.longest_chain, 3)


# NM-07
func test_nm07_worked_examples() -> void:
	for index in EXAMPLES.size():
		var example: Array = EXAMPLES[index]
		var rules := with_board(example[0])
		var arrivals := rules.arrivals.duplicate()
		move(rules, example[1][0] * 5 + example[1][1])
		assert_eq(rules.score, example[2], "board %d" % (index + 1))
		for cell in 25:
			if arrivals[cell] != 0:
				assert_eq(rules.cells[cell], arrivals[cell], "board %d cell %d" % [index + 1, cell])


# NM-08
func test_nm08_extra_growth() -> void:
	for run_seed in SEEDS:
		var rules := with_board(["1 . . . 1"], run_seed)
		rules.arrivals[12] = 5
		move(rules, 0)
		assert_eq(rules.cells[0], 2)
		assert_eq(rules.cells[12], 5)
		assert_false(NumberMergeRules.awake_in(rules.cells).is_empty())


# NM-09
func test_nm09_end_of_a_run() -> void:
	for index in 200:
		var rules := with_board(BEFORE_THE_END, 104_729 * index + 1_103_515_245)
		move(rules, 23)
		assert_eq(rules.score, 140)
		assert_false(rules.cells.has(0), "full board")
		var a := rules.cells[21]
		var b := rules.cells[22]
		var expected := a != 2 and b != 1 and b != 5 and a != b
		assert_eq(rules.is_over, expected, "cells 21 and 22: %d %d" % [a, b])


# NM-10
func test_nm10_presses_during_a_wave() -> void:
	var rules := with_board(["1 . . 1 ."])
	var both := press(0)
	both.append_array(press(3))
	rules.step(both)
	until(rules, 10)
	rules.step(press(3))
	until(rules, 20)
	rules.step(press(3))
	assert_eq(rules.moves, 1)
	assert_eq(rules.cells[0], 2)
	assert_eq(rules.cells[3], 0)


# NM-11, TC-RUL-05
func test_nm11_difficulty_table() -> void:
	var moves: Array[int] = [0, 9, 10, 39, 40, 49, 50, 79, 80, 1080]
	var highest: Array[int] = [2, 2, 3, 5, 6, 6, 6, 6, 6, 6]
	var arrivals: Array[int] = [3, 3, 3, 3, 3, 3, 4, 4, 5, 5]
	for i in moves.size():
		var level := NumberMergeTuning.level(moves[i])
		assert_eq(NumberMergeTuning.highest_arrival(level), highest[i], "highest at %d" % moves[i])
		assert_eq(NumberMergeTuning.arrivals(level), arrivals[i], "arrivals at %d" % moves[i])


# NM-12
func test_nm12_random_runs() -> void:
	var picker := RandomNumberGenerator.new()
	picker.seed = 99
	for index in 200:
		var rules := NumberMergeRules.new(15_485_863 * index + 2_654_435_769)
		while not rules.is_over:
			var awake := NumberMergeRules.awake_in(rules.cells)
			var start := rules.tick
			move(rules, awake[picker.randi_range(0, awake.size() - 1)])
			if rules.tick - start > 121:
				fail_test("seed %d: a move of %d ticks" % [index, rules.tick - start])
				return
			var empty := rules.cells.count(0)
			var arrivals := 0
			for cell in 25:
				assert_true(rules.cells[cell] <= 6, "no number above 6")
				if rules.arrivals[cell] != 0:
					arrivals += 1
					if rules.cells[cell] != 0:
						fail_test("seed %d: arrival on a number" % index)
						return
			var level := NumberMergeTuning.level(rules.moves)
			if arrivals != mini(NumberMergeTuning.arrivals(level), empty):
				fail_test("seed %d: %d arrivals, %d empty" % [index, arrivals, empty])
				return
			var stuck := NumberMergeRules.awake_in(rules.cells).is_empty() and empty == 0
			if rules.is_over != stuck:
				fail_test("seed %d: over %s, stuck %s" % [index, rules.is_over, stuck])
				return
	assert_true(true)


# NM-13
func test_nm13_cell_at() -> void:
	for cell in 25:
		var x := NumberMergeTuning.X0 + (cell % 5) * NumberMergeTuning.PITCH
		var y := NumberMergeTuning.Y0 + (cell / 5) * NumberMergeTuning.PITCH
		var side := NumberMergeTuning.CELL_SIDE
		var inside: Array[Vector2i] = [
			Vector2i(x + 56, y + 56),
			Vector2i(x, y),
			Vector2i(x + side - 1, y),
			Vector2i(x, y + side - 1),
			Vector2i(x + side - 1, y + side - 1),
		]
		for at in inside:
			assert_eq(NumberMergeRules.cell_at(at.x, at.y), cell, "cell %d at %s" % [cell, at])
		var outside: Array[Vector2i] = [
			Vector2i(x - 1, y + 56),
			Vector2i(x + side, y + 56),
			Vector2i(x + 56, y - 1),
			Vector2i(x + 56, y + side),
		]
		for at in outside:
			assert_ne(NumberMergeRules.cell_at(at.x, at.y), cell, "outside %d at %s" % [cell, at])


# NM-14
func test_nm14_details() -> void:
	var rules := NumberMergeRules.new(SEEDS[0])
	rules.sevens = 9
	rules.moves = 52
	rules.longest_chain = 4
	var values: Array[String] = []
	for detail in rules.details():
		values.append(detail.value)
	assert_eq(values, ["9", "52", "4"] as Array[String])


# TC-RUL-04
func test_rul04_score_at_the_maximum() -> void:
	var rules := with_board(["1 . . 1 ."])
	rules.score = 9_999_990
	move(rules, 0)
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)
