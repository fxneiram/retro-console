class_name PixelRunnerTuning
extends RefCounted
## The values of Pixel Runner (docs/games/pixel-runner.md#difficulty). Integers only;
## positions and heights in subunits (1 u = 60), speeds in u/s = subunits per step.

const SUB := 60
const LIVES := 3
const FIRST_LEAD := 60
const LEVEL_TICKS := 600
const VIEW_AHEAD := 600 * SUB
const END_TICKS := 30

## Movement of the runner.
const JUMP_SPEED := 960
const GRAVITY_STEP := 48
const DROP_SPEED := 1800
const MIN_AIR := 8
const QUEUE_HEIGHT := 96 * SUB

## Hit area of the runner: x from 108 to 148 u, heights from h + 4 to h + 44 u.
const RUNNER_LEFT := 108 * SUB
const RUNNER_RIGHT := 148 * SUB
const RUNNER_BOTTOM := 4 * SUB
const RUNNER_TOP := 44 * SUB
const DISC_SIZE := 48 * SUB

enum Kind { LOW, TALL, HANGING, DISC }

## Patterns: [from level, body, obstacles as [kind, n, offset], disc offset, disc height u].
const PATTERNS: Array[Array] = [
	[0, 16, [[Kind.LOW, 1, 0]], -2, 104],
	[0, 26, [[Kind.HANGING, 2, 0]], -14, 104],
	[2, 26, [[Kind.LOW, 2, 0]], 2, 140],
	[3, 16, [[Kind.TALL, 1, 0]], -1, 140],
	[4, 62, [[Kind.LOW, 1, 0], [Kind.LOW, 1, 46]], 23, 4],
	[5, 50, [[Kind.LOW, 1, 0], [Kind.HANGING, 3, 18]], 24, 4],
	[5, 60, [[Kind.HANGING, 2, 0], [Kind.LOW, 1, 36]], 18, 4],
	[7, 50, [[Kind.TALL, 1, 0], [Kind.HANGING, 2, 20]], 26, 4],
	[9, 80, [[Kind.HANGING, 1, 0], [Kind.LOW, 1, 30], [Kind.HANGING, 2, 52]], 56, 4],
	[12, 34, [[Kind.LOW, 3, 4]], 8, 140],
]
const FROM_LEVEL := 0
const BODY := 1
const OBSTACLES := 2
const DISC_OFFSET := 3
const DISC_HEIGHT := 4


static func level(tick: int) -> int:
	return tick / LEVEL_TICKS


static func speed(level_now: int) -> int:
	return mini(320 + 10 * level_now, 560)


static func lead(level_now: int) -> int:
	return maxi(44 - 2 * level_now, 20)


## Patterns with from level ≤ L; the table is in that order.
static func patterns(level_now: int) -> int:
	var count := 0
	for pattern in PATTERNS:
		if pattern[FROM_LEVEL] <= level_now:
			count += 1
	return count


## Width in u, lowest and highest height in u of an obstacle.
static func obstacle_box(kind: int, n: int) -> PackedInt32Array:
	match kind:
		Kind.LOW:
			return PackedInt32Array([48 * n - 8, 0, 48])
		Kind.TALL:
			return PackedInt32Array([40, 0, 96])
	return PackedInt32Array([48 * n - 8, 72, 320])


## Points of a disc at the streak after it.
static func disc_points(streak: int) -> int:
	return 10 + 10 * mini(streak, 4)
