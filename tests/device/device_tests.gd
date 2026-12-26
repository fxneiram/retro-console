extends Control
## The Tests screen of the test app (DV-01, DV-02): a GutControl that runs the
## replays, the loader cases, the contract tests and the leak check, writes the JUnit
## file to user:// and shows the result (docs/testing/strategy.md#test-app).

const JUNIT_FILE := "user://device_tests.xml"
const PRE_RUN := "res://tests/pre_run.gd"
## The loader cases (TC-NAV-08 to 10) are in the shell tests.
const SCRIPTS: Array[String] = [
	"res://tests/contract/test_replays.gd",
	"res://tests/contract/test_game_contract.gd",
	"res://tests/scene/test_shell.gd",
	"res://tests/scene/test_session_leaks.gd",
]

@onready var _gut_control: Control = $GutControl


func _ready() -> void:
	# GutControl finishes its own setup one frame later.
	await get_tree().process_frame
	await get_tree().process_frame
	_gut_control.call(&"run_tests", options())


## The GUT options of the device run.
static func options() -> Dictionary:
	var config: RefCounted = load("res://addons/gut/gut_config.gd").new()
	var result: Dictionary = config.get(&"options")
	result["dirs"] = []
	result["tests"] = SCRIPTS.duplicate()
	result["prefix"] = "test_"
	result["suffix"] = ".gd"
	result["junit_xml_file"] = JUNIT_FILE
	result["pre_run_script"] = PRE_RUN
	result["failure_error_types"] = ["engine", "gut", "push_error"]
	result["disable_colors"] = true
	result["log_level"] = 1
	return result
