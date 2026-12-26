extends Control
## The Timings screen of the test app (DV-03): runs DeviceTimings, shows median,
## 95th percentile and maximum of each timed action, and writes them to
## user://timings.txt (docs/testing/strategy.md#timed-actions).

const REPORT_FILE := "user://timings.txt"

@onready var _output: Label = $Scroll/Output
@onready var _timings: DeviceTimings = $DeviceTimings


func _ready() -> void:
	_timings.progressed.connect(_on_progressed)
	_output.text = (
		"%s, %s build\n" % [OS.get_model_name(), "debug" if OS.is_debug_build() else "release"]
	)
	await _timings.run_all()
	var file := FileAccess.open(REPORT_FILE, FileAccess.WRITE)
	if file != null:
		file.store_string(_output.text)
		file.close()
	_output.text += "Done. Saved to %s\n" % REPORT_FILE


func _on_progressed(line: String) -> void:
	_output.text += line + "\n"
