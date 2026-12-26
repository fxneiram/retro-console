class_name FakeContractGame
extends MiniGame
## A small game that keeps the whole contract (docs/architecture/contracts.md), on
## which the contract suite and the replay runner are proved. The drag variant
## follows one finger and reports its release; the press variant takes every press.
## It borrows console text keys, because it has none of its own.

const END_TICKS := 30
const STATUS_KEY := &"UI_SCORE"
const DETAIL_KEY := &"UI_BEST"
const FLASH_TICKS := 12

@export var press_game := false

var _context: GameContext
var _rules: FakeContractGameRules
var _touch: GameTouch
var _started := false
var _ended := false
var _end_ticks := 0
var _last_score := 0
var _last_hits := 0


func setup(context: GameContext) -> void:
	_context = context
	_rules = FakeContractGameRules.new(context.run_seed)
	if press_game:
		_touch = GameTouch.new(GameTouch.Gesture.PRESS)
	else:
		_touch = GameTouch.new(GameTouch.Gesture.DRAG, true)
	status_changed.emit(STATUS_KEY, "0")


func start() -> void:
	_started = true


func on_pause() -> void:
	_touch.forget()


func debug_snapshot() -> Dictionary:
	return _rules.snapshot() if _rules != null else {}


func _gui_input(event: InputEvent) -> void:
	_touch.handle(event)


func _physics_process(_delta: float) -> void:
	if not _started or _ended:
		return
	if _rules.is_over:
		_end_ticks += 1
		if _end_ticks >= END_TICKS:
			_ended = true
			var detail := ResultDetail.new(DETAIL_KEY, str(_rules.hits))
			finished.emit(GameResult.new(_rules.score, [detail]))
		return
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	if _rules.hits != _last_hits:
		_last_hits = _rules.hits
		status_changed.emit(STATUS_KEY, str(_last_hits))
	if _rules.hit_now:
		sound_requested.emit(&"good")
		if not _context.reduced_motion:
			_flash(FakeContractGameRules.centre_of(_rules.snapshot()["target"]))


## Decoration created at run time; it must not take touches (CT-19).
func _flash(at: Vector2i) -> void:
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.size = Vector2(FakeContractGameRules.CELL)
	flash.position = Vector2(at) - flash.size / 2
	add_child(flash)
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = float(FLASH_TICKS) / GameTime.TICKS_PER_SECOND
	timer.timeout.connect(flash.queue_free)
	flash.add_child(timer)
	timer.start()
