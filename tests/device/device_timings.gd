class_name DeviceTimings
extends Node
## The timed actions of docs/testing/strategy.md#timed-actions, without GUT, so that
## they also run in a release build of the test app (DV-03). A navigation time runs
## from a simulated tap to RenderingServer.frame_post_draw of the first frame that
## shows the target. The shell uses the real games with fake audio, ads and
## diagnostics, so no ad comes between a run and its result.

signal progressed(line: String)

const NAVIGATION_TIMEOUT_MS := 10_000
## The repetitions of the strategy; a test may lower them.
var navigation_repetitions := 20
var step_repetitions := 10_000
var write_repetitions := 200
var definition_paths: Array[String] = GameList.DEFINITION_PATHS


## Runs every timed action and returns the report, one line per series.
func run_all() -> PackedStringArray:
	var report := PackedStringArray()
	for path in definition_paths:
		var id := String(load(path).id)
		var navigation := await time_navigation(path)
		_add(report, TimingStats.of(navigation["ready"]).line("Library to Ready, " + id))
		_add(report, TimingStats.of(navigation["again"]).line("Play again, " + id))
		_add(report, TimingStats.of(navigation["library"]).line("Library, " + id))
		_add(report, TimingStats.of(time_steps(path, step_repetitions)).line("step, " + id))
		await get_tree().process_frame
	var directory := "user://timings"
	_add(report, TimingStats.of(time_record_writes(directory, write_repetitions)).line("records"))
	return report


## Library to Ready, Play again to the first frame of the run, and Library to the
## library, each [member navigation_repetitions] times for the game of [param path].
## The first Library to Ready is the first opening of the game since the test app
## started.
func time_navigation(path: String) -> Dictionary:
	var times := {"ready": PackedInt64Array(), "again": PackedInt64Array()}
	times["library"] = PackedInt64Array()
	var rig := ShellRig.new([path])
	rig.services.seeds = SeedSource.new()
	# Above every other layer, GUT's own included, so that taps reach the shell.
	rig.layer = 129
	add_child(rig)
	# As ShellRig.open, with the safe area set before the library is laid out.
	rig.shell = load(ShellRig.SHELL).instantiate()
	for column: String in ["ScreenColumn", "ModalColumn"]:
		(rig.shell.get_node(column) as SafeColumn).safe_area_reader = safe_area
	rig.shell.setup(rig.services)
	rig.add_child(rig.shell)
	await _until(func() -> bool: return _ready_library(rig) != null)
	for repetition in navigation_repetitions:
		if not await _navigate_once(rig, times):
			push_warning("DeviceTimings: %s stopped after a timeout" % path)
			break
	get_tree().paused = false
	rig.queue_free()
	await get_tree().process_frame
	return times


## One round of the three navigation times; false after a timeout.
func _navigate_once(rig: ShellRig, times: Dictionary) -> bool:
	var library := _ready_library(rig)
	if library == null:
		return false
	var to_ready := await _time_tap(
		library.entries()[0], func() -> bool: return _ready_session(rig) != null
	)
	var session := _ready_session(rig)
	if to_ready < 0 or session == null:
		return false
	times["ready"].append(to_ready)
	if not await _until(func() -> bool: return _screen_of(session, "ReadyScreen") != null):
		return false
	_play(session)
	if not await _until(func() -> bool: return session.state == GameSession.State.PLAYING):
		return false
	_finish(session)
	if not await _until(func() -> bool: return _result(session) != null):
		return false
	var again := await _time_tap(
		_result(session).get_node(^"Actions/PlayAgainButton"),
		func() -> bool: return session.state == GameSession.State.PLAYING
	)
	if again < 0:
		return false
	times["again"].append(again)
	_finish(session)
	if not await _until(func() -> bool: return _result(session) != null):
		return false
	var to_library := await _time_tap(
		_result(session).get_node(^"Actions/LibraryButton"),
		func() -> bool: return _ready_library(rig) != null
	)
	if to_library < 0:
		return false
	times["library"].append(to_library)
	return true


