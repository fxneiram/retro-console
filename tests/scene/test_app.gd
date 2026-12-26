extends GutTest
## Scene tests of App (docs/architecture/game-lifecycle.md#foreground-screen-and-back):
## TC-NAV-01, TC-LIF-01 to TC-LIF-03, and TC-REC-03 for the removal of App.

const OUT := App.NOTIFICATION_APPLICATION_FOCUS_OUT
const IN := App.NOTIFICATION_APPLICATION_FOCUS_IN

var _moves: Array[int] = []


func before_each() -> void:
	FakeGame.reset()
	_moves.clear()


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()
	await _frames(2)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


func _start(services: AppServices) -> App:
	var app := AppRig.create(services, _moves)
	add_child_autofree(app)
	await _frames(3)
	return app


func _wait_for(condition: Callable) -> bool:
	return await TestSupport.wait_real(get_tree(), condition, 5000)


## Opens the fake game from the library and presses Play.
func _playing(app: App) -> GameSession:
	(AppRig.top(app) as LibraryScreen).entries()[0].pressed.emit()
	assert_true(await _wait_for(func() -> bool: return AppRig.top(app) is GameSession))
	await _frames(2)
	var session := AppRig.top(app) as GameSession
	var holder := session.get_node(^"SessionScreen")
	for child in holder.get_children():
		if child is ReadyScreen:
			(child as ReadyScreen).play_pressed.emit()
	await _frames(2)
	assert_eq(session.state, GameSession.State.PLAYING)
	return session


func _calls(list: Array, kind: StringName) -> int:
	var count := 0
	for entry: Variant in list:
		var name_of: Variant = entry[0] if entry is Array else entry
		if name_of == kind:
			count += 1
	return count


# TC-NAV-01
func test_starts_on_the_library() -> void:
	var services := AppRig.fake_services()
	var app: App = await _start(services)
	assert_true(await _wait_for(func() -> bool: return (AppRig.top(app) as Screen).accepts_input))
	assert_true(AppRig.top(app) is LibraryScreen)
	assert_eq(app.get_node(^"Shell/ScreenColumn").get_child_count(), 1)
	assert_null(AppRig.modal(app))
	assert_false(get_tree().paused)
	assert_eq(services.audio.get_parent(), app.get_node(^"Services"))
	assert_eq(services.ads.get_parent(), app.get_node(^"Services"))


# Step 9 of the initialization order.
func test_ads_begin_after_the_first_frame() -> void:
	var services := AppRig.fake_services()
	var app := AppRig.create(services, _moves)
	add_child_autofree(app)
	var ads := services.ads as FakeAdsService
	assert_false(ads.calls.has(&"begin"))
	await _frames(2)
	assert_eq(_calls(ads.calls, &"begin"), 1)


# TC-LIF-01
func test_repeated_notifications_count_once() -> void:
	var services := AppRig.fake_services()
	var app: App = await _start(services)
	var session := await _playing(app)
	app.notification(OUT)
	app.notification(OUT)
	app.notification(IN)
	app.notification(IN)
	var audio := (services.audio as FakeAudioService).calls
	assert_eq(_calls(audio, &"suspend"), 1)
	assert_eq(_calls(audio, &"restore"), 1)
	var foreground: Array = []
	for entry in (services.diagnostics as FakeDiagnostics).calls:
		if entry[0] == &"set_foreground":
			foreground.append(entry[1])
	assert_eq(foreground, [false, true])
	assert_eq(session.state, GameSession.State.PAUSED)


# TC-LIF-02: library and settings do not change; a run comes back paused.
func test_states_on_return() -> void:
	var services := AppRig.fake_services()
	var app: App = await _start(services)
	var library := AppRig.top(app)
	app.notification(OUT)
	app.notification(IN)
	await _frames(600)
	assert_eq(AppRig.top(app), library)
	assert_true((library as Screen).accepts_input)
	(library.get_node(^"TopBar/SettingsButton") as Button).pressed.emit()
	await _frames(2)
	var settings := AppRig.top(app)
	app.notification(OUT)
	app.notification(IN)
	await _frames(600)
	assert_eq(AppRig.top(app), settings)
	assert_true((settings as Screen).accepts_input)
	app.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	var session := await _playing(app)
	app.notification(OUT)
	app.notification(IN)
	await _frames(600)
	assert_eq(session.state, GameSession.State.PAUSED)


# Back is forwarded to Shell; Back in the library moves the task to the background.
func test_back_in_library_leaves() -> void:
	var app: App = await _start(AppRig.fake_services())
	app.notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_eq(_moves.size(), 1)
	assert_true((AppRig.top(app) as Screen).accepts_input)


# TC-LIF-03 and TC-REC-03 for the removal of App.
func test_restart_after_removal_during_a_run() -> void:
	var directory := TestSupport.new_directory()
	var first := AppRig.real_services(directory)
	first.records.submit(&"fake_game", 5)
	first.settings.music_level = 3
	var before := TestSupport.read_file(directory, "records.json")
	var app: App = await _start(first)
	await _playing(app)
	FakeGame.latest().set_score(50)
	remove_child(app)
	app.free()
	await _frames(2)
	assert_eq(TestSupport.read_file(directory, "records.json"), before)
	var second := AppRig.real_services(directory)
	var again: App = await _start(second)
	assert_true(await _wait_for(func() -> bool: return AppRig.top(again) is LibraryScreen))
	await _frames(2)
	var entry := (AppRig.top(again) as LibraryScreen).entries()[0]
	assert_eq((entry.get_node(^"Row/Record/BestValue") as Label).text, "5")
	assert_eq(second.settings.music_level, 3)
	assert_null(AppRig.modal(again))


## A tap in window pixels on the centre of [param control].
func _tap(control: Control) -> void:
	var centre := control.get_global_rect().get_center()
	TestSupport.tap(control.get_viewport().get_final_transform() * centre)


# App is ALWAYS, so the screens of a paused session are drawn and take taps
# (docs/architecture/scene-architecture.md). Added after the phone showed a blank
# screen in Ready (#52 follow-up): real taps open a game and press Play.
func test_paused_session_screens_are_visible_and_take_taps() -> void:
	var app: App = await _start(AppRig.fake_services())
	assert_eq(app.process_mode, Node.PROCESS_MODE_ALWAYS)
	assert_true(await _wait_for(func() -> bool: return (AppRig.top(app) as Screen).accepts_input))
	_tap((AppRig.top(app) as LibraryScreen).entries()[0])
	assert_true(await _wait_for(func() -> bool: return AppRig.top(app) is GameSession))
	var session := AppRig.top(app) as GameSession
	await _frames(30)
	assert_true(get_tree().paused, "Ready keeps the tree paused")
	var screen: ReadyScreen = null
	for child in session.get_node(^"SessionScreen").get_children():
		if child is ReadyScreen:
			screen = child
	assert_not_null(screen)
	assert_eq(screen.modulate.a, 1.0, "the entrance motion has ended")
	assert_true(screen.can_process())
	_tap(screen.get_node(^"Actions/PlayButton"))
	await _frames(2)
	assert_ne(session.state, GameSession.State.READY, "a tap on Play starts the run")
