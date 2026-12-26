extends GutTest
## The screens and panels that Shell builds in code fill their column, at the first
## layout and after the column changes size (docs/design/screens.md#layout). Found
## while preparing the test app (#60): they kept the size 0 they had before their
## anchors were set, so the library list had no height.

var _rig: ShellRig


func before_each() -> void:
	FakeGame.reset()


func after_each() -> void:
	get_tree().paused = false
	TestSupport.set_window_size(get_tree(), Vector2i(720, 1280))
	FakeGame.reset()
	await TestSupport.process_frames(get_tree(), 2)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


func _assert_fills(control: Control, column_name: String) -> void:
	var column := _rig.shell.get_node(NodePath(column_name)) as Control
	assert_true(column.size.y > 0.0, "%s has a height" % column_name)
	assert_eq(control.get_global_rect(), column.get_global_rect(), "%s fills" % control.name)


func _press(screen: Control, path: String) -> void:
	(screen.get_node(path) as Button).pressed.emit()


func test_library_settings_and_credits_fill_the_column() -> void:
	_rig = ShellRig.new()
	add_child_autofree(_rig)
	_rig.open()
	await _frames(2)
	var library := _rig.top()
	_assert_fills(library, "ScreenColumn")
	var list := library.get_node(^"List") as Control
	assert_gt(list.size.y, 0.0, "the library list has a height")
	TestSupport.set_window_size(get_tree(), Vector2i(720, 1680))
	await _frames(3)
	_assert_fills(library, "ScreenColumn")
	_press(library, "TopBar/SettingsButton")
	await _frames(2)
	_assert_fills(_rig.top(), "ScreenColumn")
	_press(_rig.top(), "List/Items/CreditsButton")
	await _frames(2)
	assert_true(_rig.top() is CreditsScreen)
	_assert_fills(_rig.top(), "ScreenColumn")


func test_loading_and_dialog_panels_fill_the_modal_column() -> void:
	_rig = ShellRig.new()
	add_child_autofree(_rig)
	_rig.open()
	await _frames(2)
	var definition := _rig.registry.find(&"fake_game")
	var path := definition.scene_path
	definition.scene_path = ShellRig.FAKE_DEFINITION
	(_rig.top() as LibraryScreen).entries()[0].pressed.emit()
	assert_true(_rig.modal() is LoadingPanel)
	await _frames(1)
	_assert_fills(_rig.modal(), "ModalColumn")
	var shown := await TestSupport.wait_real(
		get_tree(), func() -> bool: return _rig.modal() is DialogPanel, 5000
	)
	definition.scene_path = path
	assert_true(shown)
	await _frames(1)
	_assert_fills(_rig.modal(), "ModalColumn")
