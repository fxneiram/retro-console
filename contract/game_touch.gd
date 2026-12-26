class_name GameTouch
extends RefCounted
## Turns the touches of one game instance into encoded actions, once per tick
## (docs/architecture/contracts.md#gametouch, ADR-0014). No node and no signal.
##
## Use in a game: _gui_input passes every event to handle(); _physics_process
## passes take_actions() to the rules; on_pause calls forget().

enum Gesture { PRESS, SWIPE, DRAG }
enum Kind { PRESS = 1, SWIPE = 2, DRAG = 3, RELEASE = 4 }
enum Direction { UP, RIGHT, DOWN, LEFT }

const PLAYFIELD := Vector2i(672, 960)
const SWIPE_MIN_DISTANCE := 48
const DRAG_LIMIT := 1023
const DRAG_OFFSET := 1024
const FIELD_MASK := 2047
const NO_FINGER := -1

var _gesture: Gesture
var _report_release: bool
var _actions := PackedInt32Array()
## Fingers whose press was seen and that are still down.
var _known: Dictionary[int, bool] = {}
## The finger of the current touch, or NO_FINGER.
var _followed := NO_FINGER
var _start := Vector2i.ZERO
## Position of the followed finger, and the position already reported as DRAG.
var _position := Vector2i.ZERO
var _reported_position := Vector2i.ZERO
var _swiped := false
## The current touch was passed to the rules by a take_actions() call.
var _touch_taken := false


func _init(gesture: Gesture, report_release: bool = false) -> void:
	_gesture = gesture
	_report_release = report_release


## Receives one event from _gui_input. Mouse events are ignored.
func handle(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			_on_press(touch.index, _whole(touch.position))
		else:
			_on_end(touch.index, touch.canceled)
		return
	var drag := event as InputEventScreenDrag
	if drag != null:
		_on_move(drag.index, _whole(drag.position))


## The actions since the last call, in order. Call once per tick, before step().
func take_actions() -> PackedInt32Array:
	if _gesture == Gesture.DRAG and _followed != NO_FINGER:
		_add_pending_drag()
	if _followed != NO_FINGER:
		_touch_taken = true
	var taken := _actions
	_actions = PackedInt32Array()
	return taken


## Drops actions not yet taken and every known finger. Called from on_pause.
func forget() -> void:
	_actions = PackedInt32Array()
	if _followed != NO_FINGER and _touch_taken and _report_release:
		_actions.append(encode(Kind.RELEASE, 0, 0))
	_known.clear()
	_followed = NO_FINGER


static func encode(kind: Kind, a: int, b: int) -> int:
	return (kind << 22) | (a << 11) | b


static func kind_of(action: int) -> int:
	return action >> 22


static func a_of(action: int) -> int:
	return (action >> 11) & FIELD_MASK


static func b_of(action: int) -> int:
	return action & FIELD_MASK


## The direction of a movement, or -1 if it is too short or too diagonal.
static func swipe_direction(from: Vector2i, to: Vector2i) -> int:
	var dx := to.x - from.x
	var dy := to.y - from.y
	var longer := maxi(absi(dx), absi(dy))
	var shorter := mini(absi(dx), absi(dy))
	if longer < SWIPE_MIN_DISTANCE or 2 * longer < 3 * shorter:
		return -1
	if absi(dx) > absi(dy):
		return Direction.RIGHT if dx > 0 else Direction.LEFT
	return Direction.DOWN if dy > 0 else Direction.UP


func _on_press(finger: int, at: Vector2i) -> void:
	if _gesture == Gesture.PRESS and not _report_release:
		_add_press(at)
		return
	var first := _known.is_empty()
	_known[finger] = true
	if not first:
		return
	_followed = finger
	_start = at
	_position = at
	_reported_position = at
	_swiped = false
	_touch_taken = false
	if _gesture == Gesture.PRESS:
		_add_press(at)


func _on_move(finger: int, at: Vector2i) -> void:
	if finger != _followed:
		return
	_position = at
	if _gesture == Gesture.SWIPE and not _swiped:
		var direction := swipe_direction(_start, at)
		if direction >= 0:
			_swiped = true
			_actions.append(encode(Kind.SWIPE, direction, 0))


func _on_end(finger: int, _canceled: bool) -> void:
	if not _known.has(finger):
		return
	_known.erase(finger)
	if finger != _followed:
		return
	# A cancelled touch ends like a lifted one, but its position is not used, so it
	# adds no movement that did not happen.
	if _gesture == Gesture.DRAG:
		_add_pending_drag()
	if _report_release:
		_actions.append(encode(Kind.RELEASE, 0, 0))
	_followed = NO_FINGER


func _add_press(at: Vector2i) -> void:
	var x := clampi(at.x, 0, PLAYFIELD.x - 1)
	var y := clampi(at.y, 0, PLAYFIELD.y - 1)
	_actions.append(encode(Kind.PRESS, x, y))


func _add_pending_drag() -> void:
	var delta := _position - _reported_position
	if delta == Vector2i.ZERO:
		return
	_reported_position = _position
	var dx := clampi(delta.x, -DRAG_LIMIT, DRAG_LIMIT) + DRAG_OFFSET
	var dy := clampi(delta.y, -DRAG_LIMIT, DRAG_LIMIT) + DRAG_OFFSET
	_actions.append(encode(Kind.DRAG, dx, dy))


static func _whole(position: Vector2) -> Vector2i:
	return Vector2i(floori(position.x), floori(position.y))
