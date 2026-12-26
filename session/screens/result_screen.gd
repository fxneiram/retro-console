class_name ResultScreen
extends Screen
## SC-08: score, record and the two actions after a run
## (docs/design/screens.md#sc-08-result). Input waits for the guard of 0.5 s.

signal play_again_pressed
signal library_pressed

const GUARD_SECONDS := 0.5
## MO-10: the new-record symbol rises 16 u in 300 ms.
const RISE_U := 16.0
const RISE_SECONDS := 0.3

var _definition: GameDefinition
var _result: GameResult
var _record: RecordView


func setup(definition: GameDefinition, result: GameResult, record_view: RecordView) -> void:
	_definition = definition
	_result = result
	_record = record_view


func _ready() -> void:
	assert(_result != null and _record != null, "ResultScreen needs setup() before add_child")
	$TopBar/Title.text = _definition.title
	$Middle/Score.text = str(_result.score)
	$Middle/NewBest.visible = _record.is_new
	var has_record := _record.best != Records.NO_RECORD
	$Middle/Record/Label.visible = has_record
	$Middle/Record/Value.visible = has_record
	$Middle/Record/Value.text = str(_record.best)
	$Middle/Record/NoRecord.visible = not has_record
	var rows: Array[Node] = $Middle/Details.get_children()
	for i in rows.size():
		var row := rows[i] as Control
		row.visible = i < _result.details.size()
		if row.visible:
			(row.get_node(^"Label") as Label).text = _result.details[i].label_key
			(row.get_node(^"Value") as Label).text = _result.details[i].value
	$Actions/PlayAgainButton.pressed.connect(_on_play_again_pressed)
	$Actions/LibraryButton.pressed.connect(_on_library_pressed)
	if _record.is_new and animated:
		# The symbol lies in a plain holder, so that no container moves it back.
		var symbol: Control = $Middle/NewBest/SymbolHolder/Symbol
		symbol.position.y = RISE_U
		var tween := symbol.create_tween()
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(symbol, ^"position:y", 0.0, RISE_SECONDS)
	super()


func handle_back() -> void:
	_on_library_pressed()


func _input_delay_seconds() -> float:
	return GUARD_SECONDS


## During the guard the buttons look disabled (state *guard* of SC-08).
func _input_changed(accepts: bool) -> void:
	$Actions/PlayAgainButton.disabled = not accepts
	$Actions/LibraryButton.disabled = not accepts


func _on_play_again_pressed() -> void:
	play_again_pressed.emit()
	_stop_input()


func _on_library_pressed() -> void:
	library_pressed.emit()
	_stop_input()
