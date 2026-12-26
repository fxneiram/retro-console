extends GameDriver
## Driver of Reflex Grid (docs/games/reflex-grid.md#test-scenarios): every target is
## pressed with reaction 30 until tick 1,200, then nothing; the run ends by itself.

const REACTION := 30
const PRESS_UNTIL := 1200


func _init() -> void:
	gesture = GameTouch.Gesture.PRESS
	report_release = false
	max_ticks = 4000
	probe_at = Vector2i(84, 80)


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if tick >= PRESS_UNTIL:
		return found
	var finger := 0
	for item: PackedInt32Array in snapshot["items"]:
		var due: bool = tick - item[ReflexGridRules.BORN] == REACTION
		if item[ReflexGridRules.KIND] == ReflexGridRules.Kind.TARGET and due:
			var at := centre_of(item[ReflexGridRules.CELL])
			found.append(event(Step.PRESS, finger, at))
			found.append(event(Step.RELEASE, finger, at))
			finger += 1
	return found


static func centre_of(cell: int) -> Vector2i:
	var column := cell % ReflexGridTuning.COLUMNS
	var row := cell / ReflexGridTuning.COLUMNS
	return Vector2i(
		column * ReflexGridTuning.CELL_WIDTH + ReflexGridTuning.CELL_WIDTH / 2,
		row * ReflexGridTuning.CELL_HEIGHT + ReflexGridTuning.CELL_HEIGHT / 2
	)
