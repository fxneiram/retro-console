extends GutTest
## Rules of Double Slide (docs/games/double-slide.md#test-scenarios): DS-01 to DS-13,
## TC-RUL-04 and the edge cases.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]
## DS-01 asks for 200 seeds; the suite runs fewer, and the pull request of #93 records
## the run with all 200.
const NEW_SEEDS := 40


static func swipe(direction: int) -> PackedInt32Array:
	return PackedInt32Array([GameTouch.encode(GameTouch.Kind.SWIPE, direction, 0)])


## Levels from rows of values, top to bottom; "." is empty.
static func board(rows: Array[String]) -> PackedInt32Array:
	var found := PackedInt32Array()
	for row in rows:
		for text in row.split(" ", false):
			found.append(0 if text == "." else int(log(float(text)) / log(2.0) + 0.5))
	return found


## Rules with [param rows] as the board.
func with_board(rows: Array[String]) -> DoubleSlideRules:
	var rules := DoubleSlideRules.new(SEEDS[0])
	rules.cells = board(rows)
	rules.best = 0
	for level in rules.cells:
		rules.best = maxi(rules.best, level)
	return rules


## The levels of row 0 or of the given cells.
static func levels(rules: DoubleSlideRules, places: Array[int]) -> Array[int]:
	var found: Array[int] = []
	for place in places:
		found.append(rules.cells[place])
	return found


## The number of tiles outside [param places].
static func others(rules: DoubleSlideRules, places: Array[int]) -> int:
	var count := 0
	for place in DoubleSlideTuning.CELLS:
		if not places.has(place) and rules.cells[place] != 0:
			count += 1
	return count


# DS-01
func test_ds01_new_rules() -> void:
	for index in NEW_SEEDS:
		var rules := DoubleSlideRules.new(7_919 * index + 104_729)
		var tiles := 0
		for level in rules.cells:
			if level != 0:
				tiles += 1
				assert_true(level == 1 or level == 2)
		assert_eq(tiles, 2)
		assert_eq(rules.moves, 0)
		assert_eq(rules.score, 0)


# DS-02
func test_ds02_two_apart() -> void:
	var rules := with_board(["2 . . 2", ". . . .", ". . . .", ". . . ."])
	rules.step(swipe(GameTouch.Direction.LEFT))
	assert_eq(rules.cells[0], 2)
	assert_eq(rules.score, 4)
	assert_eq(rules.moves, 1)
	assert_ne(rules.new_cell, 0)
	assert_eq(others(rules, [0]), 1)
	assert_true(rules.events.has(DoubleSlideRules.Event.MERGE))


# DS-03
func test_ds03_four_equal() -> void:
	var rules := with_board(["2 2 2 2", ". . . .", ". . . .", ". . . ."])
	rules.step(swipe(GameTouch.Direction.LEFT))
	assert_eq(levels(rules, [0, 1]), [2, 2] as Array[int])
	assert_eq(rules.score, 8)


# DS-04
func test_ds04_one_merge_per_tile() -> void:
	var rules := with_board(["4 2 2 .", ". . . .", ". . . .", ". . . ."])
	rules.step(swipe(GameTouch.Direction.LEFT))
	assert_eq(levels(rules, [0, 1]), [2, 2] as Array[int])
	assert_eq(rules.score, 4)


# DS-05
func test_ds05_merge_starts_at_the_edge() -> void:
	var rules := with_board(["2 2 2 .", ". . . .", ". . . .", ". . . ."])
	rules.step(swipe(GameTouch.Direction.RIGHT))
	assert_eq(levels(rules, [2, 3]), [1, 2] as Array[int])


# DS-06
func test_ds06_a_column_down() -> void:
	var rules := with_board(["2 . . .", ". . . .", "2 . . .", "4 . . ."])
	rules.step(swipe(GameTouch.Direction.DOWN))
	assert_eq(levels(rules, [8, 12]), [2, 2] as Array[int])
	assert_eq(rules.score, 4)


# DS-07
func test_ds07_a_swipe_that_changes_nothing() -> void:
	var rules := with_board(["2 4 8 16", ". . . .", ". . . .", ". . . ."])
	var before := rules.snapshot()
	rules.step(swipe(GameTouch.Direction.LEFT))
	var after := rules.snapshot()
	assert_eq(after["cells"], before["cells"])
	assert_eq(after["moves"], 0)
	assert_eq(after["rng_state"], before["rng_state"])
	assert_eq(rules.events, PackedInt32Array())
	assert_eq(after["tick"], 1)


