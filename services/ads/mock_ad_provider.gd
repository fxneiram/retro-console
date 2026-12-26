class_name MockAdProvider
extends AdProvider
## Scripted outcomes, no plugin and no network. Used on the desktop and in every
## automated test; shows nothing (docs/services/advertising.md#mockadprovider).

enum Outcome { SUCCEED, FAIL, SILENT }

## The status before the update of this process, as left by the previous session.
var status := ConsentStatus.UNKNOWN
var status_after_update := ConsentStatus.NOT_REQUIRED
var status_after_form := ConsentStatus.OBTAINED
var status_after_privacy := ConsentStatus.OBTAINED
var privacy_entry := true
## From an operation, the name of a method or close_ad, to its outcome. Empty: every
## operation succeeds.
var outcomes: Dictionary[StringName, Outcome] = {}
var delay_frames := 1
## The methods called, in order. Read by tests.
var calls: Array[StringName] = []

var _has_ad := false
## Rises when an ad or a load is given up, so that its late result is dropped.
var _ad_generation := 0
var _pending: Array[Array] = []


func update_consent() -> void:
	_call(&"update_consent")
	match _outcome(&"update_consent"):
		Outcome.SUCCEED:
			_later(
				func() -> void:
					status = status_after_update
					consent_updated.emit(true)
			)
		Outcome.FAIL:
			_later(consent_updated.emit.bind(false))


func consent_status() -> ConsentStatus:
	return status


func privacy_options_required() -> bool:
	return privacy_entry


func load_consent_form() -> void:
	_call(&"load_consent_form")
	match _outcome(&"load_consent_form"):
		Outcome.SUCCEED:
			_later(consent_form_loaded.emit.bind(true))
		Outcome.FAIL:
			_later(consent_form_loaded.emit.bind(false))


func show_consent_form() -> void:
	_call(&"show_consent_form")
	match _outcome(&"show_consent_form"):
		Outcome.SUCCEED:
			_later(
				func() -> void:
					status = status_after_form
					consent_form_closed.emit(true)
			)
		Outcome.FAIL:
			_later(consent_form_closed.emit.bind(false))


func show_privacy_options() -> void:
	_call(&"show_privacy_options")
	match _outcome(&"show_privacy_options"):
		Outcome.SUCCEED:
			_later(
				func() -> void:
					status = status_after_privacy
					privacy_options_closed.emit(true)
			)
		Outcome.FAIL:
			_later(privacy_options_closed.emit.bind(false))


func initialize() -> void:
	_call(&"initialize")
	match _outcome(&"initialize"):
		Outcome.SUCCEED:
			_later(initialized.emit.bind(true))
		Outcome.FAIL:
			_later(initialized.emit.bind(false))


func load_ad() -> void:
	_call(&"load_ad")
	_give_up_ad()
	var generation := _ad_generation
	match _outcome(&"load_ad"):
		Outcome.SUCCEED:
			_later_for_ad(
				generation,
				func() -> void:
					_has_ad = true
					ad_loaded.emit()
			)
		Outcome.FAIL:
			_later_for_ad(generation, ad_load_failed.emit.bind("mock: no fill"))


func show_ad() -> void:
	_call(&"show_ad")
	var generation := _ad_generation
	if not _has_ad:
		_later(ad_open_failed.emit.bind("mock: no ad"))
		return
	match _outcome(&"show_ad"):
		Outcome.SUCCEED:
			_later_for_ad(generation, _open.bind(generation))
		Outcome.FAIL:
			_later_for_ad(generation, ad_open_failed.emit.bind("mock: open failed"))


func release_ad() -> void:
	_call(&"release_ad")
	_give_up_ad()


func _open(generation: int) -> void:
	ad_opened.emit()
	if _outcome(&"close_ad") != Outcome.SILENT:
		_later_for_ad(generation, ad_closed.emit)


func _process(_delta: float) -> void:
	var due: Array[Callable] = []
	for entry: Array in _pending:
		entry[0] -= 1
		if entry[0] <= 0:
			due.append(entry[1])
	_pending = _pending.filter(func(entry: Array) -> bool: return entry[0] > 0)
	for action in due:
		action.call()


func _give_up_ad() -> void:
	_has_ad = false
	_ad_generation += 1


func _call(method: StringName) -> void:
	calls.append(method)


func _outcome(operation: StringName) -> Outcome:
	return outcomes.get(operation, Outcome.SUCCEED)


func _later(action: Callable) -> void:
	_pending.append([maxi(delay_frames, 1), action])


func _later_for_ad(generation: int, action: Callable) -> void:
	_later(
		func() -> void:
			if generation == _ad_generation:
				action.call()
	)
