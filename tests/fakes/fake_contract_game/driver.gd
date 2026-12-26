extends GameDriver
## Driver of the drag variant of the fake contract game: one finger follows the
## target, 12 u at most in each tick, and is lifted for 10 ticks of every 120.

const RULES := "res://tests/fakes/fake_contract_game/fake_contract_game_rules.gd"
const STEP_U := 12
const CYCLE_TICKS := 120
const LIFTED_TICKS := 10
const START := Vector2i(336, 480)
const MARGIN := 8

var _down := false
var _finger_at := START


func _init() -> void:
	gesture = GameTouch.Gesture.DRAG
	report_release = true
	rules_path = RULES
	max_ticks = 2000


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	if tick % CYCLE_TICKS >= CYCLE_TICKS - LIFTED_TICKS:
		if _down:
			_down = false
			found.append(event(Step.RELEASE, 0, _finger_at))
		return found
	if not _down:
		_down = true
		_finger_at = START
		found.append(event(Step.PRESS, 0, _finger_at))
		return found
	var cursor := Vector2i(snapshot["cursor_x"], snapshot["cursor_y"])
	var target := FakeContractGameRules.centre_of(snapshot["target"])
	var moved := (target - cursor).clamp(-Vector2i.ONE * STEP_U, Vector2i.ONE * STEP_U)
	if moved == Vector2i.ZERO:
		return found
	var next := _finger_at + moved
	var inside := Rect2i(Vector2i.ONE * MARGIN, Vector2i(672, 960) - Vector2i.ONE * 2 * MARGIN)
	if not inside.has_point(next):
		_down = false
		found.append(event(Step.RELEASE, 0, _finger_at))
		return found
	_finger_at = next
	found.append(event(Step.MOVE, 0, _finger_at))
	return found
