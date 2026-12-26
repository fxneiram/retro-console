@abstract class_name Screen
extends Control
## Base of every screen and panel
## (docs/architecture/scene-architecture.md#common-rules-for-screens).
## Pointer input stays disabled until the next frame, or longer for a screen
## with a guard. The entrance motion is MO-01 of docs/design/interactions.md.

## Duration of the entrance motion.
const ENTRANCE_SECONDS := 0.12

## Set only by Screen. While false, pointer input is disabled for the whole
## screen and the owner drops Back.
var accepts_input: bool = false:
	set(_value):
		assert(false, "accepts_input is set only by Screen")
	get:
		return _accepts_input
## Set by the owner before add_child: not Settings.reduced_motion().
var animated: bool = false

var _accepts_input := false

## Called by the owner, only while accepts_input is true.
@abstract func handle_back() -> void


## Seconds before input is accepted; 0 means the next frame. ResultScreen
## returns its guard.
func _input_delay_seconds() -> float:
	return 0.0


func _ready() -> void:
	_set_input(false)
	if animated:
		modulate.a = 0.0
		create_tween().tween_property(self, ^"modulate:a", 1.0, ENTRANCE_SECONDS)
	var delay := _input_delay_seconds()
	if delay > 0.0:
		# A Timer child, not SceneTree.create_timer, so that it ends with the screen
		# (docs/architecture/game-lifecycle.md#cleanup).
		var guard := Timer.new()
		guard.name = "InputGuard"
		guard.one_shot = true
		guard.wait_time = delay
		guard.timeout.connect(_open_input)
		add_child(guard)
		guard.start()
	else:
		await get_tree().process_frame
		_open_input()


func _open_input() -> void:
	if is_inside_tree():
		_set_input(true)


## Called by the owner when the screen is uncovered or an action is cancelled.
func restore_input() -> void:
	_set_input(true)


## Called whenever accepts_input changes. A subclass may change its look.
func _input_changed(_accepts: bool) -> void:
	pass


## Called by a subclass right after it emits a navigation signal.
func _stop_input() -> void:
	_set_input(false)


func _set_input(value: bool) -> void:
	_accepts_input = value
	mouse_behavior_recursive = (
		Control.MOUSE_BEHAVIOR_INHERITED if value else Control.MOUSE_BEHAVIOR_DISABLED
	)
	_input_changed(value)
