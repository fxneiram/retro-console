class_name ReflexGrid
extends MiniGame
## The view of Reflex Grid (docs/games/reflex-grid.md#structure): turns presses into
## actions, steps the rules once per tick, emits the contract signals and hands the
## picture to Board. It decides nothing about the rules.

const LIVES_KEY := &"REFLEX_GRID_LIVES"

var _context: GameContext
var _rules: ReflexGridRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0
var _last_lives := ReflexGridTuning.LIVES

@onready var _board: ReflexGridBoard = $Board


func setup(context: GameContext) -> void:
	_context = context
	_rules = ReflexGridRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.PRESS)


func _ready() -> void:
	_board.show_rules(_rules, _context.reduced_motion)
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
		_board.advance(_context.reduced_motion)
		if _end_ticks >= ReflexGridTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	if _rules.lives != _last_lives:
		_last_lives = _rules.lives
		status_changed.emit(LIVES_KEY, str(_last_lives))
	_request_sounds()
	_board.add_marks(_rules.events)
	_board.advance(_context.reduced_motion)


func _request_sounds() -> void:
	var cues: Array[StringName] = []
	for event in _rules.events:
		var cue := &""
		match event / ReflexGridRules.MARK_BASE:
			ReflexGridRules.Mark.HIT:
				cue = &"good"
			ReflexGridRules.Mark.EMPTY_TAP:
				cue = &"empty"
			ReflexGridRules.Mark.LIFE_LOST:
				cue = &"bad" if _rules.life_lost_now else &""
		if not cue.is_empty() and not cues.has(cue):
			cues.append(cue)
	for cue in cues:
		sound_requested.emit(cue)
