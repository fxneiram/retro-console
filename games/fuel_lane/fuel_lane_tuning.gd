class_name FuelLaneTuning
extends RefCounted
## The values of Fuel Lane (docs/games/fuel-lane.md#difficulty). Integers only;
## positions in subunits (1 u = 60), speeds in u/s = subunits per step.

const SUB := 60
const PLAYFIELD_WIDTH := 672 * SUB
const HALF_SCREEN := 336
const ROAD_LEFT := 96 * SUB
const ROAD_RIGHT := 576 * SUB
const LANES := 4
const LANE_WIDTH := 120 * SUB
const START_LANE := 1

const PLAYER_Y := 800 * SUB
const HALF_WIDTH := 24 * SUB
const HALF_HEIGHT := 40 * SUB
const STEER := 15 * SUB
const CAN_HALF := 20 * SUB

const SPAWN_Y := -60 * SUB
## A car is removed when its centre is below this; a can when its top is below 1,000 u.
const CAR_GONE_Y := 1040 * SUB
const CAN_GONE_Y := 1000 * SUB

const SWITCH_Y := 320 * SUB
const SIDE_SPEED := 5 * SUB
const BRAKE_LIGHTS_Y := 120 * SUB
const BRAKE_Y := 240 * SUB
const BRAKE_EXTRA := 180
const WEAVE_PERIOD := 60

const FUEL_MAX := 7200
const CAN_FUEL := 3000
const CRASH_FUEL := 2400
const LOW_FUEL := 1800

const FIRST_CAR := 60
const BREAK_AFTER_CRASH := 60
const FIRST_CAN := 75
const CAN_EVERY := 150
const BONUS_EVERY := 600
const LEG := 90
const MOVE := 8
const MARGIN := 24 * SUB
const PLAN_AHEAD := 600
const END_TICKS := 30
const TICKS_PER_LEVEL := 600

const CAN_POINTS := 25
const BONUS_POINTS := 50
const METRE := 60 * SUB

## Each kind of car joins two levels after the one before: cruiser at 0, switcher at
## 2, braker at 4, weaver at 6.
const LEVELS_PER_KIND := 2


static func level(tick: int) -> int:
	return tick / TICKS_PER_LEVEL


static func closing(level_now: int) -> int:
	return mini(240 + 10 * level_now, 420)


static func road_speed(level_now: int) -> int:
	return mini(360 + 15 * level_now, 600)


static func interval(level_now: int) -> int:
	return maxi(54 - 2 * level_now, 24)


static func drain(level_now: int) -> int:
	return 8 + mini(level_now, 8)


static func kinds(level_now: int) -> int:
	return mini(level_now / LEVELS_PER_KIND + 1, 4)


## The centre of [param lane] in subunits.
static func lane_x(lane: int) -> int:
	return ROAD_LEFT + LANE_WIDTH / 2 + LANE_WIDTH * lane
