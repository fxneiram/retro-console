extends GameDriver
## Driver of Double Slide (docs/games/double-slide.md#driver): every second tick a
## swipe in the first direction of down, left, right, up that would change the board.

const FROM := Vector2i(336, 480)
const LENGTH := 96
const OFFSETS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var _rules: DoubleSlideRules


func _init() -> void:
	gesture = GameTouch.Gesture.SWIPE
	report_release = false
	max_ticks = 8000


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if tick % 2 == 1 or snapshot.is_empty() or snapshot["is_over"]:
		return found
	if _rules == null:
		_rules = DoubleSlideRules.new(run_seed)
	_rules.cells = snapshot["cells"]
	var direction := DoubleSlideDriverPlayer.choice(_rules)
	if direction < 0:
		return found
	found.append(event(Step.PRESS, 0, FROM))
	found.append(event(Step.MOVE, 0, FROM + OFFSETS[direction] * LENGTH))
	found.append(event(Step.RELEASE, 0, FROM + OFFSETS[direction] * LENGTH))
	return found
