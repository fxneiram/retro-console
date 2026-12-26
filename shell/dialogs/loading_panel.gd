class_name LoadingPanel
extends Screen
## SC-03: shows that a tap was accepted, after 300 ms
## (docs/design/screens.md#sc-03-loading-indicator).

signal cancelled

const DELAY_SECONDS := 0.3
const WIDTH := 608.0

var _title := ""


## [param title] is the game's proper name, which is not translated.
func setup(title: String) -> void:
	_title = title


func _ready() -> void:
	assert(not _title.is_empty(), "LoadingPanel needs setup() before add_child")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(WIDTH, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.visible = false
	add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var loading := Label.new()
	loading.name = "Loading"
	loading.text = "UI_LOADING"
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(loading)
	var title := Label.new()
	title.name = "Title"
	title.text = _title
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var timer := Timer.new()
	timer.name = "ShowTimer"
	timer.one_shot = true
	timer.wait_time = DELAY_SECONDS
	timer.timeout.connect(func() -> void: panel.visible = true)
	add_child(timer)
	timer.start()
	super()


func handle_back() -> void:
	cancelled.emit()
	_stop_input()
