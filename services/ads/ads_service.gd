class_name AdsService
extends Node
## States, retries and history of advertising; the only ad object the rest of the app
## knows (docs/services/advertising.md#adsservice). Retries happen only in the upkeep
## at the end of run_finished, never during play and without a background timer.

signal consent_form_ready
signal privacy_options_finished(success: bool)
## The ad closed, did not open or exceeded its limit. Once for each true show_ad.
signal ad_finished

enum State {
	OFF,
	CONSENT,
	FORM_LOADING,
	FORM_READY,
	FORM_OPEN,
	STARTING,
	LOADING,
	READY,
	SHOWING,
	EMPTY,
	WAITING,
}

const OPEN_LIMIT_SECONDS := 1.0
const UPKEEP_INTERVAL_MSEC := 60_000

var _provider: AdProvider
var _diagnostics: Diagnostics
var _ticks_msec: Callable
var _unix_seconds: Callable
var _open_limit: Timer

var _state := State.OFF
var _update_ended := false
var _update_succeeded := false
var _form_opened := false
var _initialized := false
var _runs := 0
var _any_ad_shown := false
var _last_ad_msec := 0
## Time of play of the finished runs counted in _runs.
var _played_msec := 0
var _loaded_at := 0
var _attempted := false
var _last_attempt_msec := 0


func setup(
	provider: AdProvider, diagnostics: Diagnostics, ticks_msec: Callable, unix_seconds: Callable
) -> void:
	_provider = provider
	_diagnostics = diagnostics
	_ticks_msec = ticks_msec
	_unix_seconds = unix_seconds
	_last_ad_msec = _now()
	_open_limit = Timer.new()
	_open_limit.one_shot = true
	_open_limit.wait_time = OPEN_LIMIT_SECONDS
	_open_limit.timeout.connect(_on_open_limit)
	add_child(_open_limit)
	_provider.consent_updated.connect(_on_consent_updated)
	_provider.consent_form_loaded.connect(_on_consent_form_loaded)
	_provider.consent_form_closed.connect(_on_consent_form_closed)
	_provider.privacy_options_closed.connect(_on_privacy_options_closed)
	_provider.initialized.connect(_on_initialized)
	_provider.ad_loaded.connect(_on_ad_loaded)
	_provider.ad_load_failed.connect(_on_ad_load_failed)
	_provider.ad_opened.connect(_on_ad_opened)
	_provider.ad_closed.connect(_on_ad_closed)
	_provider.ad_open_failed.connect(_on_ad_open_failed)


## Contacts the provider for the first time. A second call does nothing.
func begin() -> void:
	if _state != State.OFF:
		return
	_update_consent()


## Counts one valid result and its time of play, takes the decision, then does the
## upkeep. True only for ALLOW.
func run_finished(played_msec: int = 0) -> bool:
	_runs += 1
	_played_msec += maxi(played_msec, 0)
	var allowed := _decide() == AdPolicy.Decision.ALLOW
	_upkeep()
	return allowed


## True: the ad was requested and exactly one ad_finished follows, never inside this
## call. False: nothing happens.
func show_ad() -> bool:
	if _state != State.READY or _decide() != AdPolicy.Decision.ALLOW:
		return false
	_any_ad_shown = true
	_state = State.SHOWING
	_open_limit.start()
	_provider.show_ad()
	return true


func is_consent_form_ready() -> bool:
	return _state == State.FORM_READY


func present_consent_form() -> void:
	if _state != State.FORM_READY:
		return
	_form_opened = true
	_state = State.FORM_OPEN
	_provider.show_consent_form()


## False only if the provider has said that no entry is needed.
func privacy_options_required() -> bool:
	return _provider.privacy_options_required()


func open_privacy_options() -> void:
	_provider.show_privacy_options()


func _decide() -> AdPolicy.Decision:
	var has_ad := _state == State.READY and AdPolicy.is_fresh(_ad_age())
	return AdPolicy.decide(
		_permitted(), _runs, _any_ad_shown, _now() - _last_ad_msec, has_ad, _played_msec
	)


func _permitted() -> bool:
	var status := _provider.consent_status()
	var allowed := (
		status == AdProvider.ConsentStatus.NOT_REQUIRED
		or status == AdProvider.ConsentStatus.OBTAINED
	)
	return allowed and _update_ended


