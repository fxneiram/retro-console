class_name ContractRig
extends CanvasLayer
## Holds one game in a TestPlayfield, as GameSession does, and runs it tick by tick
## for the contract suite and the replay runner (docs/architecture/contracts.md).
## The playfield lies at the window's origin with scale 1, so playfield units are
## window pixels. It is a layer above the runner's own window, which would
## otherwise take touches at the top.
##
## Two helper nodes share the playfield's pause: the Feeder sends the touches of a
## tick before the game runs it, and the Recorder keeps the snapshot after it.

const PAUSE_FRAMES := 20

var playfield := TestSupport.TestPlayfield.new()
var game: MiniGame
var context: GameContext
var feeder: Feeder
var recorder: Recorder
## Every signal of the game: [tick, name, arguments...]. The tick is the number of
## ticks run when the signal came.
var signals: Array[Array] = []
## Controls inside the game that did not ignore touches when they entered the tree.
var touchable: Array[String] = []


func _init() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(playfield)


## Instantiates the game of [param definition_path], calls setup and adds it, as the
## session does in prepare. The caller pauses the tree first where a case says so.
func create(definition_path: String, run_seed: int, reduced_motion := false) -> MiniGame:
	var definition := ContractGames.definition(definition_path)
	var scene := load(definition.scene_path) as PackedScene
	game = scene.instantiate() as MiniGame
	context = GameContext.new(run_seed, reduced_motion)
	signals.clear()
	touchable.clear()
	game.score_changed.connect(func(score: int) -> void: _log([&"score_changed", score]))
	game.status_changed.connect(
		func(key: StringName, value: String) -> void: _log([&"status_changed", key, value])
	)
	game.sound_requested.connect(func(cue: StringName) -> void: _log([&"sound_requested", cue]))
	game.finished.connect(func(outcome: GameResult) -> void: _log([&"finished", outcome]))
	game.failed.connect(func(error: GameError) -> void: _log([&"failed", error]))
	game.child_entered_tree.connect(_watch)
	for helper: Node in [feeder, recorder]:
		if helper != null:
			helper.queue_free()
	feeder = Feeder.new()
	recorder = Recorder.new()
	game.setup(context)
	playfield.add_child(game)
	playfield.add_child(feeder)
	playfield.add_child(recorder)
	recorder.game = game
	feeder.game = game
	return game


## Calls start and lets the helpers count ticks from now on.
func start() -> void:
	feeder.active = true
	recorder.active = true
	game.start()


## Sends touches from [param source] (tick, snapshot) -> Array[InputEvent].
func drive(source: Callable) -> void:
	feeder.source = source


## Runs one entry of a replays.json in the scene: its actions become touches again.
## Returns the score and the hash after the entry's ticks.
func replay(definition_path: String, entry: Dictionary, pauses: Array[int] = []) -> Dictionary:
	var driver := ContractGames.driver(definition_path)
	var touches := ReplayTouches.new(driver.gesture, driver.report_release)
	var by_tick := ReplayRunner.actions_by_tick(entry)
	var ticks := int(entry["ticks"])
	get_tree().paused = true
	create(definition_path, int(entry["seed"]))
	drive(
		func(tick: int, _snapshot: Dictionary) -> Array[InputEvent]:
			return touches.for_actions(by_tick.get(tick, PackedInt32Array()))
	)
	start()
	await play(ticks, pauses)
	var score := 0
	for entry_signal in signals:
		if entry_signal[1] == &"score_changed" and entry_signal[0] < ticks:
			score = entry_signal[2]
	var snapshots: Array[Dictionary] = []
	snapshots.assign(recorder.snapshots.slice(0, ticks))
	return {"score": score, "hash": ReplayRunner.digest(snapshots), "ticks": snapshots.size()}


## Lets the game run until it emits finished or failed, or [param max_ticks] ticks
## have run. Before the tick whose number is in [param pauses], the run is frozen
## as the session freezes it: [param during_pause] is called while it is frozen.
## The tree is left paused and the helpers stopped, so that nothing runs unrecorded
## after the return, also while another rig plays.
func play(max_ticks: int, pauses: Array[int] = [], during_pause := Callable()) -> void:
	var tree := get_tree()
	var paused_at: Dictionary[int, bool] = {}
	feeder.active = true
	recorder.active = true
	tree.paused = false
	while not ended() and recorder.ticks < max_ticks:
		await tree.physics_frame
		var tick := recorder.ticks
		if tick in pauses and not paused_at.has(tick):
			paused_at[tick] = true
			await freeze_and_resume(during_pause)
	tree.paused = true
	feeder.active = false
	recorder.active = false


