class_name GameTime
extends RefCounted
## The time conventions of the rules (docs/games/common-rules.md#time): 60 ticks
## per second, durations as whole ticks.

const TICKS_PER_SECOND := 60
## The most ticks that run in one frame; the rest is dropped.
const MAX_TICKS_PER_FRAME := 8


## A duration in milliseconds as ticks, rounded up: 17 ms are 2 ticks.
static func ticks_from_ms(ms: int) -> int:
	return (ms * TICKS_PER_SECOND + 999) / 1000


## A number of ticks as milliseconds, for display, rounded half up.
static func ms_from_ticks(ticks: int) -> int:
	return (ticks * 1000 + TICKS_PER_SECOND / 2) / TICKS_PER_SECOND
