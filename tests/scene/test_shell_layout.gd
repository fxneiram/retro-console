extends GutTest
## TC-LAY-01 and TC-LAY-02 for the screens of the shell (docs/design/screens.md#validation):
## Library, Settings, Credits, the loading panel and a dialog, at the four sizes, measured
## with LayoutCheck; and real taps on them, which reach a control only if it has a size.
## Added after the phone showed a library of size 0 (#51 follow-up).

const WINDOWS: Array[Vector2i] = [
	Vector2i(720, 1120), Vector2i(720, 1280), Vector2i(720, 1680), Vector2i(960, 1280)
]
const DEFINITIONS: Array[String] = [
	"res://games/reflex_grid/definition.tres",
	"res://games/memory_grid/definition.tres",
	"res://games/pixel_runner/definition.tres",
	"res://games/number_merge/definition.tres",
	"res://games/neon_dodge/definition.tres",
]

var _rig: ShellRig


func after_each() -> void:
	get_tree().paused = false
	TestSupport.set_window_size(get_tree(), Vector2i(720, 1280))
	await _frames(2)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


func _open(window: Vector2i) -> void:
	TestSupport.set_window_size(get_tree(), window)
	_rig = ShellRig.new(DEFINITIONS)
	add_child_autofree(_rig)
	_rig.open()
	await _frames(3)


func _column(name_of: String) -> SafeColumn:
	return _rig.shell.get_node(name_of) as SafeColumn


## Every screen and panel fills its column, and nothing visible breaks the rules.
func _check(what: String) -> void:
	var display := Rect2(Vector2.ZERO, _rig.shell.get_viewport_rect().size)
	for name_of: String in ["ScreenColumn", "ModalColumn"]:
		var column := _column(name_of)
		for child in column.get_children():
			if child is Screen and (child as Screen).visible:
				var label := "%s fills %s at %s" % [child.name, name_of, what]
				assert_eq((child as Control).size, column.size, label)
		var found := LayoutCheck.problems(column, column.get_global_rect(), display)
		assert_eq(found, [] as Array[String], what + "\n" + "\n".join(found))


## A tap on the centre of [param control], in window pixels: the stretch of the
## viewport makes units and pixels differ at most window sizes.
func _tap(control: Control) -> void:
	var centre := control.get_global_rect().get_center()
	TestSupport.tap(control.get_viewport().get_final_transform() * centre)


func test_shell_screens_fit_at_every_size() -> void:
	for window: Vector2i in WINDOWS:
		await _open(window)
		var where := str(window)
		_check("Library at " + where)
		assert_eq((_rig.top() as LibraryScreen).entries().size(), 5)
		_tap(_rig.top().get_node(^"TopBar/SettingsButton"))
		await _frames(2)
		assert_true(_rig.top() is SettingsScreen, "a tap opens Settings at " + where)
		_check("Settings at " + where)
		var credits := _rig.top().get_node(^"List/Items/CreditsButton") as Control
		(_rig.top().get_node(^"List") as ScrollContainer).ensure_control_visible(credits)
		await _frames(2)
		_tap(credits)
		await _frames(30)
		assert_true(_rig.top() is CreditsScreen, "a tap opens Credits at " + where)
		_rig.shell.handle_back()
		await _frames(2)
		var erase := _rig.top().get_node(^"List/Items/EraseButton") as Control
		(_rig.top().get_node(^"List") as ScrollContainer).ensure_control_visible(erase)
		await _frames(2)
		_tap(erase)
		await _frames(2)
		assert_true(_rig.modal() is DialogPanel, "a tap opens the dialog at " + where)
		_check("Dialog at " + where)
		_tap(_rig.modal().get_node(^"Panel/Column/CancelButton"))
		await _frames(2)
		assert_null(_rig.modal(), "a tap cancels the dialog at " + where)
		_rig.shell.handle_back()
		await _frames(2)
		_rig.remove_child(_rig.shell)
		_rig.shell.free()
		_rig.queue_free()
		await _frames(2)


# A tap on a library entry starts the loading; a tap on a selector changes a setting.
func test_taps_reach_entries_and_selectors() -> void:
	await _open(Vector2i(720, 1280))
	var library := _rig.top() as LibraryScreen
	var before := _rig.settings.music_level
	_tap(library.get_node(^"TopBar/SettingsButton"))
	await _frames(2)
	_tap(_rig.top().get_node(^"List/Items/Music/Row/PreviousButton"))
	await _frames(1)
	assert_eq(_rig.settings.music_level, before - 1, "the selector takes a tap")
	_rig.shell.handle_back()
	await _frames(2)
	_tap(library.entries()[0])
	await _frames(1)
	assert_true(_rig.modal() is LoadingPanel, "an entry takes a tap")
	var opened := func() -> bool: return _rig.top() is GameSession
	assert_true(await TestSupport.wait_real(get_tree(), opened, 5000), "the game opens")
