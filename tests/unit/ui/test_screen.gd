extends GutTest
## The common rules of screens (docs/architecture/scene-architecture.md#common-rules-for-screens)
## and MO-01 (docs/design/interactions.md#transitions).


class SampleScreen:
	extends Screen

	var backs := 0
	var delay := 0.0

	func handle_back() -> void:
		backs += 1

	func _input_delay_seconds() -> float:
		return delay


func test_input_starts_disabled_and_opens_in_the_next_frame() -> void:
	var screen := SampleScreen.new()
	add_child_autofree(screen)
	assert_false(screen.accepts_input)
	assert_eq(screen.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_DISABLED)
	await wait_process_frames(2)
	assert_true(screen.accepts_input)
	assert_eq(screen.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_INHERITED)


func test_a_guard_delays_input() -> void:
	var screen := SampleScreen.new()
	screen.delay = 0.5
	add_child_autofree(screen)
	await wait_process_frames(3)
	assert_false(screen.accepts_input, "still guarded")
	await wait_until(func() -> bool: return screen.accepts_input, 2.0)
	assert_true(screen.accepts_input)


func test_stop_and_restore_input() -> void:
	var screen := SampleScreen.new()
	add_child_autofree(screen)
	await wait_process_frames(2)
	screen._stop_input()
	assert_false(screen.accepts_input)
	assert_eq(screen.mouse_behavior_recursive, Control.MOUSE_BEHAVIOR_DISABLED)
	screen.restore_input()
	assert_true(screen.accepts_input)


func test_entrance_motion_only_when_animated() -> void:
	var still := SampleScreen.new()
	add_child_autofree(still)
	assert_eq(still.modulate.a, 1.0, "reduced motion: a cut")
	var moving := SampleScreen.new()
	moving.animated = true
	add_child_autofree(moving)
	assert_eq(moving.modulate.a, 0.0)
	await wait_process_frames(2)
	assert_true(moving.accepts_input, "input does not wait for the motion")
	await wait_until(func() -> bool: return moving.modulate.a == 1.0, 1.0)
	assert_eq(moving.modulate.a, 1.0)
