class_name ReadyScreen
extends Screen
## SC-04: goal, controls and record before the first run (docs/design/screens.md#sc-04-ready).

signal play_pressed
signal library_pressed

var _definition: GameDefinition
var _best := Records.NO_RECORD


func setup(definition: GameDefinition, best_score: int) -> void:
	_definition = definition
	_best = best_score


func _ready() -> void:
	assert(_definition != null, "ReadyScreen needs setup() before add_child")
	$TopBar/Title.text = _definition.title
	$Middle/Icon.texture = _definition.icon
	$Middle/Goal.text = _definition.goal_key
	$Middle/Controls.text = _definition.controls_key
	var has_record := _best != Records.NO_RECORD
	$Middle/Record/Label.visible = has_record
	$Middle/Record/Value.visible = has_record
	$Middle/Record/Value.text = str(_best)
	$Middle/Record/NoRecord.visible = not has_record
	$TopBar/LibraryButton.pressed.connect(_on_library_pressed)
	$Actions/PlayButton.pressed.connect(_on_play_pressed)
	super()


func handle_back() -> void:
	_on_library_pressed()


func _on_play_pressed() -> void:
	play_pressed.emit()
	_stop_input()


func _on_library_pressed() -> void:
	library_pressed.emit()
	_stop_input()
