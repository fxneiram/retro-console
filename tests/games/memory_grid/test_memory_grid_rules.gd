extends GutTest
## Rules of Memory Grid (docs/games/memory-grid.md#test-scenarios): MG-01 to MG-14,
## TC-RUL-04 and TC-RUL-05. S(n) is the step made when tick = n.

const SEEDS: Array[int] = [2_654_435_769, 3_735_928_559, 1_103_515_245, 4_021_336_570]


static func centre(level: int, card: int) -> Vector2i:
	var shape := MemoryGridTuning.board(level)
	var side := shape[MemoryGridTuning.SIDE]
	var pitch := side + MemoryGridTuning.GAP
	return Vector2i(
		shape[MemoryGridTuning.X0] + (card % shape[MemoryGridTuning.COLUMNS]) * pitch + side / 2,
		shape[MemoryGridTuning.Y0] + (card / shape[MemoryGridTuning.COLUMNS]) * pitch + side / 2
	)


static func press(rules: MemoryGridRules, cards: Array[int]) -> PackedInt32Array:
	var actions := PackedInt32Array()
	for card in cards:
		var at := centre(rules.level, card)
		actions.append(GameTouch.encode(GameTouch.Kind.PRESS, at.x, at.y))
	return actions


static func until(rules: MemoryGridRules, tick: int) -> void:
	while rules.tick < tick and not rules.is_over:
		rules.step(PackedInt32Array())


## A card and its partner, and two cards with other symbols, all different.
static func roles(rules: MemoryGridRules) -> Dictionary:
	var a := 0
	var partner := -1
	var others: Array[int] = []
	for card in range(1, rules.cards.size()):
		if rules.cards[card] == rules.cards[a]:
			partner = card
	var used: Array[int] = [rules.cards[a]]
	for card in rules.cards.size():
		if not used.has(rules.cards[card]):
			used.append(rules.cards[card])
			others.append(card)
	return {"a": a, "a2": partner, "c": others[0], "d": others[1], "e": others[2]}


## The cards ordered pair by pair: first card, its partner, next card, ...
static func pair_order(rules: MemoryGridRules) -> Array[int]:
	var order: Array[int] = []
	for card in rules.cards.size():
		if order.has(card):
			continue
		order.append(card)
		for other in range(card + 1, rules.cards.size()):
			if rules.cards[other] == rules.cards[card]:
				order.append(other)
				break
	return order


func _check_board(rules: MemoryGridRules, label: String) -> void:
	var n := MemoryGridTuning.pairs(rules.level)
	assert_eq(rules.cards.size(), 2 * n, label)
	var counts := {}
	for symbol in rules.cards:
		counts[symbol] = counts.get(symbol, 0) + 1
	assert_eq(counts.size(), n, "%s: symbols" % label)
	for symbol: int in counts:
		assert_eq(counts[symbol], 2, "%s: symbol %d twice" % [label, symbol])
	var families := {}
	for symbol: int in counts:
		families[symbol / 2] = families.get(symbol / 2, 0) + 1
	var both := 0
	for family: int in families:
		if families[family] == 2:
			both += 1
	assert_eq(both, MemoryGridTuning.twins(rules.level), "%s: twins" % label)


# MG-01
func test_mg01_first_board() -> void:
	for index in 200:
		var rules := MemoryGridRules.new(7_919 * index + 2_654_435_769)
		_check_board(rules, "seed %d" % index)
		assert_eq(rules.tries, 10)
		assert_eq(rules.phase, MemoryGridRules.Phase.FIRST)


# MG-02
func test_mg02_match() -> void:
	var rules := MemoryGridRules.new(SEEDS[0])
	var r := roles(rules)
	rules.step(press(rules, [r["a"]]))
	rules.step(press(rules, [r["a2"]]))
	assert_eq(rules.score, 100)
	assert_eq(rules.streak, 1)
	assert_eq(rules.card_states[r["a"]], MemoryGridRules.CardState.FOUND)
	assert_eq(rules.card_states[r["a2"]], MemoryGridRules.CardState.FOUND)
	assert_eq(rules.tries, 10)
	assert_eq(rules.phase, MemoryGridRules.Phase.FIRST)


func _missed(run_seed: int) -> MemoryGridRules:
	var rules := MemoryGridRules.new(run_seed)
	var r := roles(rules)
	rules.step(press(rules, [r["a"]]))
	until(rules, 10)
	rules.step(press(rules, [r["c"]]))
	return rules


