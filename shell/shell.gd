class_name Shell
extends Control
## App-level navigation, dialogs and safe area: rows N1 to N18 of
## docs/architecture/scene-architecture.md#navigation-transitions.

signal leave_requested

const POLICY_URL := "https://faxavi-games.github.io/privacidad/"
const SESSION_SCENE := "res://session/game_session.tscn"

## Opens an address in the browser; replaced by tests.
var url_opener: Callable = OS.shell_open

var _services: AppServices
var _base: Control
var _covers: Array[Screen] = []
var _modal: Screen
var _loading_id: StringName
var _last_played: StringName
var _session_notice_allowed := false
var _notice_pending := false
var _notice_done := false

@onready var _loader: GameLoader = $GameLoader
@onready var _column: SafeColumn = $ScreenColumn
@onready var _blocker: ColorRect = $ModalBlocker
@onready var _modal_column: SafeColumn = $ModalColumn


func setup(services: AppServices) -> void:
	_services = services
	# Children are ready before Shell, so the layer gets its settings here.
	($EffectLayer as EffectLayer).setup(services.settings)


func _ready() -> void:
	assert(_services != null, "Shell needs setup() before add_child")
	_loader.loaded.connect(_on_loaded)
	_loader.failed.connect(_on_load_failed)
	_services.settings.changed.connect(_on_settings_changed)
	_services.local_store.failed.connect(_on_storage_failed)
	if not _services.local_store.reported_failures().is_empty():
		_notice_pending = true
	_services.ads.consent_form_ready.connect(_evaluate)
	_services.ads.privacy_options_finished.connect(_on_privacy_options_finished)
	_blocker.visible = false
	# Colours come from the theme only (docs/design/visual-system.md#theme-resource).
	($Background as ColorRect).color = get_theme_color(&"bg", &"Console")
	_show_library()
	for error in _services.registry.rejected():
		_services.diagnostics.record_error(error.code, error.message)


# --- Called by App ---------------------------------------------------------


## Delivers Back to the modal, the last cover or the base.
func handle_back() -> void:
	if _modal != null:
		_back_to(_modal)
	elif not _covers.is_empty():
		_back_to(_covers.back())
	elif _base is GameSession:
		(_base as GameSession).handle_back()
	elif _base is Screen:
		_back_to(_base)


func foreground_lost() -> void:
	if _base is GameSession:
		(_base as GameSession).foreground_lost()


func foreground_gained() -> void:
	refresh_safe_area()
	if _base is GameSession:
		(_base as GameSession).foreground_gained()


func refresh_safe_area() -> void:
	_column.refresh()
	_modal_column.refresh()


# --- Positions --------------------------------------------------------------


func _back_to(screen: Screen) -> void:
	if screen.accepts_input:
		screen.handle_back()


func _set_base(node: Control) -> void:
	if _base != null:
		_free(_base)
	_base = node
	_column.add_child(node)
	_update_visibility()


func _push_cover(screen: Screen) -> void:
	_covers.append(screen)
	_column.add_child(screen)
	_update_visibility()


func _pop_cover() -> void:
	_free(_covers.pop_back())
	_update_visibility()


func _set_modal(screen: Screen, dimmed: bool) -> void:
	if _modal != null:
		_free(_modal)
	_modal = screen
	var colour := get_theme_color(&"modal_dim", &"Console")
	_blocker.color = colour if dimmed else Color(colour, 0.0)
	_blocker.visible = true
	_modal_column.add_child(screen)


func _clear_modal() -> void:
	if _modal != null:
		_free(_modal)
	_modal = null
	_blocker.visible = false


## Only the last of base and covers is visible.
func _update_visibility() -> void:
	var top: Control = _covers.back() if not _covers.is_empty() else _base
	if _base != null:
		_base.visible = _base == top
	for cover in _covers:
		cover.visible = cover == top


