class_name Diagnostics
extends RefCounted
## Counters and recent errors of one installation. Never shown, never sent, and no
## method returns a stored value (docs/services/diagnostics.md, FR-DIAG-001, FR-DIAG-002).

enum RunOutcome { FINISHED, RESTARTED, EXITED, FAILED }
enum AdEvent { REQUESTED, LOADED, LOAD_FAILED, SHOWN, OPEN_FAILED, OPEN_TIMEOUT, CLOSED }

const DOCUMENT := &"diagnostics"
const VERSION := 1
const MAX_COUNTER := 999_999_999
const MAX_GAMES := 32
const MAX_CODES := 32
const MAX_RECENT := 20
const MAX_APP_LENGTH := 16
const MAX_MESSAGE_LENGTH := 200
const OTHER_CODE := "other"
const OUTCOME_KEYS: Array[String] = ["finished", "restarted", "exited", "failed"]
const GAME_KEYS: Array[String] = ["exited", "failed", "finished", "replays", "restarted"]
const AD_KEYS: Array[String] = [
	"requested", "loaded", "load_failed", "shown", "open_failed", "open_timeout", "closed"
]

var _store: LocalStore
var _app_version: String
var _ticks_msec: Callable
var _unix_seconds: Callable

var _ads: Dictionary[String, int] = {}
var _errors: Dictionary[String, int] = {}
var _games: Dictionary[String, Dictionary] = {}
var _recent: Array[Dictionary] = []
var _foreground_seconds := 0
var _processes := 0

var _process_counted := false
var _latest_entry_in_process := false
var _foreground := true
var _foreground_since := 0
## Foreground time not yet stored, in milliseconds.
var _foreground_ms := 0


func _init(
	store: LocalStore, app_version: String, ticks_msec: Callable, unix_seconds: Callable
) -> void:
	_store = store
	_app_version = app_version.left(MAX_APP_LENGTH)
	_ticks_msec = ticks_msec
	_unix_seconds = unix_seconds
	_foreground_since = _ticks_msec.call()
	_reset_counts()
	_load(_store.read_document(DOCUMENT, VERSION))


func set_foreground(active: bool) -> void:
	if active == _foreground:
		return
	if not active:
		_add_foreground_time()
	else:
		_foreground_since = _ticks_msec.call()
	_foreground = active


func run_ended(game_id: StringName, outcome: RunOutcome) -> void:
	if _count_game(game_id, OUTCOME_KEYS[outcome]):
		_save()


func replay_chosen(game_id: StringName) -> void:
	_count_game(game_id, "replays")


func ad_event(event: AdEvent) -> void:
	var key := AD_KEYS[event]
	_ads[key] = _bump(_ads[key])


func record_error(code: StringName, message: String) -> void:
	var text := message.left(MAX_MESSAGE_LENGTH)
	var key := _error_key(code)
	_errors[key] = _bump(_errors.get(key, 0))
	if _latest_entry_in_process and not _recent.is_empty():
		var latest: Dictionary = _recent[_recent.size() - 1]
		if latest["code"] == String(code) and latest["message"] == text:
			latest["count"] = _bump(latest["count"])
			return
	(
		_recent
		. append(
			{
				"app": _app_version,
				"code": String(code),
				"count": 1,
				"message": text,
				"time": int(_unix_seconds.call()),
			}
		)
	)
	while _recent.size() > MAX_RECENT:
		_recent.remove_at(0)
	_latest_entry_in_process = true
	if OS.is_debug_build():
		print("Diagnostics: %s %s" % [code, text])
	_save()


## Empties memory, then deletes the files. Counting begins again at 0.
func erase_all() -> bool:
	_reset_counts()
	_process_counted = false
	_latest_entry_in_process = false
	_foreground_ms = 0
	_foreground_since = _ticks_msec.call()
	return _store.erase_document(DOCUMENT)


func _reset_counts() -> void:
	_ads.clear()
	for key in AD_KEYS:
		_ads[key] = 0
	_errors.clear()
	_games.clear()
	_recent.clear()
	_foreground_seconds = 0
	_processes = 0


