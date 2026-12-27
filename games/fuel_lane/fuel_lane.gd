class_name FuelLane
extends MiniGame
## The view of Fuel Lane (docs/games/fuel-lane.md#structure): turns presses into
## actions, steps the rules once per tick, emits the contract signals and hands the
## road to Road. It decides nothing about the rules.

const FUEL_KEY := &"FUEL_LANE_FUEL"

var _context: GameContext
var _rules: FuelLaneRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0
var _last_percent := 100

@onready var _road: FuelLaneRoad = $Road


func setup(context: GameContext) -> void:
	_context = context
	_rules = FuelLaneRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.PRESS)


func _ready() -> void:
	_road.show_rules(_rules, _context.reduced_motion)
	status_changed.emit(FUEL_KEY, "%d %%" % _rules.fuel_percent())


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
		_road.advance(_context.reduced_motion, true)
		if _end_ticks >= FuelLaneTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	_road.keep_previous()
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	var percent := _rules.fuel_percent()
	if percent != _last_percent:
		_last_percent = percent
		status_changed.emit(FUEL_KEY, "%d %%" % percent)
	var events := _rules.events
	if events.has(FuelLaneRules.Event.STEER):
		sound_requested.emit(&"steer")
	if events.has(FuelLaneRules.Event.CAN) or events.has(FuelLaneRules.Event.BONUS_CAN):
		sound_requested.emit(&"good")
	if events.has(FuelLaneRules.Event.CRASH) and not _rules.is_over:
		sound_requested.emit(&"bad")
	if events.has(FuelLaneRules.Event.LOW_FUEL):
		sound_requested.emit(&"warning")
	_road.advance(_context.reduced_motion, _rules.is_over)


func _process(_delta: float) -> void:
	if _started and not _done and not _rules.is_over:
		_road.interpolate(Engine.get_physics_interpolation_fraction())
