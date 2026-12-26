class_name NumberMergeRules
extends RefCounted
## The rules of Number Merge (docs/games/number-merge.md#rules). Integers only and one
## generator, so the same seed and actions give the same run (common rules).

enum Phase { READY, PULL, OVER }
enum Event { MERGE, SEVEN }

## Encoding of an event: kind × EVENT_BASE + cell.
const EVENT_BASE := 32
const PRESS := 1
## Directions in the order up, right, down, left.
const STEP_X: Array[int] = [0, 1, 0, -1]
const STEP_Y: Array[int] = [-1, 0, 1, 0]

var tick := 0
var since := 0
var phase := Phase.READY
var cells := PackedInt32Array()
var arrivals := PackedInt32Array()
var target := -1
var wave := 0
var pulled := PackedInt32Array()
var score := 0
var moves := 0
var sevens := 0
var longest_chain := 0
var is_over := false
## What happened in the last step, kind × 32 + cell; emptied at the start of each step.
var events := PackedInt32Array()

var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	cells.resize(NumberMergeTuning.CELLS)
	arrivals.resize(NumberMergeTuning.CELLS)
	var order := PackedInt32Array()
	for cell in NumberMergeTuning.CELLS:
		order.append(cell)
	_shuffle(order)
	for index in NumberMergeTuning.FIRST_NUMBERS:
		cells[order[index]] = _rng.randi_range(1, NumberMergeTuning.highest_arrival(0))
	_draw_arrivals()
	_settle()


## Exactly one tick (docs/games/number-merge.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	for action in actions:
		if action >> 22 == PRESS:
			_press(cell_at((action >> 11) & 2047, action & 2047))
	if phase == Phase.PULL and tick - since >= NumberMergeTuning.PULL_TICKS:
		_merge()
	tick += 1


func snapshot() -> Dictionary:
	return {
		"tick": tick,
		"since": since,
		"phase": phase,
		"cells": cells.duplicate(),
		"arrivals": arrivals.duplicate(),
		"target": target,
		"wave": wave,
		"pulled": pulled.duplicate(),
		"score": score,
		"moves": moves,
		"sevens": sevens,
		"longest_chain": longest_chain,
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## The cell under a position in whole units, or -1.
static func cell_at(x: int, y: int) -> int:
	var dx := x - NumberMergeTuning.X0
	var dy := y - NumberMergeTuning.Y0
	if dx < 0 or dy < 0:
		return -1
	var column := dx / NumberMergeTuning.PITCH
	var row := dy / NumberMergeTuning.PITCH
	if column >= NumberMergeTuning.SIZE or row >= NumberMergeTuning.SIZE:
		return -1
	if dx % NumberMergeTuning.PITCH >= NumberMergeTuning.CELL_SIDE:
		return -1
	if dy % NumberMergeTuning.PITCH >= NumberMergeTuning.CELL_SIDE:
		return -1
	return row * NumberMergeTuning.SIZE + column


## The equal numbers that the number in [param cell] sees, up, right, down, left.
static func seen_in(board: PackedInt32Array, cell: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var value := board[cell]
	if value == 0:
		return found
	var size := NumberMergeTuning.SIZE
	for direction in 4:
		var x := cell % size + STEP_X[direction]
		var y := cell / size + STEP_Y[direction]
		while x >= 0 and y >= 0 and x < size and y < size:
			var other := board[y * size + x]
			if other != 0:
				if other == value:
					found.append(y * size + x)
				break
			x += STEP_X[direction]
			y += STEP_Y[direction]
	return found


## The cells of every awake number, in rising order.
static func awake_in(board: PackedInt32Array) -> PackedInt32Array:
	var found := PackedInt32Array()
	for cell in board.size():
		if not seen_in(board, cell).is_empty():
			found.append(cell)
	return found


func seen_from(cell: int) -> PackedInt32Array:
	return seen_in(cells, cell)


## The details of the result, in order (docs/games/number-merge.md#score).
func details() -> Array[ResultDetail]:
	return [
		ResultDetail.new(&"NUMBER_MERGE_SEVENS", str(sevens)),
		ResultDetail.new(&"NUMBER_MERGE_MOVES", str(moves)),
		ResultDetail.new(&"NUMBER_MERGE_CHAIN", str(longest_chain)),
	]


func _press(cell: int) -> void:
	if phase != Phase.READY or cell < 0:
		return
	var seen := seen_from(cell)
	if seen.is_empty():
		return
	target = cell
	pulled = seen
	wave = 1
	moves += 1
	since = tick
	phase = Phase.PULL


func _merge() -> void:
	var value := cells[target] + pulled.size()
	score = mini(score + NumberMergeTuning.points(value, pulled.size(), wave), GameResult.MAX_SCORE)
	for cell in pulled:
		cells[cell] = 0
	if value >= NumberMergeTuning.SEVEN:
		cells[target] = 0
		sevens += 1
		events.append(Event.SEVEN * EVENT_BASE + target)
		_end_move()
		return
	cells[target] = value
	events.append(Event.MERGE * EVENT_BASE + target)
	var seen := seen_from(target)
	if seen.is_empty():
		_end_move()
		return
	pulled = seen
	wave += 1
	since = tick


func _end_move() -> void:
	longest_chain = maxi(longest_chain, wave)
	target = -1
	wave = 0
	pulled = PackedInt32Array()
	_grow()
	_settle()


## Steps 6 and 7 of a move: grow while nothing is awake and a cell is empty; then
## READY or OVER.
func _settle() -> void:
	while awake_in(cells).is_empty() and cells.has(0):
		_grow()
	if awake_in(cells).is_empty():
		phase = Phase.OVER
		is_over = true
	else:
		phase = Phase.READY


## Every arrival becomes a number; new arrivals are drawn.
func _grow() -> void:
	for cell in NumberMergeTuning.CELLS:
		if arrivals[cell] != 0:
			cells[cell] = arrivals[cell]
			arrivals[cell] = 0
	_draw_arrivals()


func _draw_arrivals() -> void:
	var empty := PackedInt32Array()
	for cell in NumberMergeTuning.CELLS:
		if cells[cell] == 0:
			empty.append(cell)
	if empty.is_empty():
		return
	_shuffle(empty)
	var level_now := NumberMergeTuning.level(moves)
	var count := mini(NumberMergeTuning.arrivals(level_now), empty.size())
	for index in count:
		arrivals[empty[index]] = _rng.randi_range(1, NumberMergeTuning.highest_arrival(level_now))


func _shuffle(items: PackedInt32Array) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var kept := items[i]
		items[i] = items[j]
		items[j] = kept
