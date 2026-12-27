class_name KiteGatesTuning
extends RefCounted
## The values of Kite Gates (docs/games/kite-gates.md#difficulty). Integers only;
## positions in subunits (1 u = 60), speeds in u/s = subunits per step.

const SUB := 60
const TOP := 96 * SUB
const GROUND := 864 * SUB
const PLAYFIELD_WIDTH := 672 * SUB
const START_Y := 480 * SUB
const HALF := 16 * SUB
const KITE_LEFT := 152 * SUB
const KITE_RIGHT := 184 * SUB
const CEILING_CENTRE := TOP + HALF

const FLAP_SPEED := -600
const GRAVITY_STEP := 40
const MAX_FALL := 900

const FIRST_GATE := 60
const GATE_WIDTH := 96 * SUB
const MARGIN := 48 * SUB
const CENTRE_STEP := 16 * SUB
const FIRST_CENTRE := 480 * SUB
const END_TICKS := 30
const GATES_PER_LEVEL := 10


static func level(score: int) -> int:
	return score / GATES_PER_LEVEL


static func gate_speed(level_now: int) -> int:
	return mini(240 + 10 * level_now, 360)


## In subunits.
static func gap(level_now: int) -> int:
	return maxi(264 - 8 * level_now, 192) * SUB


static func interval(level_now: int) -> int:
	return maxi(96 - 2 * level_now, 72)


## In subunits.
static func shift(level_now: int) -> int:
	return mini(96 + 8 * level_now, 160) * SUB
