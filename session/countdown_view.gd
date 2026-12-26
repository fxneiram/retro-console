class_name CountdownView
extends Control
## SC-07: 2, then 1, one second each, over the frozen playfield (MO-07 of
## docs/design/interactions.md). A Timer child counts, so it runs while the tree is
## paused and ends with the view.

signal number_shown(number: int)
signal elapsed

const FIRST_NUMBER := 2
const STEP_SECONDS := 1.0
const ARRIVAL_SCALE := 1.2
const ARRIVAL_SECONDS := 0.2

var _number := 0
var _animated := false
var _tween: Tween

@onready var _label: Label = $Number
@onready var _timer: Timer = $StepTimer


func _ready() -> void:
	_timer.wait_time = STEP_SECONDS
	_timer.timeout.connect(_on_step)
	visible = false


## Starts again at 2.
func begin(animated: bool) -> void:
	cancel()
	_animated = animated
	visible = true
	_show(FIRST_NUMBER)
	_timer.start()


## Removes the countdown at once; nothing more is emitted.
func cancel() -> void:
	_timer.stop()
	_kill_tween()
	_number = 0
	visible = false


## The number shown, or 0.
func number() -> int:
	return _number


func _on_step() -> void:
	if _number > 1:
		_show(_number - 1)
		return
	cancel()
	elapsed.emit()


func _show(value: int) -> void:
	_number = value
	_label.text = str(value)
	_kill_tween()
	_label.pivot_offset = _label.size / 2.0
	_label.scale = Vector2.ONE
	if _animated:
		_label.scale = Vector2(ARRIVAL_SCALE, ARRIVAL_SCALE)
		_tween = _label.create_tween()
		_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_property(_label, ^"scale", Vector2.ONE, ARRIVAL_SECONDS)
	number_shown.emit(value)


func _kill_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	if _label != null:
		_label.scale = Vector2.ONE
