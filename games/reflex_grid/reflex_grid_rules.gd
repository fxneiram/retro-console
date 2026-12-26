class_name ReflexGridRules
extends RefCounted
## The rules of Reflex Grid (docs/games/reflex-grid.md#rules). Integers only and one
## generator, so the same seed and actions give the same run (common rules).

enum Kind { TARGET, DECOY }
enum Mark { HIT, EMPTY_TAP, LIFE_LOST }

## Fields of an item.
const CELL := 0
const KIND := 1
const BORN := 2
const LIFETIME := 3
## Encoding of an event: kind × MARK_BASE + cell.
const MARK_BASE := 32
const PRESS := 1

var tick := 0
var next_spawn := ReflexGridTuning.FIRST_SPAWN
var lives := ReflexGridTuning.LIVES
var score := 0
var streak := 0
var best_streak := 0
var hits := 0
var empty_taps := 0
var decoy_taps := 0
var expired := 0
var reaction_sum := 0
var items: Array[PackedInt32Array] = []
var locked_until := PackedInt32Array()
var is_over := false
## Marks of the last step, kind × 32 + cell; emptied at the start of each step.
var events := PackedInt32Array()
## True if the last step lost a life and the run continues.
var life_lost_now := false

var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	locked_until.resize(ReflexGridTuning.CELLS)


## Exactly one tick (docs/games/reflex-grid.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	life_lost_now = false
	for action in actions:
		if action >> 22 == PRESS:
			_press((action >> 11) & 2047, action & 2047)
		if is_over:
			return
	_expire()
	if is_over:
		return
	if tick == next_spawn:
		_spawn()
	tick += 1


func snapshot() -> Dictionary:
	var copied: Array[PackedInt32Array] = []
	for item in items:
		copied.append(item.duplicate())
	return {
		"tick": tick,
		"next_spawn": next_spawn,
		"lives": lives,
		"score": score,
		"streak": streak,
		"best_streak": best_streak,
		"hits": hits,
		"empty_taps": empty_taps,
		"decoy_taps": decoy_taps,
		"expired": expired,
		"reaction_sum": reaction_sum,
		"items": copied,
		"locked_until": locked_until.duplicate(),
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## The details of the result, in order (docs/games/reflex-grid.md#score).
func details() -> Array[ResultDetail]:
	var result: Array[ResultDetail] = []
	if hits > 0:
		var average := (2 * 1000 * reaction_sum + 60 * hits) / (120 * hits)
		result.append(ResultDetail.new(&"REFLEX_GRID_REACTION", "%d ms" % average))
	var presses := hits + empty_taps + decoy_taps
	if presses > 0:
		var accuracy := (200 * hits + presses) / (2 * presses)
		result.append(ResultDetail.new(&"REFLEX_GRID_ACCURACY", "%d %%" % accuracy))
	result.append(ResultDetail.new(&"REFLEX_GRID_BEST_STREAK", str(best_streak)))
	return result


## The cell of a position in whole units.
static func cell_at(x: int, y: int) -> int:
	return (
		(y / ReflexGridTuning.CELL_HEIGHT) * ReflexGridTuning.COLUMNS
		+ x / ReflexGridTuning.CELL_WIDTH
	)


## The index in [member items] of the item in [param cell], or -1.
func item_in(cell: int) -> int:
	for index in items.size():
		if items[index][CELL] == cell:
			return index
	return -1


func is_locked(cell: int) -> bool:
	return tick < locked_until[cell]


func _press(x: int, y: int) -> void:
	var cell := cell_at(x, y)
	var index := item_in(cell)
	if index < 0:
		if not is_locked(cell):
			_empty_tap(cell)
		return
	var item := items[index]
	if item[KIND] == Kind.DECOY:
		decoy_taps += 1
		_lose_life(cell)
		return
	var reaction := tick - item[BORN]
	_remove(index)
	hits += 1
	reaction_sum += reaction
	streak += 1
	best_streak = maxi(best_streak, streak)
	score = mini(score + ReflexGridTuning.points(reaction, streak), GameResult.MAX_SCORE)
	events.append(Mark.HIT * MARK_BASE + cell)


func _empty_tap(cell: int) -> void:
	empty_taps += 1
	streak = 0
	score = maxi(score - ReflexGridTuning.EMPTY_TAP_COST, 0)
	events.append(Mark.EMPTY_TAP * MARK_BASE + cell)


func _expire() -> void:
	var index := 0
	while index < items.size():
		var item := items[index]
		if tick - item[BORN] < item[LIFETIME]:
			index += 1
			continue
		if item[KIND] == Kind.TARGET:
			expired += 1
			_lose_life(item[CELL])
			return
		_remove(index)


## Life lost: every item leaves and its cell is locked; the next item comes later.
func _lose_life(cell: int) -> void:
	lives -= 1
	streak = 0
	events.append(Mark.LIFE_LOST * MARK_BASE + cell)
	while not items.is_empty():
		_remove(0)
	if lives <= 0:
		is_over = true
		return
	life_lost_now = true
	next_spawn = tick + ReflexGridTuning.BREAK_AFTER_LOSS


func _remove(index: int) -> void:
	locked_until[items[index][CELL]] = tick + ReflexGridTuning.LOCK
	items.remove_at(index)


## Two draws, kind then cell (docs/games/reflex-grid.md#random-generation).
func _spawn() -> void:
	var level_now := ReflexGridTuning.level(tick)
	next_spawn = tick + ReflexGridTuning.spawn_interval(level_now)
	var kind := Kind.TARGET
	if _rng.randi_range(1, 100) <= ReflexGridTuning.decoy_percent(level_now):
		kind = Kind.DECOY
	var options := permitted_cells()
	if options.is_empty():
		options = empty_cells()
	if options.is_empty():
		return
	var cell := options[_rng.randi_range(0, options.size() - 1)]
	items.append(PackedInt32Array([cell, kind, tick, ReflexGridTuning.item_lifetime(level_now)]))


func empty_cells() -> PackedInt32Array:
	var result := PackedInt32Array()
	for cell in ReflexGridTuning.CELLS:
		if item_in(cell) < 0 and not is_locked(cell):
			result.append(cell)
	return result


## EMPTY cells that do not touch a present item, not even at a corner.
func permitted_cells() -> PackedInt32Array:
	var result := PackedInt32Array()
	for cell in empty_cells():
		var free := true
		for item in items:
			if _touch(cell, item[CELL]):
				free = false
				break
		if free:
			result.append(cell)
	return result


static func _touch(a: int, b: int) -> bool:
	var columns := ReflexGridTuning.COLUMNS
	return absi(a % columns - b % columns) <= 1 and absi(a / columns - b / columns) <= 1
