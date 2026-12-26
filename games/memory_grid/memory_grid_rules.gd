class_name MemoryGridRules
extends RefCounted
## The rules of Memory Grid (docs/games/memory-grid.md#rules). Integers only and one
## generator, so the same seed and actions give the same run (common rules).

enum Phase { FIRST, SECOND, COMPARE, BREAK, OVER }
enum CardState { CLOSED, OPEN, FOUND }
enum Event { OPENED, MATCH, MISS, DEALT }

## Encoding of an event: kind × EVENT_BASE + card.
const EVENT_BASE := 32
const PRESS := 1

var tick := 0
var since := 0
var phase := Phase.FIRST
var level := 0
var tries := 0
var score := 0
var streak := 0
var best_streak := 0
var turns := 0
var matches := 0
var cards := PackedInt32Array()
var card_states := PackedInt32Array()
var first := -1
var second := -1
var is_over := false
## What happened in the last step, kind × 32 + card; emptied at the start of each step.
var events := PackedInt32Array()

var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	_deal()


## Exactly one tick (docs/games/memory-grid.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	for action in actions:
		if action >> 22 == PRESS:
			_press(card_at((action >> 11) & 2047, action & 2047))
		if is_over:
			return
	if phase == Phase.COMPARE and tick - since >= MemoryGridTuning.show_ticks(level):
		_close_pair()
		phase = Phase.FIRST
	elif phase == Phase.BREAK and tick - since >= MemoryGridTuning.BREAK_TICKS:
		level += 1
		_deal()
		events.append(Event.DEALT * EVENT_BASE)
	tick += 1


func snapshot() -> Dictionary:
	return {
		"tick": tick,
		"since": since,
		"phase": phase,
		"level": level,
		"tries": tries,
		"score": score,
		"streak": streak,
		"best_streak": best_streak,
		"turns": turns,
		"matches": matches,
		"cards": cards.duplicate(),
		"card_states": card_states.duplicate(),
		"first": first,
		"second": second,
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## The card under a position in whole units, or -1 for a gap or the edge.
func card_at(x: int, y: int) -> int:
	var shape := MemoryGridTuning.board(level)
	var column := _index(
		x - shape[MemoryGridTuning.X0],
		shape[MemoryGridTuning.SIDE],
		shape[MemoryGridTuning.COLUMNS]
	)
	var row := _index(
		y - shape[MemoryGridTuning.Y0], shape[MemoryGridTuning.SIDE], shape[MemoryGridTuning.ROWS]
	)
	if column < 0 or row < 0:
		return -1
	return row * shape[MemoryGridTuning.COLUMNS] + column


## The details of the result, in order (docs/games/memory-grid.md#score).
func details() -> Array[ResultDetail]:
	var result: Array[ResultDetail] = []
	result.append(ResultDetail.new(&"MEMORY_GRID_BOARDS", str(level)))
	if turns > 0:
		var accuracy := (200 * matches + turns) / (2 * turns)
		result.append(ResultDetail.new(&"MEMORY_GRID_ACCURACY", "%d %%" % accuracy))
	result.append(ResultDetail.new(&"MEMORY_GRID_BEST_STREAK", str(best_streak)))
	return result


static func _index(offset: int, side: int, count: int) -> int:
	if offset < 0:
		return -1
	var pitch := side + MemoryGridTuning.GAP
	var index := offset / pitch
	if index >= count or offset % pitch >= side:
		return -1
	return index


func _press(card: int) -> void:
	if card < 0 or card_states[card] != CardState.CLOSED:
		return
	match phase:
		Phase.FIRST:
			_open_first(card)
		Phase.SECOND:
			_open_second(card)
		Phase.COMPARE:
			if tick - since >= MemoryGridTuning.MIN_SHOW:
				_close_pair()
				_open_first(card)


func _open_first(card: int) -> void:
	first = card
	second = -1
	card_states[card] = CardState.OPEN
	phase = Phase.SECOND
	events.append(Event.OPENED * EVENT_BASE + card)


func _open_second(card: int) -> void:
	second = card
	card_states[card] = CardState.OPEN
	turns += 1
	if cards[card] == cards[first]:
		_match()
	else:
		_miss()


func _match() -> void:
	matches += 1
	streak += 1
	best_streak = maxi(best_streak, streak)
	_add(MemoryGridTuning.points(streak))
	card_states[first] = CardState.FOUND
	card_states[second] = CardState.FOUND
	events.append(Event.MATCH * EVENT_BASE + first)
	events.append(Event.MATCH * EVENT_BASE + second)
	if card_states.count(CardState.CLOSED) == 0:
		_add(MemoryGridTuning.BONUS_PER_TRY * tries)
		phase = Phase.BREAK
		since = tick
	else:
		phase = Phase.FIRST
	first = -1
	second = -1


func _miss() -> void:
	tries -= 1
	streak = 0
	events.append(Event.MISS * EVENT_BASE + first)
	events.append(Event.MISS * EVENT_BASE + second)
	if tries <= 0:
		phase = Phase.OVER
		is_over = true
		return
	phase = Phase.COMPARE
	since = tick


func _close_pair() -> void:
	card_states[first] = CardState.CLOSED
	card_states[second] = CardState.CLOSED
	first = -1
	second = -1


func _add(points: int) -> void:
	score = mini(score + points, GameResult.MAX_SCORE)


## Three groups of draws, only here (docs/games/memory-grid.md#random-generation).
func _deal() -> void:
	var count := MemoryGridTuning.pairs(level)
	var twin_count := MemoryGridTuning.twins(level)
	var families := PackedInt32Array()
	for family in MemoryGridTuning.FAMILIES:
		families.append(family)
	_shuffle(families)
	var symbols := PackedInt32Array()
	for index in count - twin_count:
		var family := families[index]
		if index < twin_count:
			symbols.append(2 * family)
			symbols.append(2 * family + 1)
		else:
			symbols.append(2 * family + _rng.randi_range(0, 1))
	cards = PackedInt32Array()
	for symbol in symbols:
		cards.append(symbol)
		cards.append(symbol)
	_shuffle(cards)
	card_states = PackedInt32Array()
	card_states.resize(cards.size())
	card_states.fill(CardState.CLOSED)
	tries = MemoryGridTuning.tries(level)
	phase = Phase.FIRST
	first = -1
	second = -1


func _shuffle(items: PackedInt32Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var kept := items[i]
		items[i] = items[j]
		items[j] = kept
