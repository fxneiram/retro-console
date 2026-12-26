extends GameDriver
## Driver of Neon Dodge (docs/games/neon-dodge.md#test-scenarios): the circle follows
## the guide until tick 1,200, with the finger lifted for the first 60 ticks of every
## leg; then no drags, so the run ends by itself.

const FOLLOW_UNTIL := 1200
## Where the finger is placed; it moves by the way of the guide in each leg.
const FINGER := Vector2i(336, 600)

var _down := false


func _init() -> void:
	gesture = GameTouch.Gesture.DRAG
	report_release = false
	max_ticks = 6000


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	var into := tick % NeonDodgeTuning.LEG
	if tick >= FOLLOW_UNTIL + 1 or snapshot["is_over"]:
		if _down:
			_down = false
			found.append(event(Step.RELEASE, 0, FINGER))
		return found
	if into == NeonDodgeTuning.REST and tick < FOLLOW_UNTIL:
		_down = true
		found.append(event(Step.PRESS, 0, FINGER))
		return found
	if not _down:
		return found
	var leg_start := tick - into if into > 0 else tick - NeonDodgeTuning.LEG
	var origin := NeonDodgeRules.guide_in(snapshot["stops"], snapshot["first_leg"], leg_start)
	var now := NeonDodgeRules.guide_in(snapshot["stops"], snapshot["first_leg"], tick)
	var at := (
		FINGER
		+ Vector2i(
			(now[0] - origin[0]) / NeonDodgeTuning.SUB, (now[1] - origin[1]) / NeonDodgeTuning.SUB
		)
	)
	found.append(event(Step.MOVE, 0, at))
	if into == 0:
		_down = false
		found.append(event(Step.RELEASE, 0, at))
	return found
