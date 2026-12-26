class_name NeonDodgeTuning
extends RefCounted
## The values of Neon Dodge (docs/games/neon-dodge.md#difficulty). Integers only;
## positions in subunits of the playfield (1 u = 60), speeds in u/s = subunits per step.

const SUB := 60
const LIVES := 3
const FIRST_WAVE := 60
const BREAK_AFTER_LOSS := 60
const BOTTOM_EXTRA := 30
const LEG := 120
const REST := 60
const DISC_TICKS := 180
const PLAN_AHEAD := 600
const LEVEL_TICKS := 600
const END_TICKS := 30

## Arena from x = 48 to 624 u and y = 48 to 912 u; lanes of 48 u.
const ARENA_LEFT := 48 * SUB
const ARENA_TOP := 48 * SUB
const ARENA_WIDTH := 576 * SUB
const ARENA_HEIGHT := 864 * SUB
const LANE := 48 * SUB
const COLUMNS := 12
const ROWS := 18
const SHARD := 40 * SUB
const SHARD_INSET := 4 * SUB

## Player: core of 24 u, start (336, 480), centre limits, steps of at most 30 u.
const CORE_HALF := 12 * SUB
const START_X := 336 * SUB
const START_Y := 480 * SUB
const MIN_X := 76 * SUB
const MAX_X := 596 * SUB
const MIN_Y := 76 * SUB
const MAX_Y := 884 * SUB
const MAX_STEP := 30 * SUB

## The guide's square is 72 u; a disc's area 48 u; stop 0 is column 6, row 9.
const GUIDE_HALF := 36 * SUB
const DISC_HALF := 24 * SUB
const FIRST_STOP_COLUMN := 6
const FIRST_STOP_ROW := 9
const STOP_REACH := 4
const STOP_MIN_STEP := 2

enum Side { TOP, RIGHT, BOTTOM, LEFT }
enum Pattern { SINGLE, AIMED, PAIR, BLOCK, COMB, WALL }
## From level of each pattern, in the order of the table.
const PATTERN_FROM: Array[int] = [0, 0, 1, 3, 5, 7]


static func level(tick: int) -> int:
	return tick / LEVEL_TICKS


static func wave_interval(level_now: int) -> int:
	return maxi(84 - 5 * level_now, 24)


static func shard_speed(level_now: int) -> int:
	return mini(210 + 20 * level_now, 540)


static func warning(level_now: int) -> int:
	return maxi(72 - 3 * level_now, 42)


static func patterns(level_now: int) -> int:
	var count := 0
	for from in PATTERN_FROM:
		if from <= level_now:
			count += 1
	return count


## The position of a stop, in subunits.
static func stop_position(column: int, row: int) -> PackedInt32Array:
	return PackedInt32Array([(48 + 48 * column) * SUB, (48 + 48 * row) * SUB])


static func disc_points(streak: int) -> int:
	return 10 + 10 * mini(streak, 4)
