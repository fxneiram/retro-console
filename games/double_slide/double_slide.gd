class_name DoubleSlide
extends MiniGame
## The view of Double Slide (docs/games/double-slide.md#structure): turns swipes into
## actions, steps the rules once per tick, emits the contract signals and hands the
## board to Board. It decides nothing about the rules.

const BEST_KEY := &"DOUBLE_SLIDE_BEST"

var _context: GameContext
var _rules: DoubleSlideRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0
var _last_best := 0

@onready var _board: DoubleSlideBoard = $Board


func setup(context: GameContext) -> void:
	_context = context
	_rules = DoubleSlideRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.SWIPE)


func _ready() -> void:
	_board.show_rules(_rules, _context.reduced_motion)
	_last_best = _rules.best
	status_changed.emit(BEST_KEY, str(DoubleSlideTuning.value(_last_best)))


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
		_board.advance(_context.reduced_motion, false)
		if _end_ticks >= DoubleSlideTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	var moves := _rules.moves
	_rules.step(_touch.take_actions())
	_board.advance(_context.reduced_motion, _rules.moves != moves)
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	if _rules.best != _last_best:
		_last_best = _rules.best
		status_changed.emit(BEST_KEY, str(DoubleSlideTuning.value(_last_best)))
	var events := _rules.events
	if events.has(DoubleSlideRules.Event.MERGE):
		sound_requested.emit(&"merge")
	elif events.has(DoubleSlideRules.Event.SLIDE):
		sound_requested.emit(&"slide")
	if events.has(DoubleSlideRules.Event.GOOD):
		sound_requested.emit(&"good")


func _process(_delta: float) -> void:
	if _started and not _done:
		_board.interpolate(Engine.get_physics_interpolation_fraction())
