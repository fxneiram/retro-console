class_name ShellLayout
extends RefCounted
## The common regions of the screens that Shell builds in code
## (docs/design/screens.md#common-regions).

const TOP_BAR_HEIGHT := 112.0
const SIDE := 24.0
const BOTTOM := 24.0
## The smallest gap between two targets (docs/design/screens.md#minimum-sizes).
const GAP := 16.0
## Symbols of top bar buttons are drawn 56 u wide, as on the screens of the session.
const ICON_WIDTH := 56


## A top bar with a symbol button at the left and a title.
static func top_bar(title_key: StringName, icon_path: String, pressed: Callable) -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.name = "TopBar"
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_bottom = TOP_BAR_HEIGHT
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override(&"separation", 16)
	var button := Button.new()
	button.name = "CloseButton"
	button.custom_minimum_size = Vector2(TOP_BAR_HEIGHT, TOP_BAR_HEIGHT)
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"SymbolButton"
	button.add_theme_constant_override(&"icon_max_width", ICON_WIDTH)
	button.icon = load(icon_path)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(pressed)
	bar.add_child(button)
	var title := Label.new()
	title.name = "Title"
	title.text = title_key
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(title)
	return bar


## A ScrollContainer 16 u below the top bar and 24 u above the bottom, holding a column.
static func scrolling_list(owner_control: Control) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "List"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = SIDE
	scroll.offset_right = -SIDE
	scroll.offset_top = TOP_BAR_HEIGHT + GAP
	scroll.offset_bottom = -BOTTOM
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 23
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	owner_control.add_child(scroll)
	var column := VBoxContainer.new()
	column.name = "Items"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override(&"separation", 16)
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(column)
	return column
