class_name Settings
extends RefCounted
## The current setting values (docs/architecture/data-models.md#settings).
## Assigning a different valid value updates it, saves and emits changed, in that order.

signal changed(field: StringName)

enum ScreenEffects { FULL, REDUCED, OFF }

const DOCUMENT := &"settings"
const VERSION := 1
const MAX_LEVEL := 10
const DEFAULT_MUSIC := 6
const DEFAULT_EFFECTS := 8
const AUTO := Languages.AUTO
const EFFECT_NAMES: Array[String] = ["full", "reduced", "off"]

var music_level: int:
	get:
		return _values[&"music_level"]
	set(value):
		_assign(&"music_level", value)
var effects_level: int:
	get:
		return _values[&"effects_level"]
	set(value):
		_assign(&"effects_level", value)
var screen_effects: ScreenEffects:
	get:
		return _values[&"screen_effects"]
	set(value):
		_assign(&"screen_effects", value)
var language: StringName:
	get:
		return _values[&"language"]
	set(value):
		_assign(&"language", value)
## The active languages, given at creation. Read-only and not stored.
var languages: Array[StringName]:
	get:
		return _languages.duplicate()
	set(_value):
		assert(false, "languages is read-only")

var _store: LocalStore
var _values := {
	&"music_level": DEFAULT_MUSIC,
	&"effects_level": DEFAULT_EFFECTS,
	&"screen_effects": ScreenEffects.FULL,
	&"language": AUTO,
}
var _languages: Array[StringName] = []


func _init(store: LocalStore, active_languages: Array[StringName]) -> void:
	_store = store
	_languages = active_languages.duplicate()
	_load(_store.read_document(DOCUMENT, VERSION))


func reduced_motion() -> bool:
	return _values[&"screen_effects"] != ScreenEffects.FULL


func _assign(field: StringName, value: Variant) -> void:
	if not _is_valid(field, value):
		assert(false, "invalid value for %s" % field)
		return
	if _values[field] == value:
		return
	_values[field] = value
	_save()
	changed.emit(field)


func _is_valid(field: StringName, value: Variant) -> bool:
	match field:
		&"music_level", &"effects_level":
			return typeof(value) == TYPE_INT and value >= 0 and value <= MAX_LEVEL
		&"screen_effects":
			return typeof(value) == TYPE_INT and value >= 0 and value < EFFECT_NAMES.size()
		&"language":
			var type := typeof(value)
			if type != TYPE_STRING_NAME and type != TYPE_STRING:
				return false
			return StringName(value) == AUTO or _languages.has(StringName(value))
	return false


# An invalid or missing stored value takes its default without affecting the others;
# nothing is written until the next change (FR-SET-004).
func _load(data: Dictionary) -> void:
	for key: StringName in [&"music_level", &"effects_level"]:
		var level: Variant = data.get(String(key))
		if LocalStore.is_integer(level) and int(level) >= 0 and int(level) <= MAX_LEVEL:
			_values[key] = int(level)
	var effects: Variant = data.get("screen_effects")
	if typeof(effects) == TYPE_STRING and EFFECT_NAMES.has(effects):
		_values[&"screen_effects"] = EFFECT_NAMES.find(effects)
	var stored_language: Variant = data.get("language")
	if typeof(stored_language) == TYPE_STRING and _is_valid(&"language", stored_language):
		_values[&"language"] = StringName(stored_language)


func _save() -> void:
	(
		_store
		. write_document(
			DOCUMENT,
			{
				"effects_level": _values[&"effects_level"],
				"language": String(_values[&"language"]),
				"music_level": _values[&"music_level"],
				"screen_effects": EFFECT_NAMES[_values[&"screen_effects"]],
				"version": VERSION,
			}
		)
	)