func _free(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()


## The screen below the modal, which gets its input back.
func _restore_below() -> void:
	if not _covers.is_empty():
		_covers.back().restore_input()
	elif _base is Screen:
		(_base as Screen).restore_input()


func _animated() -> bool:
	return not _services.settings.reduced_motion()


# --- Library and loading ----------------------------------------------------


# N1, N6, N7: a new library with the library music.
func _show_library() -> void:
	var library := LibraryScreen.new()
	library.name = "LibraryScreen"
	library.play_requested.connect(_on_play_requested)
	library.settings_requested.connect(_on_settings_requested)
	library.leave_requested.connect(_on_leave_requested)
	library.setup(_services.registry.all(), _services.records, _last_played)
	library.animated = _animated()
	_set_base(library)
	_services.audio.set_music(AudioService.Music.LIBRARY)


# N2
func _on_play_requested(game_id: StringName) -> void:
	var definition := _services.registry.find(game_id)
	_services.audio.play_cue(&"ui_press")
	_loading_id = game_id
	var panel := LoadingPanel.new()
	panel.name = "LoadingPanel"
	panel.cancelled.connect(_on_loading_cancelled)
	panel.setup(definition.title)
	_set_modal(panel, false)
	_loader.start(definition.scene_path)


# N3
func _on_loaded(scene: PackedScene) -> void:
	if not _modal is LoadingPanel:
		return
	_clear_modal()
	var session: GameSession = (load(SESSION_SCENE) as PackedScene).instantiate()
	session.closed.connect(_on_session_closed)
	session.failed.connect(_on_session_failed)
	session.settings_requested.connect(_on_settings_requested)
	session.notice_allowed_changed.connect(_on_notice_allowed_changed)
	session.setup(_services.registry.find(_loading_id), scene, _services)
	_session_notice_allowed = false
	_set_base(session)
	_evaluate()


# N4
func _on_load_failed(error: GameError) -> void:
	if not _modal is LoadingPanel:
		return
	_clear_modal()
	_services.diagnostics.record_error(error.code, error.message)
	_error_dialog(&"MSG_GAME_NOT_OPENED", &"UI_OK")


# N5
func _on_loading_cancelled() -> void:
	_loader.cancel()
	_clear_modal()
	_restore_below()
	_evaluate()


# N6
func _on_session_closed() -> void:
	_last_played = _loading_id
	_services.audio.play_cue(&"ui_back")
	_show_library()
	_evaluate()


# N7
func _on_session_failed(error: GameError, before_first_run: bool) -> void:
	_last_played = _loading_id
	_services.diagnostics.record_error(error.code, error.message)
	_show_library()
	_error_dialog(&"MSG_GAME_NOT_OPENED" if before_first_run else &"MSG_GAME_STOPPED", &"UI_OK")


func _on_notice_allowed_changed(allowed: bool) -> void:
	_session_notice_allowed = allowed
	_evaluate()


# N18
func _on_leave_requested() -> void:
	leave_requested.emit()


# --- Settings and credits ---------------------------------------------------


# N8
func _on_settings_requested() -> void:
	_services.audio.play_cue(&"ui_press")
	var settings := SettingsScreen.new()
	settings.name = "SettingsScreen"
	settings.closed.connect(_on_settings_closed)
	settings.credits_requested.connect(_on_credits_requested)
	settings.erase_requested.connect(_on_erase_requested)
	settings.policy_requested.connect(_on_policy_requested)
	settings.privacy_options_requested.connect(_on_privacy_options_requested)
	settings.setup(_services.settings, _services.ads.privacy_options_required())
	settings.animated = _animated()
	_push_cover(settings)
	_services.audio.set_music(AudioService.Music.LIBRARY)


# N9
func _on_settings_closed() -> void:
	_services.audio.play_cue(&"ui_back")
	_pop_cover()
	if _base is GameSession:
		(_base as GameSession).settings_closed()
	else:
		(_base as Screen).restore_input()
	_evaluate()


# N10
func _on_credits_requested() -> void:
	_services.audio.play_cue(&"ui_press")
	var credits := CreditsScreen.new()
	credits.name = "CreditsScreen"
	credits.closed.connect(_on_credits_closed)
	credits.animated = _animated()
	_push_cover(credits)


func _on_credits_closed() -> void:
	_services.audio.play_cue(&"ui_back")
	_pop_cover()
	_covers.back().restore_input()
	_evaluate()


# N11
func _on_erase_requested() -> void:
	_services.audio.play_cue(&"ui_press")
	var dialog := _dialog(tr(&"MSG_ERASE_CONFIRM"), &"UI_ERASE_RECORDS", &"UI_CANCEL")
	dialog.confirmed.connect(_on_erase_confirmed)
	dialog.cancelled.connect(_on_dialog_closed)


# N12
func _on_erase_confirmed() -> void:
	var records_erased := _services.records.erase_all()
	var diagnostics_erased := _services.diagnostics.erase_all()
	if records_erased and diagnostics_erased:
		_services.audio.play_cue(&"ui_press")
		_clear_modal()
		_restore_below()
		_evaluate()
	else:
		_error_dialog(&"MSG_ERASED_IN_MEMORY", &"UI_OK")


# N13
func _on_policy_requested() -> void:
	if url_opener.call(POLICY_URL) == OK:
		_services.audio.play_cue(&"ui_press")
		_restore_below()
	else:
		_error_dialog_text(tr(&"MSG_OPEN_ADDRESS") + "\n" + POLICY_URL, &"UI_CLOSE")


# N14
func _on_privacy_options_requested() -> void:
	_services.audio.play_cue(&"ui_press")
	_services.ads.open_privacy_options()
	_restore_below()


func _on_privacy_options_finished(success: bool) -> void:
	if success or _modal != null:
		return
	if not _covers.is_empty() and _covers.back() is SettingsScreen:
		_error_dialog(&"MSG_PRIVACY_NOT_AVAILABLE", &"UI_CLOSE")


func _on_settings_changed(_field: StringName) -> void:
	if not _covers.is_empty() and _covers.back() is SettingsScreen and _modal == null:
		_services.audio.play_cue(&"ui_step")


# --- Dialogs and notices ------------------------------------------------------


func _dialog(message: String, confirm_key: StringName, cancel_key: StringName = &"") -> DialogPanel:
	var dialog := DialogPanel.new()
	dialog.name = "DialogPanel"
	dialog.setup(message, confirm_key, cancel_key)
	dialog.animated = _animated()
	_set_modal(dialog, true)
	return dialog


func _error_dialog(message_key: StringName, button_key: StringName) -> void:
	_error_dialog_text(tr(message_key), button_key)


func _error_dialog_text(message: String, button_key: StringName) -> void:
	_services.audio.play_cue(&"ui_error")
	var dialog := _dialog(message, button_key)
	dialog.confirmed.connect(_on_dialog_closed)


# N15
func _on_dialog_closed() -> void:
	_services.audio.play_cue(&"ui_back")
	_clear_modal()
	_restore_below()
	_evaluate()


func _on_storage_failed(_document: StringName, _error: GameError) -> void:
	if not _notice_done:
		_notice_pending = true
	_evaluate.call_deferred()


# N16 and N17, after every other row and when the notice or the form becomes pending.
func _evaluate() -> void:
	if _modal != null:
		return
	if _notice_pending and _notice_allowed():
		_notice_pending = false
		_notice_done = true
		_error_dialog(&"MSG_STORAGE_FAILED", &"UI_OK")
		return
	if _base is LibraryScreen and _covers.is_empty() and _services.ads.is_consent_form_ready():
		_services.ads.present_consent_form()


func _notice_allowed() -> bool:
	if not _covers.is_empty():
		return _covers.back() is SettingsScreen and _covers.back().accepts_input
	if _base is GameSession:
		return _session_notice_allowed
	return _base is LibraryScreen and (_base as Screen).accepts_input


func _process(_delta: float) -> void:
	# A screen accepts input one frame after it was added; a pending notice waits
	# for that frame.
	if _notice_pending:
		_evaluate()
