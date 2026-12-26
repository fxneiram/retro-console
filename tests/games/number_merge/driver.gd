extends GameDriver
## Driver of Number Merge (docs/games/number-merge.md#test-scenarios): every 130 ticks
## a press on the awake number with the lowest cell, until the run is over.

const EVERY := 130


func _init() -> void:
	gesture = GameTouch.Gesture.PRESS
	report_release = false
	max_ticks = 36_000
	probe_at = Vector2i(80, 224)


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if tick % EVERY != 0 or snapshot["phase"] != NumberMergeRules.Phase.READY:
		return found
	var awake := NumberMergeRules.awake_in(snapshot["cells"])
	if awake.is_empty():
		return found
	var at := centre_of(awake[0])
	found.append(event(Step.PRESS, 0, at))
	found.append(event(Step.RELEASE, 0, at))
	return found


static func centre_of(cell: int) -> Vector2i:
	return Vector2i(
		(
			NumberMergeTuning.X0
			+ (cell % 5) * NumberMergeTuning.PITCH
			+ NumberMergeTuning.CELL_SIDE / 2
		),
		(
			NumberMergeTuning.Y0
			+ (cell / 5) * NumberMergeTuning.PITCH
			+ NumberMergeTuning.CELL_SIDE / 2
		)
	)
