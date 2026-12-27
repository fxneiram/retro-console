class_name KiteGates
extends MiniGame
## The view of Kite Gates (docs/games/kite-gates.md#structure): turns presses into
## actions, steps the rules once per tick, emits the contract signals and hands the
## sky to Sky. It decides nothing about the rules.

var _context: GameContext
var _rules: KiteGatesRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0

@onready var _sky: KiteGatesSky = $Sky


func setup(context: GameContext) -> void:
	_context = context
	_rules = KiteGatesRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.PRESS)


func _ready() -> void:
	_sky.show_rules(_rules, _context.reduced_motion)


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
		_sky.advance(_context.reduced_motion, true)
		if _end_ticks >= KiteGatesTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	_sky.keep_previous()
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	if _rules.events.has(KiteGatesRules.Event.FLAP):
		sound_requested.emit(&"flap")
	if _rules.events.has(KiteGatesRules.Event.PASSED):
		sound_requested.emit(&"good")
	_sky.advance(_context.reduced_motion, _rules.is_over)


func _process(_delta: float) -> void:
	if _started and not _done and not _rules.is_over:
		_sky.interpolate(Engine.get_physics_interpolation_fraction())
