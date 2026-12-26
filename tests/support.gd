class_name TestSupport
extends RefCounted
## Helpers shared by the tests (docs/testing/strategy.md#fakes-and-helpers).

static var _directories := 0


## Waits for frames until [param condition] holds or [param timeout_ms] of the
## system clock have passed. Returns whether the condition held.
static func wait_real(tree: SceneTree, condition: Callable, timeout_ms: int) -> bool:
	var deadline := Time.get_ticks_msec() + timeout_ms
	while not condition.call():
		if Time.get_ticks_msec() >= deadline:
			return false
		await tree.process_frame
	return true


## Waits exactly [param count] process frames. GUT's wait_process_frames(n) waits
## n + 1, which matters where a case counts frames.
static func process_frames(tree: SceneTree, count: int) -> void:
	for i in count:
		await tree.process_frame


## Waits exactly [param count] physics ticks.
static func physics_frames(tree: SceneTree, count: int) -> void:
	for i in count:
		await tree.physics_frame


## A new, empty directory under user://tests/ for one test.
static func new_directory() -> String:
	_directories += 1
	var path := "user://tests/dir_%d_%d" % [Time.get_ticks_usec(), _directories]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	return path


## Writes [param text] to [param name] in [param directory].
static func write_file(directory: String, name: String, text: String) -> void:
	var file := FileAccess.open(directory.path_join(name), FileAccess.WRITE)
	file.store_string(text)
	file.close()


## The text of [param name] in [param directory], or "" if it does not exist.
static func read_file(directory: String, name: String) -> String:
	var path := directory.path_join(name)
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


## Presses and lifts one finger at [param position], in window coordinates.
static func tap(position: Vector2, finger: int = 0) -> void:
	_touch(position, finger, true)
	_touch(position, finger, false)


## Presses at the first point, moves through the others and lifts at the last.
static func drag(points: PackedVector2Array, finger: int = 0) -> void:
	_touch(points[0], finger, true)
	for i in range(1, points.size()):
		var motion := InputEventScreenDrag.new()
		motion.index = finger
		motion.position = points[i]
		motion.relative = points[i] - points[i - 1]
		Input.parse_input_event(motion)
		Input.flush_buffered_events()
	_touch(points[points.size() - 1], finger, false)


## Presses one finger without lifting it.
static func press(position: Vector2, finger: int = 0) -> void:
	_touch(position, finger, true)


## Lifts one finger.
static func release(position: Vector2, finger: int = 0) -> void:
	_touch(position, finger, false)


## Sets the window and the root viewport to [param size]. Without a display the
## window would measure 64 × 64 pixels and touches would miss their targets.
static func set_window_size(tree: SceneTree, size: Vector2i) -> void:
	DisplayServer.window_set_size(size)
	tree.root.size = size


static func _touch(position: Vector2, finger: int, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = position
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## The size and pause behaviour of the real playfield, for a game tested alone.
class TestPlayfield:
	extends Control

	const SIZE := Vector2(672, 960)

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_PAUSABLE
		custom_minimum_size = SIZE
		size = SIZE
