class_name AppRig
extends RefCounted
## Builds App with supplied services, for the scene tests of App
## (docs/architecture/component-responsibilities.md#services-supplied-by-a-test).

const APP := "res://app/app.tscn"
const FAKE_DEFINITION := "res://tests/fakes/fake_game/definition.tres"


## Fake audio, ads and diagnostics; real Settings and Records on a FakeLocalStore.
static func fake_services() -> AppServices:
	var store := FakeLocalStore.new()
	var registry := GameRegistry.new()
	registry.load_definitions([FAKE_DEFINITION])
	return AppServices.new(
		store,
		Settings.new(store, [&"es"]),
		Records.new(store),
		FakeDiagnostics.new(),
		FakeAudioService.new(),
		FakeAdsService.new(),
		registry,
		FakeSeedSource.new([1, 2, 3])
	)


## Every service real, on [param directory], with the mock ad provider and the fake game.
static func real_services(directory: String) -> AppServices:
	var store := LocalStore.new(directory)
	var settings := Settings.new(store, [&"es"])
	var diagnostics := Diagnostics.new(
		store, "test", Time.get_ticks_msec, func() -> int: return 1_800_000_000
	)
	var registry := GameRegistry.new()
	registry.load_definitions([FAKE_DEFINITION])
	var audio := AudioService.new()
	audio.setup(settings, func() -> bool: return false)
	var ads := AdsService.new()
	var provider := MockAdProvider.new()
	ads.setup(provider, diagnostics, Time.get_ticks_msec, func() -> int: return 1_800_000_000)
	ads.add_child(provider)
	return AppServices.new(
		store, settings, Records.new(store), diagnostics, audio, ads, registry, SeedSource.new()
	)


## An App that has not entered the tree, with [param services] and a recorded mover.
static func create(services: AppServices, moves: Array[int]) -> App:
	var app: App = load(APP).instantiate()
	app.services = services
	app.task_mover = func() -> void: moves.append(1)
	return app


## The visible base or cover of Shell's column.
static func top(app: App) -> Control:
	var column := app.get_node(^"Shell/ScreenColumn")
	for index in range(column.get_child_count() - 1, -1, -1):
		var child := column.get_child(index) as Control
		if child != null and child.visible and not child.is_queued_for_deletion():
			return child
	return null


static func modal(app: App) -> Screen:
	for child in app.get_node(^"Shell/ModalColumn").get_children():
		if child is Screen and not child.is_queued_for_deletion():
			return child
	return null
