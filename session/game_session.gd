class_name GameSession
extends Control
## One open game, from Ready until the library (docs/architecture/game-lifecycle.md).
## It owns the game instance, its session screens and SceneTree.paused, and emits
## exactly one of closed and failed, once.

signal closed
signal failed(error: GameError, before_first_run: bool)
signal settings_requested
signal notice_allowed_changed(allowed: bool)

enum State { READY, PLAYING, COUNTDOWN, PAUSED, ENDING, RUN_OVER, AD, RESULT, CLOSED }

## 120 s without a touch in PLAYING pause the run (idle pause, R-10).
const IDLE_LIMIT_TICKS := 7200
## After an ad, the result appears this long after the foreground returns.
const RETURN_SECONDS := 1.0
## new_record sounds at the earliest this long after run_over.
const NEW_RECORD_DELAY_SECONDS := 0.4
const MAX_MESSAGE_LENGTH := 200
const READY_SCREEN := preload("res://session/screens/ready_screen.tscn")
const PAUSE_SCREEN := preload("res://session/screens/pause_screen.tscn")
const RESULT_SCREEN := preload("res://session/screens/result_screen.tscn")
const NOTICE_STATES: Array[State] = [State.READY, State.PAUSED, State.RESULT]

var state := State.READY
var run_started := false
var any_run_started := false
var last_score := 0
var pending_result: GameResult
var pending_error: GameError
var record_view: RecordView
var has_foreground := true
var idle_ticks := 0
## Ticks of PLAYING in the current run; pauses and the countdown do not count.
var played_ticks := 0

var _definition: GameDefinition
var _scene: PackedScene
var _services: AppServices
var _game: MiniGame
var _context: GameContext
var _screen: Screen
var _run_seed := 0
## Signals of the game are judged as in PLAYING while go calls start or on_resume.
var _in_go := false
var _in_prepare := false
var _in_pause_call := false
var _notice_pending := false
var _notice_allowed := false

@onready var _play_view: PlayView = $PlayView
@onready var _hud: Hud = $PlayView/Hud
@onready var _playfield: Control = $PlayView/Playfield
@onready var _countdown: CountdownView = $PlayView/CountdownView
@onready var _run_over: RunOverView = $PlayView/RunOverView
@onready var _session_screen: Control = $SessionScreen
@onready var _return_timer: Timer = $ReturnTimer
@onready var _new_record_timer: Timer = $NewRecordTimer


## True only in the states that keep the screen on (FR-LIFE-005).
static func keeps_screen_on(session_state: State) -> bool:
	return session_state == State.PLAYING or session_state == State.COUNTDOWN


## The checks of a valid result (docs/architecture/contracts.md#values).
static func is_valid_result(result: GameResult) -> bool:
	if result == null or result.score < 0 or result.score > GameResult.MAX_SCORE:
		return false
	if result.details.size() > GameResult.MAX_DETAILS:
		return false
	for detail in result.details:
		if detail == null or detail.label_key.is_empty() or detail.value.is_empty():
			return false
	return true


func setup(definition: GameDefinition, game_scene: PackedScene, services: AppServices) -> void:
	_definition = definition
	_scene = game_scene
	_services = services


func _ready() -> void:
	assert(_services != null, "GameSession needs setup() before add_child")
	_hud.pause_pressed.connect(_on_pause_pressed)
	_countdown.number_shown.connect(_on_countdown_number_shown)
	_countdown.elapsed.connect(_on_countdown_elapsed)
	_run_over.elapsed.connect(_on_run_over_elapsed)
	_return_timer.wait_time = RETURN_SECONDS
	_return_timer.timeout.connect(_on_return_timer_timeout)
	_new_record_timer.wait_time = NEW_RECORD_DELAY_SECONDS
	_new_record_timer.timeout.connect(_on_new_record_timer_timeout)
	_services.ads.ad_finished.connect(_on_ad_finished)
	get_tree().paused = true
	_services.audio.set_music(AudioService.Music.NONE)
	_services.audio.open_game(_definition)
	_prepare()
	if state == State.READY:
		_show_screen(_new_ready_screen())
		_enter(State.READY)


func _process(_delta: float) -> void:
	if _notice_pending and _screen != null and _screen.accepts_input:
		_notice_pending = false
		_notice_allowed = true
		notice_allowed_changed.emit(true)


func _physics_process(_delta: float) -> void:
	if state != State.PLAYING:
		return
	played_ticks += 1
	idle_ticks += 1
	if idle_ticks >= IDLE_LIMIT_TICKS:
		_freeze()
		_to_paused()


