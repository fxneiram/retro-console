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
## The level at which the speed stops rising; fuel and cars grow harder after it.
const TOP_LEVEL := 12
const LATEST_CAN_EVERY := 300
const CAN_EVERY_STEP := 15
const MAX_EXTRA := 6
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

## The first level of the switcher, braker and weaver; the cruiser is there from 0.
const SWITCHER_FROM := 6
const BRAKER_FROM := 12
const WEAVER_FROM := 15


static func level(tick: int) -> int:
	return tick / TICKS_PER_LEVEL


static func closing(level_now: int) -> int:
	return mini(240 + 20 * level_now, 480)


static func road_speed(level_now: int) -> int:
	return mini(360 + 30 * level_now, 720)


static func interval(level_now: int) -> int:
	return maxi(54 - 2 * level_now, 24)


static func drain(level_now: int) -> int:
	return 8 + mini(level_now, 8)


static func kinds(level_now: int) -> int:
	if level_now >= WEAVER_FROM:
		return 4
	if level_now >= BRAKER_FROM:
		return 3
	if level_now >= SWITCHER_FROM:
		return 2
	return 1


## Extra draws that give a car with character, from the level after the top speed.
static func extra(level_now: int) -> int:
	return clampi(level_now - TOP_LEVEL + 1, 0, MAX_EXTRA)


## Steps between two ordinary cans: CAN_EVERY up to the top speed, then longer.
static func can_every(level_now: int) -> int:
	if level_now <= TOP_LEVEL:
		return CAN_EVERY
	return mini(CAN_EVERY + CAN_EVERY_STEP * (level_now - TOP_LEVEL), LATEST_CAN_EVERY)


## The centre of [param lane] in subunits.
static func lane_x(lane: int) -> int:
	return ROAD_LEFT + LANE_WIDTH / 2 + LANE_WIDTH * lane
