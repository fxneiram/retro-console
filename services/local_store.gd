class_name LocalStore
extends RefCounted
## The one owner of file access. Knows document names, files, version numbers and
## whether writing succeeded, never what a value means
## (docs/services/persistence.md, ADR-0008). All calls are synchronous.

## Emitted as the last action of a call, once per process for each document and code.
signal failed(document: StringName, error: GameError)

const MAX_FILE_BYTES := 65_536
const MAX_REPORTS := 6
const READ_CODE := &"storage_read"
const WRITE_CODE := &"storage_write"
const IDENTIFIER := "^[a-z][a-z0-9_]{0,31}$"

var _directory: String
## Per document: the main file may become the backup.
var _main_is_good: Dictionary[StringName, bool] = {}
## Per document: the file belongs to a newer app version.
var _locked: Dictionary[StringName, bool] = {}
var _at_risk: Dictionary[StringName, bool] = {}
var _reported: Array[GameError] = []
var _reported_keys: Dictionary[String, bool] = {}

static var _identifier: RegEx = RegEx.create_from_string(IDENTIFIER)


## [param directory] is "user://"; tests pass another one.
func _init(directory: String) -> void:
	_directory = directory


## The first usable copy, or an empty dictionary: the owner then uses its defaults.
## [param version] is the newest version the owner understands.
func read_document(document: StringName, version: int) -> Dictionary:
	var main := _path(document, "")
	var main_exists := FileAccess.file_exists(main)
	var any_exists := main_exists
	for suffix: String in ["", ".tmp", ".bak"]:
		var path := _path(document, suffix)
		if not FileAccess.file_exists(path):
			continue
		any_exists = true
		var data := _usable(path)
		if data.is_empty():
			continue
		if int(data["version"]) > version:
			_locked[document] = true
			_at_risk[document] = true
			_report(document, READ_CODE, "%s: newer version" % document)
			return {}
		if suffix == "":
			_main_is_good[document] = true
		elif suffix == ".tmp":
			if _rename(document + ".json.tmp", document + ".json"):
				_main_is_good[document] = true
			if main_exists:
				_report(document, READ_CODE, "%s: used tmp" % document)
		else:
			_report(document, READ_CODE, "%s: used bak" % document)
		return data
	if any_exists:
		_at_risk[document] = true
		_report(document, READ_CODE, "%s: no usable copy" % document)
	return {}


## Writes [param data], which already contains its version. True only when the new
## main file is in place.
func write_document(document: StringName, data: Dictionary) -> bool:
	if _locked.get(document, false):
		return _write_failed(document, "locked")
	var text := JSON.stringify(data, "\t")
	var tmp_name := document + ".json.tmp"
	var tmp := _path(document, ".tmp")
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return _write_failed(document, "cannot open tmp")
	file.store_string(text)
	file.close()
	# Reading back is the only reliable detection of a full disk.
	if FileAccess.get_file_as_string(tmp) != text:
		_remove(tmp_name)
		return _write_failed(document, "verify failed")
	if _main_is_good.get(document, false):
		if not _rename(document + ".json", document + ".json.bak"):
			return _write_failed(document, "backup rename failed")
		_main_is_good[document] = false
	if not _rename(tmp_name, document + ".json"):
		return _write_failed(document, "rename failed")
	_main_is_good[document] = true
	return true


## Deletes all copies, .tmp, .bak and main in that order. True when none is left.
## A failure is reported but does not put the document at risk.
func erase_document(document: StringName) -> bool:
	for suffix: String in [".tmp", ".bak", ""]:
		var name := document + ".json" + suffix
		if FileAccess.file_exists(_directory.path_join(name)) and not _remove(name):
			_report(document, WRITE_CODE, "%s: erase failed" % document)
			return false
	_main_is_good[document] = false
	_locked[document] = false
	return true


## True once a write failed, no copy of an existing document was usable, or the
## document is locked. Never returns to false in the same process.
func is_at_risk(document: StringName) -> bool:
	return _at_risk.get(document, false)


## The errors emitted so far, at most six.
func reported_failures() -> Array[GameError]:
	return _reported.duplicate()


## True for an integer, and for a finite float without a fractional part. Godot's
## JSON parser returns every number as a float.
static func is_integer(value: Variant) -> bool:
	if typeof(value) == TYPE_INT:
		return true
	if typeof(value) == TYPE_FLOAT:
		var number: float = value
		return is_finite(number) and number == floorf(number)
	return false


## True for an identifier: a game ID, an error code or a cue name
## (docs/architecture/data-models.md#general-rules).
static func is_identifier(value: Variant) -> bool:
	var type := typeof(value)
	if type != TYPE_STRING and type != TYPE_STRING_NAME:
		return false
	return _identifier.search(str(value)) != null


func _usable(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_FILE_BYTES:
		return {}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	if json.parse(text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = json.data
	var version: Variant = data.get("version")
	if not is_integer(version) or float(version) < 1.0:
		return {}
	return data


func _write_failed(document: StringName, situation: String) -> bool:
	_at_risk[document] = true
	_report(document, WRITE_CODE, "%s: %s" % [document, situation])
	return false


func _report(document: StringName, code: StringName, message: String) -> void:
	var key := "%s/%s" % [document, code]
	if _reported_keys.has(key):
		return
	_reported_keys[key] = true
	var error := GameError.new(code, message)
	if _reported.size() < MAX_REPORTS:
		_reported.append(error)
	failed.emit(document, error)


func _path(document: StringName, suffix: String) -> String:
	return _directory.path_join(document + ".json" + suffix)


# DirAccess.open(directory).rename, not rename_absolute, which takes another path
# on Android.
func _rename(from: String, to: String) -> bool:
	var dir := DirAccess.open(_directory)
	return dir != null and dir.rename(from, to) == OK


func _remove(name: String) -> bool:
	var dir := DirAccess.open(_directory)
	return dir != null and dir.remove(name) == OK
