extends GameDriver
## Driver of Kite Gates (docs/games/kite-gates.md#driver): a press in tick 0, then a
## press whenever the kite is lower than 24 u below the centre of the first gate not
## yet passed and not rising, until the score is SCORE_LIMIT; then no presses.

const SCORE_LIMIT := 20

## No limit when negative: the player of KG-10.
var score_limit := SCORE_LIMIT


func _init() -> void:
	gesture = GameTouch.Gesture.PRESS
	report_release = false
	max_ticks = 8000


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if tick == 0 or KiteGatesDriverPlayer.wants_press(snapshot, score_limit):
		found.append(event(Step.PRESS, 0, probe_at))
		found.append(event(Step.RELEASE, 0, probe_at))
	return found
