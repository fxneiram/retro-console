class_name DialogPanel
extends Screen
## SC-11: the single form for messages and confirmations (docs/design/screens.md#sc-11-dialog).

signal confirmed
signal cancelled

const WIDTH := 608.0
const BUTTON_HEIGHT := 112.0

var _message := ""
var _confirm_key: StringName
var _cancel_key: StringName


## [param message] is already translated, or a text key; at most 120 characters.
func setup(message: String, confirm_key: StringName, cancel_key: StringName = &"") -> void:
	_message = message
	_confirm_key = confirm_key
	_cancel_key = cancel_key


func _ready() -> void:
	assert(not _confirm_key.is_empty(), "DialogPanel needs setup() before add_child")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(panel)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override(&"separation", 24)
	panel.add_child(column)
	var message := Label.new()
	message.name = "Message"
	message.text = _message
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.custom_minimum_size = Vector2(WIDTH - 48.0, 0)
	column.add_child(message)
	if not _cancel_key.is_empty():
		column.add_child(_button("CancelButton", _cancel_key, _on_cancel))
	var confirm := _button("ConfirmButton", _confirm_key, _on_confirm)
	confirm.theme_type_variation = &"MainButton"
	column.add_child(confirm)
	super()


func handle_back() -> void:
	if _cancel_key.is_empty():
		_on_confirm()
	else:
		_on_cancel()


func _button(node_name: String, key: StringName, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = key
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	button.pressed.connect(action)
	return button


func _on_confirm() -> void:
	confirmed.emit()
	_stop_input()


func _on_cancel() -> void:
	cancelled.emit()
	_stop_input()