## [param count] calls of step on the rules of the game of [param path], in µs. The
## steps are those of the game's replays, which include one that reaches the
## highest difficulty, repeated from the first entry until [param count] are timed.
static func time_steps(path: String, count: int) -> PackedInt64Array:
	var times := PackedInt64Array()
	var rules_script := ContractGames.rules_script(path)
	var entries := ContractGames.replays(path)
	if entries.is_empty():
		return times
	var index := 0
	while times.size() < count:
		var entry: Dictionary = entries[index % entries.size()]
		index += 1
		var rules: RefCounted = rules_script.new(int(entry["seed"]))
		var by_tick := ReplayRunner.actions_by_tick(entry)
		for tick in int(entry["ticks"]):
			var actions: PackedInt32Array = by_tick.get(tick, PackedInt32Array())
			var start := Time.get_ticks_usec()
			rules.call(&"step", actions)
			times.append(Time.get_ticks_usec() - start)
			if times.size() == count:
				break
	return times


## [param count] writes of a records document with the five games, in µs, through a
## LocalStore on [param directory].
static func time_record_writes(directory: String, count: int) -> PackedInt64Array:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var store := LocalStore.new(directory)
	var best := {}
	for path in GameList.DEFINITION_PATHS:
		best[String(load(path).id)] = 1_234_567
	var times := PackedInt64Array()
	for i in count:
		best["reflex_grid"] = i
		var start := Time.get_ticks_usec()
		store.write_document(Records.DOCUMENT, {"best": best, "version": Records.VERSION})
		times.append(Time.get_ticks_usec() - start)
	return times


## The display's safe area, or the whole window where the display has none, as
## without a display on a computer.
static func safe_area() -> Rect2i:
	var area := DisplayServer.get_display_safe_area()
	if area.has_area():
		return area
	return Rect2i(Vector2i.ZERO, (Engine.get_main_loop() as SceneTree).root.size)


## The window position of the centre of [param control].
static func window_centre(control: Control) -> Vector2:
	var canvas := control.get_global_transform_with_canvas() * (control.size / 2.0)
	return control.get_viewport().get_final_transform() * canvas


func _add(report: PackedStringArray, line: String) -> void:
	report.append(line)
	progressed.emit(line)


## Taps the centre of [param control] once it accepts input, and returns the µs
## until the frame that first shows [param target] was drawn; -1 on a timeout.
func _time_tap(control: Control, target: Callable) -> int:
	await _until(func() -> bool: return _accepts(control))
	var at := window_centre(control)
	var start := Time.get_ticks_usec()
	TestSupport.press(at)
	await get_tree().process_frame
	TestSupport.release(at)
	if not await _until(target):
		return -1
	if DisplayServer.get_name() == "headless":
		# Nothing is drawn without a display, and frame_post_draw never comes.
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
	return Time.get_ticks_usec() - start


func _until(condition: Callable) -> bool:
	return await TestSupport.wait_real(get_tree(), condition, NAVIGATION_TIMEOUT_MS)


static func _accepts(control: Control) -> bool:
	if control is BaseButton and (control as BaseButton).disabled:
		return false
	var node: Node = control
	while node != null:
		if node is Screen:
			return (node as Screen).accepts_input
		node = node.get_parent()
	return true


static func _ready_library(rig: ShellRig) -> LibraryScreen:
	var library := rig.top() as LibraryScreen
	return library if library != null and library.accepts_input else null


static func _ready_session(rig: ShellRig) -> GameSession:
	var session := rig.top() as GameSession
	if session != null and session.state == GameSession.State.READY:
		return session
	return null


static func _result(session: GameSession) -> ResultScreen:
	if session.state != GameSession.State.RESULT:
		return null
	return _screen_of(session, "ResultScreen") as ResultScreen


## The screen of the session whose script class is [param type], once it accepts input.
static func _screen_of(session: GameSession, type: String) -> Screen:
	for child in session.get_node(^"SessionScreen").get_children():
		var screen := child as Screen
		if screen != null and screen.get_script().get_global_name() == type:
			return screen if screen.accepts_input else null
	return null


## Presses Play on the Ready screen; not timed.
static func _play(session: GameSession) -> void:
	var ready_screen := _screen_of(session, "ReadyScreen")
	if ready_screen != null:
		(ready_screen.get_node(^"Actions/PlayButton") as Button).pressed.emit()


## Ends the run as the game would, with score 0.
static func _finish(session: GameSession) -> void:
	for game in session.find_children("*", "", true, false):
		if game is MiniGame:
			(game as MiniGame).finished.emit(GameResult.new(0))
			return
