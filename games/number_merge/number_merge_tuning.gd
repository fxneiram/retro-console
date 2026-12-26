class_name NumberMergeTuning
extends RefCounted
## The values of Number Merge (docs/games/number-merge.md#difficulty). Integers only.

const SIZE := 5
const CELLS := 25
const FIRST_NUMBERS := 8
const PULL_TICKS := 20
const SEVEN := 7
const SEVEN_BONUS := 200
const MOVES_PER_LEVEL := 10
const END_TICKS := 30

## Cells: side 112 u, gap 16 u, the first at (24, 168) of the playfield.
const CELL_SIDE := 112
const PITCH := 128
const X0 := 24
const Y0 := 168


static func level(moves: int) -> int:
	return moves / MOVES_PER_LEVEL


static func highest_arrival(level_now: int) -> int:
	return mini(2 + level_now, 6)


static func arrivals(level_now: int) -> int:
	if level_now < 5:
		return 3
	if level_now < 8:
		return 4
	return 5


## Points of a wave that raises a number to [param value] with [param pulled] numbers.
static func points(value: int, pulled: int, wave: int) -> int:
	var bonus := SEVEN_BONUS if value >= SEVEN else 0
	return 10 * value * pulled * wave + bonus
