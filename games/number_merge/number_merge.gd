class_name NumberMerge
extends MiniGame
## The view of Number Merge (docs/games/number-merge.md#structure): turns presses into
## actions, steps the rules once per tick, emits the contract signals and hands the
## board to Board. It decides nothing about the rules.

const SEVENS_KEY := &"NUMBER_MERGE_SEVENS"

var _context: GameContext
var _rules: NumberMergeRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0
var _last_sevens := 0

@onready var _board: NumberMergeBoard = $Board


func setup(context: GameContext) -> void:
	_context = context
	_rules = NumberMergeRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.PRESS)


func _ready() -> void:
	_board.show_rules(_rules, _context.reduced_motion)
	status_changed.emit(SEVENS_KEY, "0")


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
		if _end_ticks >= NumberMergeTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	if _rules.sevens != _last_sevens:
		_last_sevens = _rules.sevens
		status_changed.emit(SEVENS_KEY, str(_last_sevens))
	_request_sounds()
	_board.add_events(_rules.events)
	_board.advance(_context.reduced_motion)


## A seven plays in place of good; never both in one step.
func _request_sounds() -> void:
	var seven := false
	var merge := false
	for event in _rules.events:
		if event / NumberMergeRules.EVENT_BASE == NumberMergeRules.Event.SEVEN:
			seven = true
		else:
			merge = true
	if seven:
		sound_requested.emit(&"seven")
	elif merge:
		sound_requested.emit(&"good")
