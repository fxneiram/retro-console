extends GutTest
## TC-INP-01: the input table of docs/architecture/contracts.md#validation-of-input.

const K := GameTouch.Kind
const D := GameTouch.Direction


func _press(touch: GameTouch, finger: int, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = true
	touch.handle(event)


func _lift(touch: GameTouch, finger: int, at: Vector2, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = false
	event.canceled = canceled
	touch.handle(event)


func _move(touch: GameTouch, finger: int, at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = at
	touch.handle(event)


func _swipe(direction: int) -> int:
	return GameTouch.encode(K.SWIPE, direction, 0)


func _drag(dx: int, dy: int) -> int:
	return GameTouch.encode(K.DRAG, dx + 1024, dy + 1024)


func _release() -> int:
	return GameTouch.encode(K.RELEASE, 0, 0)


func test_encoding_of_the_four_examples_and_back() -> void:
	var press := GameTouch.encode(K.PRESS, 100, 200)
	assert_eq(press, 4_399_304)
	assert_eq(_swipe(D.LEFT), 8_394_752)
	assert_eq(_drag(-5, 12), 14_670_860)
	assert_eq(_release(), 16_777_216)
	assert_eq(
		[GameTouch.kind_of(press), GameTouch.a_of(press), GameTouch.b_of(press)],
		[K.PRESS, 100, 200]
	)
	var drag := _drag(-5, 12)
	assert_eq(
		[GameTouch.kind_of(drag), GameTouch.a_of(drag) - 1024, GameTouch.b_of(drag) - 1024],
		[K.DRAG, -5, 12]
	)


func test_swipe_direction() -> void:
	var cases := [
		[Vector2i(47, 0), -1],
		[Vector2i(48, 0), D.RIGHT],
		[Vector2i(48, 32), D.RIGHT],
		[Vector2i(48, 33), -1],
		[Vector2i(0, -48), D.UP],
		[Vector2i(0, 48), D.DOWN],
		[Vector2i(-48, 0), D.LEFT],
	]
	for case: Array in cases:
		assert_eq(GameTouch.swipe_direction(Vector2i.ZERO, case[0]), case[1], str(case[0]))


func test_press_two_fingers_down_gives_two_actions() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.PRESS)
	_press(touch, 0, Vector2(100, 200))
	_press(touch, 1, Vector2(300.7, 400.2))
	assert_eq(
		touch.take_actions(),
		PackedInt32Array([GameTouch.encode(K.PRESS, 100, 200), GameTouch.encode(K.PRESS, 300, 400)])
	)


func test_press_position_is_limited_to_the_playfield() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.PRESS)
	_press(touch, 0, Vector2(-3, 2000))
	assert_eq(touch.take_actions(), PackedInt32Array([GameTouch.encode(K.PRESS, 0, 959)]))


func test_swipe_follows_one_finger() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.SWIPE)
	_press(touch, 0, Vector2(300, 300))
	_press(touch, 1, Vector2(500, 500))
	_move(touch, 1, Vector2(700, 500))
	_move(touch, 0, Vector2(350, 300))
	_move(touch, 0, Vector2(350, 400))
	_lift(touch, 0, Vector2(350, 400))
	_press(touch, 2, Vector2(100, 100))
	_move(touch, 2, Vector2(100, 300))
	_lift(touch, 1, Vector2(700, 500))
	_lift(touch, 2, Vector2(100, 300))
	_press(touch, 5, Vector2(200, 200))
	_move(touch, 5, Vector2(200, 260))
	assert_eq(touch.take_actions(), PackedInt32Array([_swipe(D.RIGHT), _swipe(D.DOWN)]))


func test_drag_joins_the_movements_of_a_tick() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.DRAG)
	_press(touch, 0, Vector2(100.9, 100.9))
	_move(touch, 0, Vector2(101.1, 99.9))
	_move(touch, 0, Vector2(110.5, 99))
	assert_eq(touch.take_actions(), PackedInt32Array([_drag(10, -1)]))
	_move(touch, 0, Vector2(109.9, 99))
	assert_eq(touch.take_actions(), PackedInt32Array([_drag(-1, 0)]))
	assert_eq(touch.take_actions(), PackedInt32Array(), "no movement, no action")


func test_drag_with_release_taken_then_forget() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.DRAG, true)
	_press(touch, 0, Vector2(100, 100))
	touch.take_actions()
	touch.forget()
	assert_eq(touch.take_actions(), PackedInt32Array([_release()]))
	_move(touch, 0, Vector2(150, 100))
	_lift(touch, 0, Vector2(150, 100))
	assert_eq(touch.take_actions(), PackedInt32Array())


func test_press_with_release_forgotten_before_taken() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.PRESS, true)
	_press(touch, 0, Vector2(100, 100))
	touch.forget()
	assert_eq(touch.take_actions(), PackedInt32Array())
	_lift(touch, 0, Vector2(100, 100))
	assert_eq(touch.take_actions(), PackedInt32Array())


func test_cancelled_touch_with_release() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.DRAG, true)
	_press(touch, 0, Vector2(100, 100))
	_lift(touch, 0, Vector2(400, 400), true)
	assert_eq(touch.take_actions(), PackedInt32Array([_release()]))
	var swipe := GameTouch.new(GameTouch.Gesture.SWIPE, true)
	_press(swipe, 0, Vector2(100, 100))
	_lift(swipe, 0, Vector2(400, 100), true)
	assert_eq(swipe.take_actions(), PackedInt32Array([_release()]))


func test_release_follows_the_last_movement() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.DRAG, true)
	_press(touch, 0, Vector2(100, 100))
	_move(touch, 0, Vector2(130, 90))
	_lift(touch, 0, Vector2(130, 90))
	assert_eq(touch.take_actions(), PackedInt32Array([_drag(30, -10), _release()]))


func test_drag_parts_are_limited() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.DRAG)
	_press(touch, 0, Vector2(0, 0))
	_move(touch, 0, Vector2(3000, -3000))
	assert_eq(touch.take_actions(), PackedInt32Array([_drag(1023, -1023)]))


func test_mouse_events_are_ignored() -> void:
	var touch := GameTouch.new(GameTouch.Gesture.PRESS)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(10, 10)
	touch.handle(click)
	assert_eq(touch.take_actions(), PackedInt32Array())
