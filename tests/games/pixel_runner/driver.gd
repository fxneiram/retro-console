extends GameDriver
## Driver of Pixel Runner (docs/games/pixel-runner.md#test-scenarios): no life is lost
## until tick 1,200, by the passability model; then no presses, so the run ends by
## itself. It presses only when not pressing would make the section impassable.

const PRESS_UNTIL := 1200


func _init() -> void:
	gesture = GameTouch.Gesture.PRESS
	report_release = false
	max_ticks = 4000


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if tick >= PRESS_UNTIL or snapshot["is_over"]:
		return found
	var at := PixelRunnerModel.where(snapshot)
	var key := PixelRunnerModel.from_snapshot(snapshot)
	var actions := PixelRunnerModel.safe_actions(at[0], at[1], at[2] == 1, at[3], key)
	if not actions.is_empty() and not actions.has(false):
		found.append(event(Step.PRESS, 0, probe_at))
		found.append(event(Step.RELEASE, 0, probe_at))
	return found
