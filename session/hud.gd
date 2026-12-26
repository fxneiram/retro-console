class_name Hud
extends HBoxContainer
## The top bar of SC-05: score, the game's status and the pause button
## (docs/design/screens.md#sc-05-play). A copy of the values for display only.

signal pause_pressed

@onready var _score_value: Label = $ScoreView/Value
@onready var _status_view: Control = $StatusView
@onready var _status_label: Label = $StatusView/Label
@onready var _status_value: Label = $StatusView/Value


func _ready() -> void:
	$PauseButton.pressed.connect(pause_pressed.emit)


## Score 0 and no status, for a new run.
func clear() -> void:
	set_score(0)
	_status_label.text = ""
	_status_value.text = ""
	_status_view.modulate.a = 0.0


func set_score(score: int) -> void:
	_score_value.text = str(score)


func set_status(label_key: StringName, value: String) -> void:
	_status_label.text = label_key
	_status_value.text = value
	_status_view.modulate.a = 1.0


func score_text() -> String:
	return _score_value.text


func status_text() -> String:
	return "%s %s" % [_status_label.text, _status_value.text]