# MG-03
func test_mg03_miss() -> void:
	var rules := _missed(SEEDS[1])
	var r := roles(rules)
	assert_eq(rules.tries, 9)
	assert_eq(rules.streak, 0)
	until(rules, 100)
	assert_eq(rules.card_states[r["a"]], MemoryGridRules.CardState.OPEN)
	assert_eq(rules.card_states[r["c"]], MemoryGridRules.CardState.OPEN)
	rules.step(PackedInt32Array())
	assert_eq(rules.card_states[r["a"]], MemoryGridRules.CardState.CLOSED)
	assert_eq(rules.card_states[r["c"]], MemoryGridRules.CardState.CLOSED)


# MG-04
func test_mg04_third_card() -> void:
	var rules := _missed(SEEDS[2])
	var r := roles(rules)
	until(rules, 29)
	rules.step(press(rules, [r["d"]]))
	assert_eq(rules.card_states[r["d"]], MemoryGridRules.CardState.CLOSED)
	var other := _missed(SEEDS[2])
	until(other, 30)
	other.step(press(other, [r["d"]]))
	assert_eq(other.card_states[r["a"]], MemoryGridRules.CardState.CLOSED)
	assert_eq(other.card_states[r["c"]], MemoryGridRules.CardState.CLOSED)
	assert_eq(other.card_states[r["d"]], MemoryGridRules.CardState.OPEN)
	assert_eq(other.phase, MemoryGridRules.Phase.SECOND)


# MG-05
func test_mg05_press_on_a_missed_card() -> void:
	var rules := _missed(SEEDS[3])
	var r := roles(rules)
	until(rules, 30)
	rules.step(press(rules, [r["a"]]))
	assert_eq(rules.card_states[r["a"]], MemoryGridRules.CardState.OPEN)
	assert_eq(rules.card_states[r["c"]], MemoryGridRules.CardState.OPEN)
	assert_eq(rules.phase, MemoryGridRules.Phase.COMPARE)


func _completed(run_seed: int) -> MemoryGridRules:
	var rules := MemoryGridRules.new(run_seed)
	for card in pair_order(rules):
		rules.step(press(rules, [card]))
	return rules


# MG-06
func test_mg06_board_complete() -> void:
	for run_seed in SEEDS:
		var rules := _completed(run_seed)
		assert_eq(rules.tick, 12)
		assert_eq(rules.score, 1450)
		assert_eq(rules.phase, MemoryGridRules.Phase.BREAK)


# MG-07
func test_mg07_next_board() -> void:
	var rules := _completed(SEEDS[0])
	var old := rules.cards.duplicate()
	until(rules, 71)
	assert_eq(rules.cards, old)
	assert_eq(rules.level, 0)
	rules.step(PackedInt32Array())
	assert_eq(rules.level, 1)
	assert_eq(rules.cards.size(), 16)
	assert_eq(rules.tries, 12)
	assert_eq(rules.streak, 6)
	assert_eq(
		rules.events, PackedInt32Array([MemoryGridRules.Event.DEALT * MemoryGridRules.EVENT_BASE])
	)


# MG-08
func test_mg08_ten_misses() -> void:
	var rules := MemoryGridRules.new(SEEDS[1])
	var r := roles(rules)
	var first_pair: Array[int] = [r["a"], r["c"]]
	var second_pair: Array[int] = [r["d"], r["e"]]
	var turn := 0
	while not rules.is_over:
		if rules.tick % 20 == 0:
			rules.step(press(rules, first_pair if turn % 2 == 0 else second_pair))
			turn += 1
		else:
			rules.step(PackedInt32Array())
	assert_eq(rules.tick, 180)
	assert_eq(rules.score, 0)
	assert_eq(rules.tries, 0)
	var snapshot := rules.snapshot()
	rules.step(press(rules, [r["a2"]]))
	assert_eq(rules.snapshot(), snapshot)


# MG-09, TC-RUL-05
func test_mg09_difficulty_table() -> void:
	var tries := {0: 10, 4: 16, 5: 15, 9: 11, 10: 10, 1010: 10}
	for level: int in tries:
		assert_eq(MemoryGridTuning.tries(level), tries[level], "tries at %d" % level)
	var show := {0: 90, 4: 50, 5: 40, 1005: 40}
	for level: int in show:
		assert_eq(MemoryGridTuning.show_ticks(level), show[level], "view at %d" % level)
	var twins := {2: 0, 3: 2, 5: 6, 6: 7, 1006: 7}
	for level: int in twins:
		assert_eq(MemoryGridTuning.twins(level), twins[level], "twins at %d" % level)
	var pairs := {0: 6, 1: 8, 2: 10, 3: 12, 4: 15, 1004: 15}
	for level: int in pairs:
		assert_eq(MemoryGridTuning.pairs(level), pairs[level], "pairs at %d" % level)


