class_name GameLoader
extends Node
## Loads one game scene in the background for Shell
## (docs/architecture/game-loading.md#loading). Emits nothing inside start or cancel,
## and nothing for a cancelled load.

signal loaded(scene: PackedScene)
signal failed(error: GameError)

const CODE := &"load_failed"

## Paths requested from the engine and not yet collected.
var _pending: Array[String] = []
## The path whose result Shell waits for; empty if none.
var _wanted := ""


func _ready() -> void:
	set_process(false)


func start(scene_path: String) -> void:
	if not _wanted.is_empty():
		assert(false, "GameLoader.start while a load is wanted")
		return
	_wanted = scene_path
	if not _pending.has(scene_path):
		if ResourceLoader.load_threaded_request(scene_path) != OK:
			_refused.call_deferred(scene_path)
			return
		_pending.append(scene_path)
	set_process(true)


func cancel() -> void:
	_wanted = ""


func _process(_delta: float) -> void:
	for path: String in _pending.duplicate():
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var result: Resource = null
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			result = ResourceLoader.load_threaded_get(path)
		_pending.erase(path)
		if path != _wanted:
			continue
		_wanted = ""
		var scene := result as PackedScene
		if scene != null:
			loaded.emit(scene)
		else:
			failed.emit(GameError.new(CODE, "%s: not a scene" % path))
	if _pending.is_empty():
		set_process(false)


func _refused(path: String) -> void:
	if path != _wanted:
		return
	_wanted = ""
	failed.emit(GameError.new(CODE, "%s: request refused" % path))
