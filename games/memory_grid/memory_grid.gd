class_name MemoryGrid
extends MiniGame
## The view of Memory Grid (docs/games/memory-grid.md#structure): turns presses into
## actions, steps the rules once per tick, emits the contract signals and hands the
## board to Board. It decides nothing about the rules.

const TRIES_KEY := &"MEMORY_GRID_TRIES"

var _context: GameContext
var _rules: MemoryGridRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0
var _last_tries := 0

@onready var _board: MemoryGridBoard = $Board


func setup(context: GameContext) -> void:
	_context = context
	_rules = MemoryGridRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.PRESS)


func _ready() -> void:
	_board.show_rules(_rules, _context.reduced_motion)
	_last_tries = _rules.tries
	status_changed.emit(TRIES_KEY, str(_rules.tries))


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
		_board.advance(_context.reduced_motion)
		if _end_ticks >= MemoryGridTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	var dealt := _has(MemoryGridRules.Event.DEALT)
	if _rules.tries != _last_tries or dealt:
		_last_tries = _rules.tries
		status_changed.emit(TRIES_KEY, str(_last_tries))
	_request_sounds(dealt)
	_board.add_events(_rules.events)
	_board.advance(_context.reduced_motion)


func _has(kind: MemoryGridRules.Event) -> bool:
	for event in _rules.events:
		if event / MemoryGridRules.EVENT_BASE == kind:
			return true
	return false


## Each cue at most once in a step.
func _request_sounds(dealt: bool) -> void:
	if _has(MemoryGridRules.Event.OPENED):
		sound_requested.emit(&"flip")
	if _has(MemoryGridRules.Event.MATCH):
		sound_requested.emit(&"good")
	if _has(MemoryGridRules.Event.MISS) and not _rules.is_over:
		sound_requested.emit(&"bad")
	if dealt:
		sound_requested.emit(&"level_up")
