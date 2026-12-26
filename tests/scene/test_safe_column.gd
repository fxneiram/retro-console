extends GutTest
## TC-LAY-03 and the measurements of TC-LAY-01 and TC-LAY-02 on a sample screen
## (docs/design/screens.md#safe-area). The real screens use LayoutCheck in their
## own tests (#49, #51).

const THEME := "res://shared/theme/console_theme.tres"
## Window sizes in pixels whose visible areas are the four sizes of the validation.
const WINDOWS: Array[Vector2i] = [
	Vector2i(720, 1120), Vector2i(720, 1280), Vector2i(720, 1680), Vector2i(960, 1280)
]

var _safe_px := Rect2i()


func after_each() -> void:
	TestSupport.set_window_size(get_tree(), Vector2i(720, 1280))


func _reader() -> Rect2i:
	return _safe_px


## A display root with Background and a SafeColumn holding a sample screen: a
## title at the top and two stacked buttons at the bottom.
func _build() -> Control:
	var root := Control.new()
	root.theme = load(THEME)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.name = "Background"
	background.color = root.theme.get_color(&"bg", &"Console")
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(background)
	var column := SafeColumn.new()
	column.name = "Column"
	column.safe_area_reader = _reader
	root.add_child(column)
	var screen := VBoxContainer.new()
	screen.name = "Screen"
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	# The side margins of the middle region keep text out of the edge zone.
	screen.offset_left = 24
	screen.offset_right = -24
	screen.add_theme_constant_override(&"separation", 24)
	column.add_child(screen)
	var title := Label.new()
	title.name = "Title"
	title.text = "Fin de la partida"
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.custom_minimum_size.y = 112
	screen.add_child(title)
	var middle := Control.new()
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	screen.add_child(middle)
	for label: String in ["Jugar otra vez", "Biblioteca"]:
		var button := Button.new()
		button.name = label.replace(" ", "")
		button.text = label
		button.custom_minimum_size = Vector2(672, 144 if label == "Jugar otra vez" else 112)
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		screen.add_child(button)
	var bottom := Control.new()
	bottom.custom_minimum_size.y = 0
	screen.add_child(bottom)
	add_child_autofree(root)
	return root


func _safe_rect(root: Control) -> Rect2:
	return (root.get_node(^"Column") as Control).get_global_rect()


# TC-LAY-03: a top margin of 100 u and a bottom margin of 60 u move the controls,
# not the background.
func test_margins_move_controls_not_backgrounds() -> void:
	TestSupport.set_window_size(get_tree(), Vector2i(1080, 2400))
	_safe_px = Rect2i(0, 0, 1080, 2400)
	var root := _build()
	await wait_process_frames(2)
	var background := (root.get_node(^"Background") as Control).get_global_rect()
	var title := (root.get_node(^"Column/Screen/Title") as Control).get_global_rect()
	var button := (root.get_node(^"Column/Screen/Biblioteca") as Control).get_global_rect()
	assert_eq(background, Rect2(0, 0, 720, 1600))
	_safe_px = Rect2i(0, 150, 1080, 2400 - 150 - 90)
	(root.get_node(^"Column") as SafeColumn).refresh()
	await wait_process_frames(2)
	assert_eq((root.get_node(^"Background") as Control).get_global_rect(), background)
	var moved_title := (root.get_node(^"Column/Screen/Title") as Control).get_global_rect()
	var moved_button := (root.get_node(^"Column/Screen/Biblioteca") as Control).get_global_rect()
	assert_almost_eq(moved_title.position.y - title.position.y, 100.0, 0.01, "top moved down")
	assert_almost_eq(button.position.y - moved_button.position.y, 60.0, 0.01, "bottom moved up")


# A safe area of size zero gives zero margins and is read again in later frames.
func test_zero_safe_area_is_read_again() -> void:
	_safe_px = Rect2i()
	var root := _build()
	var column := root.get_node(^"Column") as SafeColumn
	await wait_process_frames(1)
	assert_eq(column.get_global_rect(), Rect2(0, 0, 720, 1280), "zero margins")
	_safe_px = Rect2i(0, 100, 720, 1080)
	await wait_process_frames(3)
	assert_eq(column.get_global_rect(), Rect2(0, 100, 720, 1080), "read again")


# TC-LAY-01 and TC-LAY-02 on the sample screen, at the four sizes, with and without
# margins.
func test_sample_screen_fits_at_every_size() -> void:
	for window: Vector2i in WINDOWS:
		for margins: Vector2i in [Vector2i.ZERO, Vector2i(100, 60)]:
			TestSupport.set_window_size(get_tree(), window)
			_safe_px = Rect2i(0, margins.x, window.x, window.y - margins.x - margins.y)
			var root := _build()
			await wait_process_frames(2)
			var display := Rect2(Vector2.ZERO, root.get_viewport_rect().size)
			var found := LayoutCheck.problems(root.get_node(^"Column"), _safe_rect(root), display)
			assert_eq(found, [] as Array[String], "%s with margins %s" % [window, margins])
			root.free()


# The measurements find what they must find.
func test_layout_check_reports_problems() -> void:
	_safe_px = Rect2i(0, 0, 720, 1280)
	var root := _build()
	await wait_process_frames(2)
	var small := Button.new()
	small.text = "x"
	small.position = Vector2(4, 600)
	small.size = Vector2(100, 100)
	small.add_theme_font_size_override(&"font_size", 24)
	(root.get_node(^"Column") as Control).add_child(small)
	await wait_process_frames(1)
	var display := Rect2(Vector2.ZERO, root.get_viewport_rect().size)
	var found := LayoutCheck.problems(root.get_node(^"Column"), _safe_rect(root), display)
	var text := "\n".join(found)
	assert_string_contains(text, "smaller than 112 u")
	assert_string_contains(text, "text of 24 u")
