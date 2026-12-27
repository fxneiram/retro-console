class_name DoubleSlideTuning
extends RefCounted
## The values of Double Slide (docs/games/double-slide.md#difficulty).

const SIZE := 4
const CELLS := SIZE * SIZE
const FOUR_IN := 10
const SLIDE_TICKS := 6
const END_TICKS := 30
## The first level whose reaching sounds good: 128.
const GOOD_LEVEL := 7


## The value that a tile of [param level] shows.
static func value(level: int) -> int:
	return 1 << level
