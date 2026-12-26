class_name RunOverView
extends Control
## SC-12: "Game over" for 1 s over the empty playfield, before an ad (MO-09). A cut in
## and a cut out, so animated changes nothing.

signal elapsed

const CARD_SECONDS := 1.0

@onready var _timer: Timer = $CardTimer


func _ready() -> void:
	_timer.wait_time = CARD_SECONDS
	_timer.timeout.connect(_on_timeout)
	visible = false


func begin(_animated: bool) -> void:
	visible = true
	_timer.start()


func cancel() -> void:
	_timer.stop()
	visible = false


func _on_timeout() -> void:
	cancel()
	elapsed.emit()
