class_name SettingSelector
extends VBoxContainer
## One item of SC-09: label, previous button, value and next button
## (docs/design/screens.md#sc-09-settings). At each end the matching button is disabled.

signal value_changed(index: int)

const SIZE := Vector2(672, 176)
const BUTTON := Vector2(112, 112)
const ICON_WIDTH := ShellLayout.ICON_WIDTH

var index := 0
var _label_key: StringName
var _options := PackedStringArray()
var _previous: Button
var _next: Button
var _value: Label


func setup(label_key: StringName, options: PackedStringArray, start_index: int) -> void:
	_label_key = label_key
	_options = options
	index = start_index


func _ready() -> void:
	assert(not _options.is_empty(), "SettingSelector needs setup() before add_child")
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.name = "Label"
	label.text = _label_key
	add_child(label)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_previous = _symbol_button("PreviousButton", "res://shared/icons/previous.png", -1)
	row.add_child(_previous)
	_value = Label.new()
	_value.name = "Value"
	_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_value.theme_type_variation = &"ValueLabel"
	row.add_child(_value)
	_next = _symbol_button("NextButton", "res://shared/icons/next.png", 1)
	row.add_child(_next)
	_show()


func _symbol_button(node_name: String, icon_path: String, step: int) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = BUTTON
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"SymbolButton"
	button.add_theme_constant_override(&"icon_max_width", ICON_WIDTH)
	button.icon = load(icon_path)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(_step.bind(step))
	return button


func _step(step: int) -> void:
	var new_index := clampi(index + step, 0, _options.size() - 1)
	if new_index == index:
		return
	index = new_index
	_show()
	value_changed.emit(index)


func _show() -> void:
	_value.text = _options[index]
	_previous.disabled = index == 0
	_next.disabled = index == _options.size() - 1
