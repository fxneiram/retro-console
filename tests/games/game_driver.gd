class_name GameDriver
extends RefCounted
## The template of a game's driver for the contract tests
## (docs/architecture/contracts.md#contract-tests). Each game has
## tests/games/<id>/driver.gd, which extends this class, states the gesture of its
## GameTouch and supplies a scripted input sequence that ends a run with run_seed.
##
## A recorded driver fills [member steps]. A driver that answers the state of the
## run overrides [method touches]; it reads only the snapshot it receives, so the
## run stays reproducible.

enum Step { PRESS, MOVE, RELEASE, CANCEL }

## The seed that every game specification names for its driver.
const SEED := 2_654_435_769

var run_seed := SEED
## The gesture and release option that the game passes to its GameTouch.
var gesture := GameTouch.Gesture.PRESS
var report_release := false
## A run that has not finished after this many ticks fails the suite.
var max_ticks := 36_000
## The rules script, if it is not games/<id>/<id>_rules.gd.
var rules_path := ""
## Where the suite presses during CT-11 and CT-20, in playfield units.
var probe_at := Vector2i(336, 480)
## The recorded sequence: [tick, Step, finger, x, y], in order of ticks. Positions are
## in playfield units.
var steps: Array[PackedInt32Array] = []

var _by_tick: Dictionary[int, Array] = {}


## The touches to send before tick [param tick] runs. [param snapshot] is the state
## after the previous tick.
func touches(tick: int, _snapshot: Dictionary) -> Array[InputEvent]:
	if _by_tick.is_empty() and not steps.is_empty():
		for step in steps:
			if not _by_tick.has(step[0]):
				_by_tick[step[0]] = []
			_by_tick[step[0]].append(step)
	var found: Array[InputEvent] = []
	for step: PackedInt32Array in _by_tick.get(tick, []):
		found.append(event(step[1], step[2], Vector2i(step[3], step[4])))
	return found


## One touch event of [param kind] at [param at], in playfield units.
static func event(kind: Step, finger: int, at: Vector2i) -> InputEvent:
	if kind == Step.MOVE:
		var drag := InputEventScreenDrag.new()
		drag.index = finger
		drag.position = Vector2(at)
		return drag
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = Vector2(at)
	touch.pressed = kind == Step.PRESS
	touch.canceled = kind == Step.CANCEL
	return touch
