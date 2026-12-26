class_name ReflexGridTuning
extends RefCounted
## The values of Reflex Grid (docs/games/reflex-grid.md#difficulty). Integers only.

const COLUMNS := 4
const ROWS := 6
const CELLS := 24
const CELL_WIDTH := 168
const CELL_HEIGHT := 160

const LIVES := 3
const FIRST_SPAWN := 30
const LOCK := 30
const BREAK_AFTER_LOSS := 45
const EMPTY_TAP_COST := 20
const LEVEL_TICKS := 600
const END_TICKS := 30

const SPAWN_START := 54
const SPAWN_STEP := 3
const SPAWN_MIN := 21
const LIFETIME_START := 108
const LIFETIME_STEP := 6
const LIFETIME_MIN := 42
const DECOY_STEP := 4
const DECOY_MAX := 32

## Score of a hit: speed = max(SPEED_BASE - reaction, SPEED_MIN); the factor grows by
## FACTOR_STEP percent each STREAK_STEP hits, at most FACTOR_STEPS_MAX times.
const SPEED_BASE := 100
const SPEED_MIN := 20
const STREAK_STEP := 5
const FACTOR_STEP := 10
const FACTOR_STEPS_MAX := 10


static func level(tick: int) -> int:
	return tick / LEVEL_TICKS


static func spawn_interval(level_now: int) -> int:
	return maxi(SPAWN_START - SPAWN_STEP * level_now, SPAWN_MIN)


static func item_lifetime(level_now: int) -> int:
	return maxi(LIFETIME_START - LIFETIME_STEP * level_now, LIFETIME_MIN)


static func decoy_percent(level_now: int) -> int:
	return mini(DECOY_STEP * level_now, DECOY_MAX)


## Points of a hit with reaction [param reaction] in ticks, at the streak after it.
static func points(reaction: int, streak: int) -> int:
	var speed := maxi(SPEED_BASE - reaction, SPEED_MIN)
	var factor := 100 + FACTOR_STEP * mini(streak / STREAK_STEP, FACTOR_STEPS_MAX)
	return speed * factor / 100