## Reads touches and mouse events only to reset the idle count; never handles them.
func _input(event: InputEvent) -> void:
	if (
		event is InputEventScreenTouch
		or event is InputEventScreenDrag
		or event is InputEventMouseButton
		or event is InputEventMouseMotion
	):
		idle_ticks = 0


# --- Called by Shell -----------------------------------------------------------------


func handle_back() -> void:
	match state:
		State.READY, State.PAUSED, State.RESULT:
			if _screen != null and _screen.accepts_input:
				_screen.handle_back()
		State.PLAYING:
			_services.audio.play_cue(&"run_pause")
			_freeze()
			_to_paused()
		State.COUNTDOWN:
			_services.audio.play_cue(&"run_pause")
			_countdown.cancel()
			_to_paused()


func foreground_lost() -> void:
	if state == State.CLOSED:
		return
	has_foreground = false
	match state:
		State.PLAYING:
			_freeze()
			_to_paused()
		State.COUNTDOWN:
			_countdown.cancel()
			_to_paused()
		State.RUN_OVER:
			_show_result()
		State.AD:
			_return_timer.stop()


func foreground_gained() -> void:
	if state == State.CLOSED:
		return
	has_foreground = true
	if state == State.AD:
		_return_timer.start()


func settings_closed() -> void:
	if state == State.PAUSED and _screen != null:
		_screen.restore_input()
		_services.audio.set_music(AudioService.Music.NONE)


# --- Actions ----------------------------------------------------------------------


## Prepares a new instance in the playfield. A failure latches.
func _prepare() -> void:
	_remove_game()
	run_started = false
	last_score = 0
	played_ticks = 0
	_hud.clear()
	var node := _scene.instantiate()
	if not node is MiniGame:
		node.free()
		_latch_error(GameError.new(&"contract", "root of %s is not a MiniGame" % _scene_path()))
		return
	_game = node as MiniGame
	_game.score_changed.connect(_on_game_score_changed)
	_game.status_changed.connect(_on_game_status_changed)
	_game.sound_requested.connect(_on_game_sound_requested)
	_game.finished.connect(_on_game_finished)
	_game.failed.connect(_on_game_failed)
	_run_seed = _services.seeds.next_seed()
	if OS.is_debug_build():
		print("GameSession: prepare %s seed=%d" % [_definition.id, _run_seed])
	_context = GameContext.new(_run_seed, _services.settings.reduced_motion())
	_in_prepare = true
	_game.setup(_context)
	if state != State.ENDING:
		_playfield.add_child(_game)
	_in_prepare = false


## Shows the game alone and lets it run.
func _go() -> void:
	_free_screen()
	_countdown.cancel()
	_play_view.visible = true
	_services.audio.set_music(AudioService.Music.GAME, not run_started)
	_in_go = true
	if run_started:
		_context.reduced_motion = _services.settings.reduced_motion()
		_game.on_resume()
	else:
		run_started = true
		any_run_started = true
		_game.start()
	_in_go = false
	if state == State.ENDING:
		return
	if not has_foreground:
		_freeze_paused_run()
		_to_paused()
		return
	idle_ticks = 0
	get_tree().paused = false
	_enter(State.PLAYING)
	_services.audio.play_cue(&"run_start")


func _freeze() -> void:
	var was_playing := state == State.PLAYING
	get_tree().paused = true
	_services.audio.set_music(AudioService.Music.NONE)
	_services.audio.stop_game_cues()
	if run_started and was_playing and _game != null:
		_in_pause_call = true
		_game.on_pause()
		_in_pause_call = false


## The safety rule of note 2: a run that would play without the foreground is frozen.
func _freeze_paused_run() -> void:
	get_tree().paused = true
	_services.audio.set_music(AudioService.Music.NONE)
	_services.audio.stop_game_cues()
	if _game != null:
		_in_pause_call = true
		_game.on_pause()
		_in_pause_call = false


func _discard() -> void:
	var from_paused := state == State.PAUSED
	_remove_game()
	_services.audio.stop_game_cues()
	if from_paused:
		_services.diagnostics.run_ended(_definition.id, Diagnostics.RunOutcome.EXITED)


func _latch_result(result: GameResult) -> void:
	pending_result = result
	_latch()


func _latch_error(error: GameError) -> void:
	pending_error = error
	_latch()


func _latch() -> void:
	_countdown.cancel()
	_enter(State.ENDING)
	get_tree().paused = true
	_services.audio.set_music(AudioService.Music.NONE)
	_conclude.call_deferred()


