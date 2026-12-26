class_name FakeGame
extends MiniGame
## A MiniGame on which a test triggers every signal, also illegal ones
## (docs/testing/strategy.md#fakes-and-helpers). It counts the calls of the session,
## counts its own ticks while it runs and keeps the touches it receives.

## Set before the session creates the instance: the class-wide plan of the next
## instances, because the session instantiates the scene itself.
static var fail_in_setup := false
static var fail_in_start := false
static var instances: Array[FakeGame] = []

var context: GameContext
var setup_calls := 0
var start_calls := 0
var pause_calls := 0
var resume_calls := 0
var ticks := 0
var touches := 0
var score := 0


## Forgets the plan and the instances; called in before_each.
static func reset() -> void:
	fail_in_setup = false
	fail_in_start = false
	instances.clear()


## The newest instance, or null.
static func latest() -> FakeGame:
	if instances.is_empty():
		return null
	var last: Variant = instances.back()
	return last if is_instance_valid(last) else null


func setup(p_context: GameContext) -> void:
	context = p_context
	setup_calls += 1
	instances.append(self)
	if fail_in_setup:
		failed.emit(GameError.new(&"game_fake_setup", "setup failed on purpose"))


func start() -> void:
	start_calls += 1
	if fail_in_start:
		failed.emit(GameError.new(&"game_fake_start", "start failed on purpose"))


func on_pause() -> void:
	pause_calls += 1


func on_resume() -> void:
	resume_calls += 1


func debug_snapshot() -> Dictionary:
	return {"ticks": ticks, "score": score, "seed": context.run_seed if context else 0}


func _physics_process(_delta: float) -> void:
	if start_calls > 0:
		ticks += 1


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		touches += 1


## Emits score_changed with a new total.
func set_score(value: int) -> void:
	score = value
	score_changed.emit(value)


## Emits finished with [param value] and the given details.
func finish(value: int, details: Array[ResultDetail] = []) -> void:
	finished.emit(GameResult.new(value, details))


func fail(code: StringName = &"game_fake", message: String = "failed on purpose") -> void:
	failed.emit(GameError.new(code, message))
