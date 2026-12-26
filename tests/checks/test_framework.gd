extends GutTest
## FW-02 to FW-04, FW-07 and FW-09 of ADR-0011. FW-01, FW-05, FW-06 and FW-08
## need a separate run of the engine and are in ci/framework_check.sh.

const FIXTURE_LIST := preload("res://tests/checks/fixtures/game_list_fixture.gd")

static var _param_runs := 0


class FrameCounter:
	extends Node

	var physics := 0
	var process := 0

	func _physics_process(_delta: float) -> void:
		physics += 1

	func _process(_delta: float) -> void:
		process += 1


class GuiCounter:
	extends Control

	var presses := 0

	func _gui_input(event: InputEvent) -> void:
		var touch := event as InputEventScreenTouch
		if touch != null and touch.pressed:
			presses += 1


func after_each() -> void:
	get_tree().paused = false
	TestSupport.set_window_size(get_tree(), Vector2i(720, 1280))


# FW-02
func test_fw02_waits_continue_while_paused() -> void:
	var pausable := FrameCounter.new()
	pausable.process_mode = Node.PROCESS_MODE_PAUSABLE
	var always := FrameCounter.new()
	always.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child_autofree(pausable)
	add_child_autofree(always)
	get_tree().paused = true
	await wait_physics_frames(10)
	await wait_process_frames(10)
	assert_eq(pausable.physics + pausable.process, 0, "a PAUSABLE child counted no frame")
	assert_gt(always.physics, 0, "an ALWAYS child counted physics frames")
	assert_gt(always.process, 0, "an ALWAYS child counted process frames")


# FW-03, expected forms. The unexpected forms are fixtures.
func test_fw03_push_error_can_be_expected() -> void:
	push_error("expected push error")
	assert_push_error("expected push error")


func test_fw03_engine_error_can_be_expected() -> void:
	var node := Node.new()
	add_child_autofree(node)
	node.get_node("missing")
	assert_engine_error_count(1)


func test_fw03_failed_assert_can_be_expected() -> void:
	_fail_an_assert()
	assert_engine_error_count(1)


func _fail_an_assert() -> void:
	var value := 1
	assert(value == 2, "expected failed assert")


# FW-04
func test_fw04_tap_reaches_button_and_gui_input() -> void:
	for height: int in [1280, 1680]:
		for paused: bool in [false, true]:
			TestSupport.set_window_size(get_tree(), Vector2i(720, height))
			await wait_process_frames(2)
			var layer := Control.new()
			layer.process_mode = Node.PROCESS_MODE_ALWAYS
			layer.set_anchors_preset(Control.PRESET_FULL_RECT)
			add_child_autofree(layer)
			var button := Button.new()
			button.position = Vector2(100, height - 300)
			button.size = Vector2(200, 100)
			layer.add_child(button)
			var watched := GuiCounter.new()
			watched.position = Vector2(400, 200)
			watched.size = Vector2(200, 200)
			layer.add_child(watched)
			var pressed := [0]
			button.pressed.connect(func() -> void: pressed[0] += 1)
			get_tree().paused = paused
			await wait_process_frames(2)
			TestSupport.tap(button.get_global_rect().get_center())
			TestSupport.tap(watched.get_global_rect().get_center())
			await wait_process_frames(2)
			var where := "%d high, paused %s" % [height, paused]
			assert_eq(pressed[0], 1, "button once, " + where)
			assert_eq(watched.presses, 1, "_gui_input once, " + where)
			get_tree().paused = false
			layer.queue_free()
			await wait_process_frames(1)


# FW-07
func test_fw07_parameters_from_list(path: String = use_parameters(FIXTURE_LIST.PATHS)) -> void:
	_param_runs += 1
	assert_true(path.begins_with("res://"))


func test_fw07_one_execution_for_each_entry() -> void:
	assert_eq(_param_runs, FIXTURE_LIST.PATHS.size())


# FW-09
func test_fw09_deadzone_decides_between_button_and_scroll() -> void:
	for distance: int in [23, 24]:
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(100, 200)
		scroll.size = Vector2(400, 600)
		scroll.scroll_deadzone = 23
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		add_child_autofree(scroll)
		var column := VBoxContainer.new()
		scroll.add_child(column)
		var buttons: Array[Button] = []
		for i in 20:
			var button := Button.new()
			button.text = str(i)
			button.custom_minimum_size = Vector2(380, 100)
			button.mouse_filter = Control.MOUSE_FILTER_PASS
			column.add_child(button)
			buttons.append(button)
		await wait_process_frames(3)
		var target := buttons[2]
		var pressed := [0]
		target.pressed.connect(func() -> void: pressed[0] += 1)
		var start := target.get_global_rect().get_center()
		var end := start - Vector2(0, distance)
		TestSupport.drag(PackedVector2Array([start, end]))
		await wait_process_frames(3)
		if distance == 23:
			assert_eq(pressed[0], 1, "23 u: the button acts")
			assert_eq(scroll.scroll_vertical, 0, "23 u: no scrolling")
		else:
			assert_eq(pressed[0], 0, "24 u: the button does not act")
			assert_gt(scroll.scroll_vertical, 0, "24 u: the list scrolls")
		scroll.queue_free()
		await wait_process_frames(1)