## Freezes the run, waits, and resumes it, as the session does for a pause.
func freeze_and_resume(during_pause := Callable()) -> void:
	var tree := get_tree()
	tree.paused = true
	game.on_pause()
	if during_pause.is_valid():
		during_pause.call()
	await TestSupport.process_frames(tree, PAUSE_FRAMES)
	game.on_resume()
	tree.paused = false


func ended() -> bool:
	return count(&"finished") + count(&"failed") > 0


func count(signal_name: StringName) -> int:
	var found := 0
	for entry in signals:
		if entry[1] == signal_name:
			found += 1
	return found


## The arguments of every signal called [param signal_name], in order.
func arguments(signal_name: StringName) -> Array[Array]:
	var found: Array[Array] = []
	for entry in signals:
		if entry[1] == signal_name:
			found.append(entry.slice(2))
	return found


## The result of the first finished, or null.
func result() -> GameResult:
	var all := arguments(&"finished")
	return all[0][0] if not all.is_empty() else null


## Frees the game, as the session does when it discards a run.
func discard() -> void:
	feeder.active = false
	recorder.active = false
	if is_instance_valid(game):
		game.get_parent().remove_child(game)
		game.queue_free()


## The controls inside the game, the root excluded, that do not ignore touches.
func touchable_now() -> Array[String]:
	var found: Array[String] = []
	for node in game.find_children("*", "Control", true, false):
		var control := node as Control
		if control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			found.append(str(game.get_path_to(control)))
	return found


func _log(entry: Array) -> void:
	signals.append([recorder.ticks if recorder != null else 0] + entry)


func _watch(node: Node) -> void:
	var control := node as Control
	if control != null and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
		touchable.append(str(node.name))
	if not node.child_entered_tree.is_connected(_watch):
		node.child_entered_tree.connect(_watch)


## Sends the touches of each tick before the game runs it.
class Feeder:
	extends Node

	var game: MiniGame
	var active := false
	var source := Callable()
	## Extra touches by tick, sent after those of the source.
	var extra: Dictionary[int, Array] = {}
	var ticks := 0
	## For each tick, whether no finger was down after its touches were sent.
	var free_after: Array[bool] = []
	var _down: Dictionary[int, bool] = {}

	func _init() -> void:
		process_physics_priority = -1000

	func _physics_process(_delta: float) -> void:
		if not active:
			return
		var events: Array[InputEvent] = []
		if source.is_valid():
			events.assign(source.call(ticks, game.debug_snapshot()))
		events.append_array(extra.get(ticks, []))
		for event in events:
			send(event)
		free_after.append(_down.is_empty())
		ticks += 1

	## Sends one touch through the engine's input, as the device does.
	func send(event: InputEvent) -> void:
		var touch := event as InputEventScreenTouch
		if touch != null:
			if touch.pressed:
				_down[touch.index] = true
			else:
				_down.erase(touch.index)
		Input.parse_input_event(event)
		Input.flush_buffered_events()


## Keeps the snapshot after each tick and the frame in which the tick ran.
class Recorder:
	extends Node

	var game: MiniGame
	var active := false
	var ticks := 0
	var snapshots: Array[Dictionary] = []
	## Engine.get_process_frames() of each tick.
	var frames := PackedInt64Array()

	func _init() -> void:
		process_physics_priority = 1000

	func _physics_process(_delta: float) -> void:
		if not active:
			return
		var snapshot := game.debug_snapshot()
		snapshots.append(snapshot.duplicate(true))
		frames.append(Engine.get_process_frames())
		ticks += 1

	## SHA-256 over var_to_bytes of every snapshot, in order, as in replays.json.
	func digest() -> String:
		return ReplayRunner.digest(snapshots)

	## The number of ticks of each frame in which a tick ran, in order.
	func ticks_per_frame() -> PackedInt32Array:
		var counts := PackedInt32Array()
		var last := -1
		for frame in frames:
			if frame != last:
				counts.append(0)
				last = frame
			counts[counts.size() - 1] += 1
		return counts
