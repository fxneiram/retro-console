class_name MemoryGridTuning
extends RefCounted
## The values of Memory Grid (docs/games/memory-grid.md#difficulty). Integers only.

const MIN_SHOW := 20
const BREAK_TICKS := 60
const BONUS_PER_TRY := 50
## Recognizable symbols, all different; a board uses some of them once each as a pair.
const SYMBOLS := 24
const GAP := 16
const END_TICKS := 30

## Boards by level, the last for level 4 and later: columns, rows, card side, x0, y0,
## symbol cell (the symbol is 16 × 16 cells).
const BOARDS: Array[Array] = [
	[3, 4, 208, 8, 40, 10],
	[4, 4, 144, 24, 168, 5],
	[4, 5, 144, 24, 88, 5],
	[4, 6, 144, 24, 8, 5],
	[5, 6, 112, 24, 104, 5],
]
const COLUMNS := 0
const ROWS := 1
const SIDE := 2
const X0 := 3
const Y0 := 4
const SYMBOL_CELL := 5

const TRIES_BY_LEVEL: Array[int] = [10, 12, 13, 14, 16]
const TRIES_MIN := 10
const SHOW_START := 90
const SHOW_STEP := 10
const SHOW_MIN := 40

## Points of a match at the streak after it: 100 + 25 × min(streak − 1, 4).
const MATCH_BASE := 100
const MATCH_STEP := 25
const MATCH_STEPS_MAX := 4


static func board(level: int) -> PackedInt32Array:
	# A typed constant of packed arrays does not keep its values (observed in 4.7.2), so
	# the table is plain arrays, converted here.
	return PackedInt32Array(BOARDS[mini(level, BOARDS.size() - 1)])


static func pairs(level: int) -> int:
	var shape := board(level)
	return shape[COLUMNS] * shape[ROWS] / 2


static func tries(level: int) -> int:
	if level < TRIES_BY_LEVEL.size():
		return TRIES_BY_LEVEL[level]
	return maxi(TRIES_BY_LEVEL[TRIES_BY_LEVEL.size() - 1] - (level - 4), TRIES_MIN)


static func show_ticks(level: int) -> int:
	return maxi(SHOW_START - SHOW_STEP * level, SHOW_MIN)


static func points(streak: int) -> int:
	return MATCH_BASE + MATCH_STEP * mini(streak - 1, MATCH_STEPS_MAX)
