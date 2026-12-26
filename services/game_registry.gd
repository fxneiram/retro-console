class_name GameRegistry
extends RefCounted
## The valid game definitions, in list order (docs/architecture/game-loading.md).
## Checks everything that costs no loading of a game; an invalid entry is excluded
## alone (FR-LIB-005).

const CODE := &"registry_entry"
const MAX_TITLE_LENGTH := 13
const MAX_SOUND_CUES := 16
const ICON_SIZE := Vector2i(480, 480)

var _definitions: Array[GameDefinition] = []
var _by_id: Dictionary[StringName, GameDefinition] = {}
var _rejected: Array[GameError] = []


## Once, by App.
func load_definitions(paths: Array[String]) -> void:
	for path in paths:
		var definition := _load(path)
		if definition == null:
			continue
		var fault := _first_fault(definition)
		if fault.is_empty() and _by_id.has(definition.id):
			fault = "id is already registered"
		if not fault.is_empty():
			_reject(path, fault)
			continue
		_definitions.append(definition)
		_by_id[definition.id] = definition


## The valid definitions in list order. Read-only.
func all() -> Array[GameDefinition]:
	return _definitions.duplicate()


## Null if unknown.
func find(id: StringName) -> GameDefinition:
	return _by_id.get(id)


## One error with code registry_entry for each excluded entry.
func rejected() -> Array[GameError]:
	return _rejected.duplicate()


func _load(path: String) -> GameDefinition:
	if not ResourceLoader.exists(path):
		_reject(path, "file is missing")
		return null
	var definition := ResourceLoader.load(path) as GameDefinition
	if definition == null:
		_reject(path, "not a GameDefinition")
	return definition


func _first_fault(definition: GameDefinition) -> String:
	if not LocalStore.is_identifier(definition.id):
		return "id"
	var title_length := definition.title.length()
	if title_length < 1 or title_length > MAX_TITLE_LENGTH:
		return "title"
	for field: StringName in [&"genre_key", &"goal_key", &"controls_key"]:
		if StringName(definition.get(field)).is_empty():
			return field
	if definition.icon == null or definition.icon.get_size() != Vector2(ICON_SIZE):
		return "icon"
	var scene := definition.scene_path
	if not scene.begins_with("res://") or not scene.ends_with(".tscn"):
		return "scene_path"
	if not ResourceLoader.exists(scene):
		return "scene_path: scene is missing"
	var cues := definition.sound_cues
	if cues.size() > MAX_SOUND_CUES:
		return "sound_cues"
	var seen: Dictionary[StringName, bool] = {}
	for cue in cues:
		if not LocalStore.is_identifier(cue) or seen.has(cue):
			return "sound_cues"
		seen[cue] = true
	return ""


func _reject(path: String, fault: String) -> void:
	_rejected.append(GameError.new(CODE, "%s: %s" % [path, fault]))
