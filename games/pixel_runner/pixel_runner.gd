class_name PixelRunner
extends MiniGame
## The view of Pixel Runner (docs/games/pixel-runner.md#structure): turns presses into
## actions, steps the rules once per tick, emits the contract signals and hands the
## corridor to Track. It decides nothing about the rules.

const LIVES_KEY := &"PIXEL_RUNNER_LIVES"

var _context: GameContext
var _rules: PixelRunnerRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0
var _last_lives := PixelRunnerTuning.LIVES

@onready var _track: PixelRunnerTrack = $Track


func setup(context: GameContext) -> void:
	_context = context
	_rules = PixelRunnerRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.PRESS)


func _ready() -> void:
	_track.show_rules(_rules, _context.reduced_motion)
	status_changed.emit(LIVES_KEY, str(_rules.lives))


func start() -> void:
	_started = true


func on_pause() -> void:
	_touch.forget()


func debug_snapshot() -> Dictionary:
	return _rules.snapshot() if _rules != null else {}


func _gui_input(event: InputEvent) -> void:
	_touch.handle(event)


func _physics_process(_delta: float) -> void:
	if not _started or _done:
		return
	if _rules.is_over:
		_end_ticks += 1
		_track.advance(_context.reduced_motion, true)
		if _end_ticks >= PixelRunnerTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	_track.keep_previous()
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	if _rules.lives != _last_lives:
		_last_lives = _rules.lives
		status_changed.emit(LIVES_KEY, str(_last_lives))
	_request_sounds()
	_track.add_events(_rules.events, _rules.collected_at)
	_track.advance(_context.reduced_motion, _rules.is_over)


func _process(_delta: float) -> void:
	if _started and not _done and not _rules.is_over:
		_track.interpolate(Engine.get_physics_interpolation_fraction())


## Each cue at most once in a step.
func _request_sounds() -> void:
	var events := _rules.events
	if events.has(PixelRunnerRules.Event.JUMP):
		sound_requested.emit(&"jump")
	if events.has(PixelRunnerRules.Event.DROP):
		sound_requested.emit(&"drop")
	if events.has(PixelRunnerRules.Event.DISC):
		sound_requested.emit(&"good")
	if events.has(PixelRunnerRules.Event.LIFE_LOST) and not _rules.is_over:
		sound_requested.emit(&"bad")