func _resolve() -> void:
	if _permitted():
		if _initialized:
			_fill()
		else:
			_attempt()
			_state = State.STARTING
			_provider.initialize()
	elif (
		_provider.consent_status() == AdProvider.ConsentStatus.REQUIRED
		and _update_succeeded
		and not _form_opened
	):
		_attempt()
		_state = State.FORM_LOADING
		_provider.load_consent_form()
	else:
		_state = State.WAITING


# FR-ADS-005 is enforced here: load_ad is never called without permission.
func _fill() -> void:
	if not _permitted():
		_state = State.WAITING
		return
	_attempt()
	_state = State.LOADING
	_diagnostics.ad_event(Diagnostics.AdEvent.REQUESTED)
	_provider.load_ad()


func _end() -> void:
	_open_limit.stop()
	_last_ad_msec = _now()
	_runs = 0
	_played_msec = 0


func _upkeep() -> void:
	if not _attempted or _now() - _last_attempt_msec < UPKEEP_INTERVAL_MSEC:
		return
	match _state:
		State.WAITING, State.CONSENT, State.FORM_LOADING, State.STARTING:
			_update_consent()
		State.EMPTY, State.LOADING:
			_fill()
		State.READY:
			if not AdPolicy.is_fresh(_ad_age()):
				_provider.release_ad()
				_fill()


func _update_consent() -> void:
	_attempt()
	_state = State.CONSENT
	_provider.update_consent()


func _attempt() -> void:
	_attempted = true
	_last_attempt_msec = _now()


func _now() -> int:
	return _ticks_msec.call()


func _ad_age() -> int:
	return int(_unix_seconds.call()) - _loaded_at


func _on_consent_updated(success: bool) -> void:
	if _state != State.CONSENT:
		return
	_update_ended = true
	_update_succeeded = success
	_resolve()


func _on_consent_form_loaded(success: bool) -> void:
	if _state != State.FORM_LOADING:
		return
	if success:
		_state = State.FORM_READY
		consent_form_ready.emit()
	else:
		_state = State.WAITING


func _on_consent_form_closed(_success: bool) -> void:
	if _state == State.FORM_OPEN:
		_resolve()


func _on_initialized(success: bool) -> void:
	if _state != State.STARTING:
		return
	if success:
		_initialized = true
		_fill()
	else:
		_state = State.WAITING


func _on_ad_loaded() -> void:
	if _state != State.LOADING:
		return
	_loaded_at = int(_unix_seconds.call())
	_state = State.READY
	_diagnostics.ad_event(Diagnostics.AdEvent.LOADED)


func _on_ad_load_failed(_reason: String) -> void:
	if _state != State.LOADING:
		return
	_state = State.EMPTY
	_diagnostics.ad_event(Diagnostics.AdEvent.LOAD_FAILED)


func _on_ad_opened() -> void:
	if _state != State.SHOWING:
		return
	_open_limit.stop()
	_diagnostics.ad_event(Diagnostics.AdEvent.SHOWN)


func _on_ad_closed() -> void:
	if _state != State.SHOWING:
		return
	_diagnostics.ad_event(Diagnostics.AdEvent.CLOSED)
	_end()
	_provider.release_ad()
	_fill()
	ad_finished.emit()


# The ad is not released yet, because it might still be opening; the next load_ad
# releases it.
func _on_ad_open_failed(_reason: String) -> void:
	if _state != State.SHOWING:
		return
	_diagnostics.ad_event(Diagnostics.AdEvent.OPEN_FAILED)
	_not_opened()


func _on_open_limit() -> void:
	if _state != State.SHOWING:
		return
	_diagnostics.ad_event(Diagnostics.AdEvent.OPEN_TIMEOUT)
	_not_opened()


func _not_opened() -> void:
	_end()
	_state = State.EMPTY
	ad_finished.emit()


# An ad requested under the earlier choice is not used.
func _on_privacy_options_closed(success: bool) -> void:
	if success:
		match _state:
			State.EMPTY, State.LOADING, State.READY:
				_provider.release_ad()
				_resolve()
			State.WAITING, State.FORM_LOADING, State.FORM_READY:
				_resolve()
	privacy_options_finished.emit(success)