func _conclude() -> void:
	if state != State.ENDING:
		return
	_remove_game()
	_services.audio.stop_game_cues()
	if pending_error == null:
		record_view = _services.records.submit(_definition.id, pending_result.score)
		_services.diagnostics.run_ended(_definition.id, Diagnostics.RunOutcome.FINISHED)
		_services.audio.play_cue(&"run_over")
		var played_msec := played_ticks * 1000 / Engine.physics_ticks_per_second
		var ad_allowed := _services.ads.run_finished(played_msec)
		if ad_allowed and has_foreground:
			_run_over.begin(not _services.settings.reduced_motion())
			_play_view.visible = true
			_enter(State.RUN_OVER)
		else:
			_show_result()
		return
	var error := pending_error
	pending_error = null
	if run_started:
		_services.diagnostics.run_ended(_definition.id, Diagnostics.RunOutcome.FAILED)
		var suffix := " seed=%d" % _run_seed
		error = GameError.new(
			error.code, error.message.left(MAX_MESSAGE_LENGTH - suffix.length()) + suffix
		)
	_close()
	failed.emit(error, not any_run_started)


func _show_result() -> void:
	_run_over.cancel()
	var screen: ResultScreen = RESULT_SCREEN.instantiate()
	screen.play_again_pressed.connect(_on_play_again_pressed)
	screen.library_pressed.connect(_on_result_library_pressed)
	screen.setup(_definition, pending_result, record_view)
	var is_new := record_view.is_new
	var after_card := state == State.RUN_OVER or state == State.AD
	pending_result = null
	record_view = null
	_show_screen(screen)
	_enter(State.RESULT)
	if is_new:
		if after_card:
			_services.audio.play_cue(&"new_record")
		else:
			_new_record_timer.start()


func _close() -> void:
	_remove_game()
	_free_screen()
	_countdown.cancel()
	_run_over.cancel()
	_return_timer.stop()
	_new_record_timer.stop()
	_enter(State.CLOSED)
	get_tree().paused = false
	_services.audio.close_game()


# --- State ------------------------------------------------------------------------


func _enter(new_state: State) -> void:
	if state in NOTICE_STATES and new_state != state:
		_notice_pending = false
		if _notice_allowed:
			_notice_allowed = false
			notice_allowed_changed.emit(false)
	if new_state in NOTICE_STATES:
		_notice_pending = true
	if new_state != State.RESULT:
		_new_record_timer.stop()
	state = new_state
	DisplayServer.screen_set_keep_on(keeps_screen_on(state))


func _to_paused() -> void:
	if state == State.ENDING:
		return
	var screen: PauseScreen = PAUSE_SCREEN.instantiate()
	screen.resume_pressed.connect(_on_resume_pressed)
	screen.restart_pressed.connect(_on_restart_pressed)
	screen.settings_pressed.connect(_on_settings_pressed)
	screen.library_pressed.connect(_on_pause_library_pressed)
	screen.setup(last_score)
	_show_screen(screen)
	_enter(State.PAUSED)


func _to_countdown() -> void:
	_free_screen()
	_play_view.visible = true
	_enter(State.COUNTDOWN)
	if not has_foreground:
		_to_paused()
		return
	_countdown.begin(not _services.settings.reduced_motion())


func _show_screen(screen: Screen) -> void:
	_free_screen()
	screen.animated = not _services.settings.reduced_motion()
	_session_screen.add_child(screen)
	_screen = screen
	_play_view.visible = false


func _free_screen() -> void:
	if _screen == null:
		return
	_session_screen.remove_child(_screen)
	_screen.queue_free()
	_screen = null


func _remove_game() -> void:
	if _game == null:
		return
	if _game.get_parent() != null:
		_game.get_parent().remove_child(_game)
	_game.queue_free()
	_game = null


func _new_ready_screen() -> ReadyScreen:
	var screen: ReadyScreen = READY_SCREEN.instantiate()
	screen.play_pressed.connect(_on_play_pressed)
	screen.library_pressed.connect(_on_ready_library_pressed)
	screen.setup(_definition, _services.records.best(_definition.id))
	return screen


## An event that the source should not be able to produce: ignored and recorded.
func _illegal(event: String) -> void:
	_services.diagnostics.record_error(&"illegal_event", "%s in %s" % [event, State.keys()[state]])
	assert(false, "GameSession: illegal %s in %s" % [event, State.keys()[state]])


func _scene_path() -> String:
	return _scene.resource_path if _scene != null else ""


