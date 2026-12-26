extends Control
## The menu of the test app (docs/testing/strategy.md#test-app): Tests runs the GUT
## set of DV-01 and DV-02, Timings the timed actions of DV-03.

const TESTS := "res://tests/device/device_tests.tscn"
const TIMINGS := "res://tests/device/timings.tscn"


func _ready() -> void:
	$Buttons/TestsButton.pressed.connect(_open.bind(TESTS))
	$Buttons/TimingsButton.pressed.connect(_open.bind(TIMINGS))


func _open(path: String) -> void:
	get_tree().change_scene_to_file(path)
