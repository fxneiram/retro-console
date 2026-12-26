class_name ReplayTouches
extends RefCounted
## Turns the recorded actions of a replay back into touches, so that the replay can
## run in the scene (TC-RUL-02). A GameTouch with the game's gesture turns these
## touches into exactly the recorded actions; test_replays.gd proves this for every
## entry. Positions of drags do not matter to the rules, only their differences.

const START := Vector2i(336, 480)
const FINGER := 0

var _gesture: GameTouch.Gesture
var _report_release: bool
var _down := false
var _at := START


func _init(gesture: GameTouch.Gesture, report_release: bool) -> void:
	_gesture = gesture
	_report_release = report_release


## The touches to send before the tick whose actions are [param actions]. An action
## that the gesture cannot produce is reported with push_error.
func for_actions(actions: PackedInt32Array) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	for action in actions:
		match GameTouch.kind_of(action):
			GameTouch.Kind.PRESS:
				_press_action(Vector2i(GameTouch.a_of(action), GameTouch.b_of(action)), found)
			GameTouch.Kind.SWIPE:
				_swipe_action(GameTouch.a_of(action), found)
			GameTouch.Kind.DRAG:
				_drag_action(
					Vector2i(
						GameTouch.a_of(action) - GameTouch.DRAG_OFFSET,
						GameTouch.b_of(action) - GameTouch.DRAG_OFFSET
					),
					found
				)
			GameTouch.Kind.RELEASE:
				_release_action(found)
			_:
				push_error("ReplayTouches: unknown action %d" % action)
	if _down and not _report_release:
		# The end of such a touch gives no action, so no finger stays down.
		_down = false
		found.append(GameDriver.event(GameDriver.Step.RELEASE, FINGER, _at))
	return found


## True when no finger is down, so that a freeze now forgets nothing.
func is_free() -> bool:
	return not _down


func _press_action(at: Vector2i, found: Array[InputEvent]) -> void:
	if _gesture != GameTouch.Gesture.PRESS or (_report_release and _down):
		push_error("ReplayTouches: a PRESS that the gesture cannot produce")
		return
	found.append(GameDriver.event(GameDriver.Step.PRESS, FINGER, at))
	if _report_release:
		_down = true
	else:
		found.append(GameDriver.event(GameDriver.Step.RELEASE, FINGER, at))


func _swipe_action(direction: int, found: Array[InputEvent]) -> void:
	if _gesture != GameTouch.Gesture.SWIPE or _down:
		push_error("ReplayTouches: a SWIPE that the gesture cannot produce")
		return
	var way: Vector2i = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT][direction]
	var end := START + way * GameTouch.SWIPE_MIN_DISTANCE
	found.append(GameDriver.event(GameDriver.Step.PRESS, FINGER, START))
	found.append(GameDriver.event(GameDriver.Step.MOVE, FINGER, end))
	if _report_release:
		_down = true
		_at = end
	else:
		found.append(GameDriver.event(GameDriver.Step.RELEASE, FINGER, end))


func _drag_action(moved: Vector2i, found: Array[InputEvent]) -> void:
	if _gesture != GameTouch.Gesture.DRAG:
		push_error("ReplayTouches: a DRAG that the gesture cannot produce")
		return
	if not _down:
		_down = true
		_at = START
		found.append(GameDriver.event(GameDriver.Step.PRESS, FINGER, _at))
	_at += moved
	found.append(GameDriver.event(GameDriver.Step.MOVE, FINGER, _at))


func _release_action(found: Array[InputEvent]) -> void:
	if not _report_release or (not _down and _gesture == GameTouch.Gesture.PRESS):
		push_error("ReplayTouches: a RELEASE that the gesture cannot produce")
		return
	if not _down:
		# A touch that never moved: its press gives no action in these gestures.
		_at = START
		found.append(GameDriver.event(GameDriver.Step.PRESS, FINGER, _at))
	_down = false
	found.append(GameDriver.event(GameDriver.Step.RELEASE, FINGER, _at))
