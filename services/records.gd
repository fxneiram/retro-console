class_name Records
extends RefCounted
## The best score of each game, kept on the device
## (docs/architecture/data-models.md#records, FR-REC-001 to FR-REC-005).

signal changed

const NO_RECORD := -1
const DOCUMENT := &"records"
const VERSION := 1
const MIN_STORED := 1

var _store: LocalStore
var _best: Dictionary[String, int] = {}


func _init(store: LocalStore) -> void:
	_store = store
	_load(_store.read_document(DOCUMENT, VERSION))


func best(game_id: StringName) -> int:
	return _best.get(String(game_id), NO_RECORD)


## A score is a new record if it is greater than max(best, 0). Never fails: if saving
## fails, the value stays in memory and LocalStore reports it.
func submit(game_id: StringName, score: int) -> RecordView:
	var previous := best(game_id)
	if score <= maxi(previous, 0):
		return RecordView.new(previous, false)
	_best[String(game_id)] = score
	_save()
	changed.emit()
	return RecordView.new(score, true)


## Empties memory first, then storage. False: erased in memory only.
func erase_all() -> bool:
	_best.clear()
	var erased := _store.erase_document(DOCUMENT)
	changed.emit()
	return erased


func _load(data: Dictionary) -> void:
	var stored: Variant = data.get("best")
	if typeof(stored) != TYPE_DICTIONARY:
		return
	var entries: Dictionary = stored
	# An entry for an unknown game is kept, so a game missing from one version
	# keeps its record.
	for key: Variant in entries:
		var value: Variant = entries[key]
		if not LocalStore.is_identifier(key) or not LocalStore.is_integer(value):
			continue
		var score := int(value)
		if score >= MIN_STORED and score <= GameResult.MAX_SCORE:
			_best[str(key)] = score


func _save() -> void:
	var entries := {}
	for key: String in _best:
		entries[key] = _best[key]
	_store.write_document(DOCUMENT, {"best": entries, "version": VERSION})