# MG-10
func test_mg10_deals_of_every_level() -> void:
	for index in 200:
		var rules := MemoryGridRules.new(104_729 * index + 1_103_515_245)
		for level in 13:
			if level > 0:
				rules.level = level
				rules._deal()
			_check_board(rules, "seed %d level %d" % [index, level])


# MG-11
func test_mg11_card_at() -> void:
	var rules := MemoryGridRules.new(SEEDS[0])
	for level in 5:
		rules.level = level
		var shape := MemoryGridTuning.board(level)
		var side := shape[MemoryGridTuning.SIDE]
		var pitch := side + MemoryGridTuning.GAP
		for card in shape[MemoryGridTuning.COLUMNS] * shape[MemoryGridTuning.ROWS]:
			var x := shape[MemoryGridTuning.X0] + (card % shape[MemoryGridTuning.COLUMNS]) * pitch
			var y := shape[MemoryGridTuning.Y0] + (card / shape[MemoryGridTuning.COLUMNS]) * pitch
			var inside: Array[Vector2i] = [
				Vector2i(x + side / 2, y + side / 2),
				Vector2i(x, y),
				Vector2i(x + side - 1, y),
				Vector2i(x, y + side - 1),
				Vector2i(x + side - 1, y + side - 1),
			]
			for at in inside:
				assert_eq(
					rules.card_at(at.x, at.y), card, "level %d card %d at %s" % [level, card, at]
				)
			var outside: Array[Vector2i] = [
				Vector2i(x - 1, y + side / 2),
				Vector2i(x + side, y + side / 2),
				Vector2i(x + side / 2, y - 1),
				Vector2i(x + side / 2, y + side),
			]
			for at in outside:
				assert_eq(
					rules.card_at(at.x, at.y), -1, "level %d outside %d at %s" % [level, card, at]
				)


# MG-12
func test_mg12_twins_are_different() -> void:
	var rules := MemoryGridRules.new(SEEDS[2])
	rules.level = 3
	rules._deal()
	var plain := rules.cards.find(rules.cards[0] - rules.cards[0] % 2)
	var holed := rules.cards.find(rules.cards[0] - rules.cards[0] % 2 + 1)
	if plain < 0 or holed < 0:
		for card in rules.cards.size():
			var symbol := rules.cards[card]
			if symbol % 2 == 0 and rules.cards.has(symbol + 1):
				plain = card
				holed = rules.cards.find(symbol + 1)
				break
	rules.step(press(rules, [plain, holed]))
	assert_eq(rules.tries, MemoryGridTuning.tries(3) - 1)
	assert_eq(rules.phase, MemoryGridRules.Phase.COMPARE)


# MG-13
func test_mg13_whole_board_in_one_step() -> void:
	var rules := MemoryGridRules.new(SEEDS[3])
	rules.step(press(rules, pair_order(rules)))
	assert_eq(rules.score, 1450)
	assert_eq(rules.phase, MemoryGridRules.Phase.BREAK)


# MG-14
func test_mg14_details() -> void:
	var rules := MemoryGridRules.new(SEEDS[0])
	rules.matches = 3
	rules.turns = 7
	rules.best_streak = 2
	var values: Array[String] = []
	var keys: Array[StringName] = []
	for detail in rules.details():
		keys.append(detail.label_key)
		values.append(detail.value)
	assert_eq(values, ["0", "43 %", "2"] as Array[String])
	assert_eq(
		keys,
		(
			[&"MEMORY_GRID_BOARDS", &"MEMORY_GRID_ACCURACY", &"MEMORY_GRID_BEST_STREAK"]
			as Array[StringName]
		)
	)


# TC-RUL-04
func test_rul04_score_at_the_maximum() -> void:
	var rules := MemoryGridRules.new(SEEDS[0])
	rules.score = 9_999_990
	var r := roles(rules)
	rules.step(press(rules, [r["a"], r["a2"]]))
	assert_eq(rules.score, GameResult.MAX_SCORE)
	assert_false(rules.is_over)


# Edge cases: presses during BREAK, and in the step that deals, do nothing.
func test_presses_during_break_are_dropped() -> void:
	var rules := _completed(SEEDS[1])
	rules.step(press(rules, [0, 1]))
	assert_eq(rules.phase, MemoryGridRules.Phase.BREAK)
	until(rules, 71)
	rules.step(press(rules, [0]))
	assert_eq(rules.level, 1)
	assert_eq(rules.card_states.count(MemoryGridRules.CardState.CLOSED), 16)