# DS-08
func test_ds08_over_when_stuck() -> void:
	# After the swipe only cell 0 is empty; a 2 or a 4 there meets an 8 and a 32.
	var rules := with_board(["8 16 64 .", "32 2 4 8", "2 4 8 16", "4 8 16 32"])
	rules.step(swipe(GameTouch.Direction.RIGHT))
	assert_eq(levels(rules, [1, 2, 3]), [3, 4, 6] as Array[int])
	assert_eq(rules.new_cell, 0)
	assert_true(rules.is_over)
	var tick := rules.tick
	rules.step(swipe(GameTouch.Direction.LEFT))
	assert_eq(rules.tick, tick)
	assert_eq(rules.moves, 1)


# DS-09
func test_ds09_full_board_with_a_pair() -> void:
	var rules := with_board(["2 4 2 4", "4 2 4 2", "2 4 2 4", "4 2 8 8"])
	assert_true(rules.can_move(GameTouch.Direction.LEFT))
	assert_true(rules.can_move(GameTouch.Direction.RIGHT))
	assert_false(rules.can_move(GameTouch.Direction.UP))
	assert_false(rules.can_move(GameTouch.Direction.DOWN))
	assert_false(rules.is_over)


# DS-10
func test_ds10_score_and_new_tiles_over_40_swipes() -> void:
	var rules := DoubleSlideRules.new(SEEDS[1])
	for i in 40:
		var direction := DoubleSlideDriverPlayer.choice(rules)
		var before_cells := rules.cells.duplicate()
		var before_score := rules.score
		rules.step(swipe(direction))
		var gain := 0
		var seen := {}
		for index in range(0, rules.paths.size(), 3):
			var to := rules.paths[index + 1]
			if rules.paths[index + 2] == 1 and not seen.has(to):
				seen[to] = true
				gain += DoubleSlideTuning.value(before_cells[rules.paths[index]] + 1)
		assert_eq(rules.score - before_score, gain)
		assert_eq(rules.before, before_cells)
		var replay := DoubleSlideRules.new(SEEDS[1])
		replay.cells = before_cells
		var without_new := rules.cells.duplicate()
		without_new[rules.new_cell] = 0
		assert_eq(replay.slid(direction), without_new, "the new tile was in an empty cell")


# DS-11
func test_ds11_reaching_128() -> void:
	var rules := with_board(["64 64 . .", ". . . .", ". . . .", ". . . ."])
	rules.step(swipe(GameTouch.Direction.LEFT))
	assert_true(rules.events.has(DoubleSlideRules.Event.MERGE))
	assert_true(rules.events.has(DoubleSlideRules.Event.GOOD))
	assert_eq(rules.best, 7)


# DS-12
func test_ds12_score_at_the_maximum() -> void:
	var rules := with_board(["8 8 . .", ". . . .", ". . . .", ". . . ."])
	rules.score = 9_999_990
	rules.step(swipe(GameTouch.Direction.LEFT))
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)


# DS-13
func test_ds13_details() -> void:
	var rules := DoubleSlideRules.new(SEEDS[0])
	rules.best = 9
	rules.moves = 231
	var values: Array[String] = []
	for detail in rules.details():
		values.append(detail.value)
	assert_eq(values, ["512", "231"] as Array[String])


# Edge cases of the specification.
func test_edge_cases_of_lines() -> void:
	var rules := with_board(["2 2 4 4", ". . . .", ". . . .", ". . . ."])
	rules.step(swipe(GameTouch.Direction.RIGHT))
	assert_eq(levels(rules, [2, 3]), [2, 3] as Array[int])
	rules = with_board(["2 . . .", "2 . . .", ". . . .", ". . . ."])
	var both := swipe(GameTouch.Direction.DOWN)
	both.append_array(swipe(GameTouch.Direction.UP))
	rules.step(both)
	assert_eq(rules.moves, 2)
	assert_eq(rules.cells[0], 2)


# The paths name every tile once, and merged pairs end in the same cell.
func test_paths() -> void:
	var rules := with_board(["2 2 4 .", ". . . .", ". . . .", ". . . ."])
	rules.step(swipe(GameTouch.Direction.LEFT))
	assert_eq(rules.paths, PackedInt32Array([0, 0, 1, 1, 0, 1, 2, 1, 0]))
