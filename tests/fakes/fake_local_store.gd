class_name FakeLocalStore
extends LocalStore
## LocalStore in memory, which can be told to fail (docs/testing/strategy.md).

var documents: Dictionary[StringName, Dictionary] = {}
var writes: Dictionary[StringName, int] = {}
var fail_writes := false
var fail_erase := false


func _init() -> void:
	super("user://tests/fake_local_store_unused")


func read_document(document: StringName, _version: int) -> Dictionary:
	return documents.get(document, {}).duplicate(true)


func write_document(document: StringName, data: Dictionary) -> bool:
	writes[document] = writes.get(document, 0) + 1
	if fail_writes:
		return false
	documents[document] = data.duplicate(true)
	return true


func erase_document(document: StringName) -> bool:
	if fail_erase:
		return false
	documents.erase(document)
	return true
