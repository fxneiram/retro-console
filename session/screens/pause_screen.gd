class_name PauseScreen
extends Screen
## SC-06: the run held safely, opaque, with its four actions
## (docs/design/screens.md#sc-06-pause). Settings opens a cover and keeps the screen.

signal resume_pressed
signal restart_pressed
signal settings_pressed
signal library_pressed

var _score := -1


func setup(score: int) -> void:
	_score = score


func _ready() -> void:
	assert(_score >= 0, "PauseScreen needs setup() before add_child")
	$Middle/Score/Value.text = str(_score)
	$Actions/ResumeButton.pressed.connect(_on_resume_pressed)
	$Actions/RestartButton.pressed.connect(_on_restart_pressed)
	$Actions/SettingsButton.pressed.connect(_on_settings_pressed)
	$Actions/LibraryButton.pressed.connect(_on_library_pressed)
	super()


func handle_back() -> void:
	_on_resume_pressed()


func _on_resume_pressed() -> void:
	resume_pressed.emit()
	_stop_input()


func _on_restart_pressed() -> void:
	restart_pressed.emit()
	_stop_input()


## Opens a cover; the owner restores the input when it closes.
func _on_settings_pressed() -> void:
	settings_pressed.emit()
	_stop_input()


func _on_library_pressed() -> void:
	library_pressed.emit()
	_stop_input()
