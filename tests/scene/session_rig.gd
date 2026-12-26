class_name SessionRig
extends CanvasLayer
## A display root that holds one GameSession with supplied services, for the scene
## tests of the session (docs/architecture/game-lifecycle.md#validation). Real
## Settings and Records on a FakeLocalStore; fake audio, ads and diagnostics. It is a
## layer above the runner's own window, which would otherwise take taps on the top bar.

const THEME := "res://shared/theme/console_theme.tres"
const SESSION := "res://session/game_session.tscn"
const FAKE_DEFINITION := "res://tests/fakes/fake_game/definition.tres"
const SEEDS: Array[int] = [3_406_721_198, 2_912_005_377, 1_187_440_921, 4_021_336_570]

var store := FakeLocalStore.new()
var settings := Settings.new(store, [&"es"])
var records := Records.new(store)
var diagnostics := FakeDiagnostics.new()
var audio := FakeAudioService.new()
var ads := FakeAdsService.new()
var seeds := FakeSeedSource.new(SEEDS.duplicate())
var services: AppServices
var definition: GameDefinition = load(FAKE_DEFINITION)
var display := Control.new()
## The column of Shell; its safe area in window pixels, by default the whole window.
var column := SafeColumn.new()
var safe_px := Rect2i()
var session: GameSession
var events: Array[Array] = []


func _init() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	display.theme = load(THEME)
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(display)
	column.safe_area_reader = func() -> Rect2i:
		return (
			safe_px
			if safe_px.has_area()
			else Rect2i(Vector2i.ZERO, DisplayServer.window_get_size())
		)
	display.add_child(column)
	add_child(audio)
	add_child(ads)
	services = AppServices.new(
		store, settings, records, diagnostics, audio, ads, GameRegistry.new(), seeds
	)


## Creates the session for [param scene], or the fake game, and adds it.
func open(scene: PackedScene = null) -> GameSession:
	var packed := scene if scene != null else load(definition.scene_path) as PackedScene
	session = load(SESSION).instantiate()
	session.closed.connect(func() -> void: events.append([&"closed"]))
	session.failed.connect(
		func(error: GameError, before: bool) -> void: events.append([&"failed", error, before])
	)
	session.settings_requested.connect(func() -> void: events.append([&"settings_requested"]))
	session.notice_allowed_changed.connect(
		func(allowed: bool) -> void: events.append([&"notice", allowed])
	)
	session.setup(definition, packed, services)
	column.add_child(session)
	return session


func state_name() -> String:
	return GameSession.State.keys()[session.state]


## The names of the events emitted by the session, in order.
func event_names() -> Array[StringName]:
	var result: Array[StringName] = []
	for entry in events:
		result.append(entry[0])
	return result


## The visible session screen, or null.
func screen() -> Screen:
	var holder := session.get_node(^"SessionScreen")
	for child in holder.get_children():
		if child is Screen and not child.is_queued_for_deletion():
			return child
	return null


func hud() -> Hud:
	return session.get_node(^"PlayView/Hud")


func countdown() -> CountdownView:
	return session.get_node(^"PlayView/CountdownView")


func run_over() -> RunOverView:
	return session.get_node(^"PlayView/RunOverView")


func play_view() -> PlayView:
	return session.get_node(^"PlayView")


func playfield() -> Control:
	return session.get_node(^"PlayView/Playfield")


## The centre of a control in window coordinates, for a tap.
static func centre_of(control: Control) -> Vector2:
	return control.get_global_rect().get_center()