## The state in which a signal of the game is judged (note 3 of the state table).
func _game_state() -> State:
	return State.PLAYING if _in_go else state


# --- Screens and views ------------------------------------------------------------


func _on_play_pressed() -> void:
	if state == State.READY:
		_go()


func _on_ready_library_pressed() -> void:
	if state == State.READY:
		_discard()
		_close()
		closed.emit()


func _on_resume_pressed() -> void:
	if state == State.PAUSED:
		_to_countdown()


func _on_restart_pressed() -> void:
	if state != State.PAUSED:
		return
	_services.diagnostics.run_ended(_definition.id, Diagnostics.RunOutcome.RESTARTED)
	_new_run()


func _on_settings_pressed() -> void:
	if state == State.PAUSED:
		_services.audio.play_cue(&"ui_press")
		settings_requested.emit()


func _on_pause_library_pressed() -> void:
	if state == State.PAUSED:
		_discard()
		_close()
		closed.emit()


func _on_play_again_pressed() -> void:
	if state != State.RESULT:
		return
	_services.diagnostics.replay_chosen(_definition.id)
	_new_run()


func _on_result_library_pressed() -> void:
	if state == State.RESULT:
		_close()
		closed.emit()


## Restart and Play again: prepare, then go, unless the preparation latched.
func _new_run() -> void:
	_prepare()
	if state != State.ENDING:
		_go()


func _on_pause_pressed() -> void:
	match state:
		State.PLAYING:
			_services.audio.play_cue(&"run_pause")
			_freeze()
			_to_paused()
		State.COUNTDOWN:
			_services.audio.play_cue(&"run_pause")
			_countdown.cancel()
			_to_paused()


func _on_countdown_number_shown(_number: int) -> void:
	_services.audio.play_cue(&"count_step")


func _on_countdown_elapsed() -> void:
	match state:
		State.COUNTDOWN:
			_go()
		State.ENDING, State.CLOSED:
			pass
		_:
			_illegal("countdown elapsed")


func _on_run_over_elapsed() -> void:
	match state:
		State.RUN_OVER:
			if _services.ads.show_ad():
				_enter(State.AD)
			else:
				_show_result()
		State.CLOSED:
			pass
		_:
			_illegal("run-over card elapsed")


func _on_ad_finished() -> void:
	if state == State.AD:
		_return_timer.stop()
		_show_result()


func _on_return_timer_timeout() -> void:
	if state == State.AD:
		_show_result()


func _on_new_record_timer_timeout() -> void:
	if state == State.RESULT:
		_services.audio.play_cue(&"new_record")


# --- Signals of the game ----------------------------------------------------------


func _on_game_score_changed(score: int) -> void:
	if _in_prepare or _in_pause_call:
		_illegal("score_changed")
		return
	match _game_state():
		State.PLAYING:
			last_score = score
			_hud.set_score(score)
		State.ENDING:
			pass
		_:
			_illegal("score_changed")


func _on_game_status_changed(label_key: StringName, value: String) -> void:
	if _in_prepare:
		_hud.set_status(label_key, value)
		return
	if _in_pause_call:
		_illegal("status_changed")
		return
	match _game_state():
		State.READY, State.PLAYING:
			_hud.set_status(label_key, value)
		State.ENDING:
			pass
		_:
			_illegal("status_changed")


func _on_game_sound_requested(cue: StringName) -> void:
	if _in_prepare or _in_pause_call:
		_illegal("sound_requested")
		return
	match _game_state():
		State.PLAYING:
			_services.audio.play_game_cue(cue)
		State.ENDING:
			pass
		_:
			_illegal("sound_requested")


func _on_game_finished(result: GameResult) -> void:
	if _in_prepare or _in_pause_call or _game_state() != State.PLAYING:
		_illegal("finished")
		return
	if is_valid_result(result):
		_latch_result(result)
	else:
		_latch_error(GameError.new(&"invalid_result", _describe(result)))


func _on_game_failed(error: GameError) -> void:
	if _in_prepare or _in_pause_call:
		_latch_error(error if error != null else GameError.new(&"contract", "null error"))
		return
	match _game_state():
		State.ENDING:
			_illegal("failed")
		State.CLOSED, State.RUN_OVER, State.AD, State.RESULT:
			pass
		_:
			_latch_error(error if error != null else GameError.new(&"contract", "null error"))


func _describe(result: GameResult) -> String:
	if result == null:
		return "null result of %s" % _definition.id
	return (
		"result of %s: score %d, %d details" % [_definition.id, result.score, result.details.size()]
	)
