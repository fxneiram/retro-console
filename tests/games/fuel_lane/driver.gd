extends GameDriver
## Driver of Fuel Lane (docs/games/fuel-lane.md#driver): follows the guide until
## PRESS_LIMIT, then no presses, so the fuel runs out and the run ends by itself.

const PRESS_LIMIT := 1200
const LEFT := Vector2i(168, 700)
const RIGHT := Vector2i(504, 700)


func _init() -> void:
	gesture = GameTouch.Gesture.PRESS
	report_release = false
	max_ticks = 8000


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if tick >= PRESS_LIMIT or snapshot.is_empty():
		return found
	var side := FuelLaneDriverPlayer.side(snapshot)
	if side != 0:
		var at := LEFT if side < 0 else RIGHT
		found.append(event(Step.PRESS, 0, at))
		found.append(event(Step.RELEASE, 0, at))
	return found