func _count_game(game_id: StringName, key: String) -> bool:
	var id := String(game_id)
	if not _games.has(id):
		if _games.size() >= MAX_GAMES:
			return false
		_games[id] = _new_game()
	var counters: Dictionary = _games[id]
	counters[key] = _bump(counters[key])
	return true


func _error_key(code: StringName) -> String:
	var key := String(code)
	if _errors.has(key) or _errors.size() < MAX_CODES:
		return key
	return OTHER_CODE


func _add_foreground_time() -> void:
	var now: int = _ticks_msec.call()
	_foreground_ms += maxi(now - _foreground_since, 0)
	_foreground_since = now


func _save() -> void:
	if _foreground:
		_add_foreground_time()
	var whole := _foreground_ms / 1000
	_foreground_ms -= whole * 1000
	_foreground_seconds = mini(_foreground_seconds + whole, MAX_COUNTER)
	if not _process_counted:
		_process_counted = true
		_processes = _bump(_processes)
	_store.write_document(DOCUMENT, _document())


func _document() -> Dictionary:
	var games := {}
	for id: String in _games:
		games[id] = _games[id].duplicate()
	var recent := []
	for entry in _recent:
		recent.append(entry.duplicate())
	return {
		"ads": _ads.duplicate(),
		"errors": _errors.duplicate(),
		"foreground_seconds": _foreground_seconds,
		"games": games,
		"processes": _processes,
		"recent": recent,
		"version": VERSION,
	}


# An invalid counter becomes 0 and an invalid entry is dropped. Nothing is reported.
func _load(data: Dictionary) -> void:
	_foreground_seconds = _counter(data.get("foreground_seconds"))
	_processes = _counter(data.get("processes"))
	var ads: Variant = data.get("ads")
	if typeof(ads) == TYPE_DICTIONARY:
		for key in AD_KEYS:
			_ads[key] = _counter(ads.get(key))
	var errors: Variant = data.get("errors")
	if typeof(errors) == TYPE_DICTIONARY:
		for code: Variant in errors:
			var valid_key: bool = code == OTHER_CODE or LocalStore.is_identifier(code)
			if valid_key and _errors.size() < MAX_CODES + 1:
				_errors[str(code)] = _counter(errors[code])
	var games: Variant = data.get("games")
	if typeof(games) == TYPE_DICTIONARY:
		for id: Variant in games:
			if not LocalStore.is_identifier(id) or _games.size() >= MAX_GAMES:
				continue
			var stored: Variant = games[id]
			var counters := _new_game()
			if typeof(stored) == TYPE_DICTIONARY:
				for key in GAME_KEYS:
					counters[key] = _counter(stored.get(key))
			_games[str(id)] = counters
	var recent: Variant = data.get("recent")
	if typeof(recent) == TYPE_ARRAY:
		for entry: Variant in recent:
			if _is_valid_entry(entry):
				_recent.append(_clean_entry(entry))
		while _recent.size() > MAX_RECENT:
			_recent.remove_at(0)


func _is_valid_entry(entry: Variant) -> bool:
	if typeof(entry) != TYPE_DICTIONARY:
		return false
	var item: Dictionary = entry
	return (
		typeof(item.get("app")) == TYPE_STRING
		and LocalStore.is_identifier(item.get("code"))
		and LocalStore.is_integer(item.get("count"))
		and float(item.get("count")) >= 1.0
		and typeof(item.get("message")) == TYPE_STRING
		and LocalStore.is_integer(item.get("time"))
		and float(item.get("time")) >= 0.0
	)


func _clean_entry(item: Dictionary) -> Dictionary:
	return {
		"app": str(item["app"]).left(MAX_APP_LENGTH),
		"code": str(item["code"]),
		"count": mini(int(item["count"]), MAX_COUNTER),
		"message": str(item["message"]).left(MAX_MESSAGE_LENGTH),
		"time": int(item["time"]),
	}


static func _counter(value: Variant) -> int:
	if not LocalStore.is_integer(value) or float(value) < 0.0:
		return 0
	return mini(int(value), MAX_COUNTER)


static func _bump(value: int) -> int:
	return mini(value + 1, MAX_COUNTER)


static func _new_game() -> Dictionary:
	var counters := {}
	for key in GAME_KEYS:
		counters[key] = 0
	return counters
