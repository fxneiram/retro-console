class_name ShellRig
extends CanvasLayer
## A display root that holds one Shell with supplied services, for the scene tests of
## navigation (docs/architecture/scene-architecture.md#navigation-transitions). Real
## Settings and Records on a FakeLocalStore; fake audio, ads and diagnostics.

const SHELL := "res://shell/shell.tscn"
const FAKE_DEFINITION := "res://tests/fakes/fake_game/definition.tres"

var store := FakeLocalStore.new()
var settings: Settings
var records := Records.new(store)
var diagnostics := FakeDiagnostics.new()
var audio := FakeAudioService.new()
var ads := FakeAdsService.new()
var registry := GameRegistry.new()
var services: AppServices
var shell: Shell
var opened_urls: Array[String] = []
var url_result := OK
var left := 0


func _init(
	definition_paths: Array[String] = [FAKE_DEFINITION], languages: Array[StringName] = [&"es"]
) -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	settings = Settings.new(store, languages)
	registry.load_definitions(definition_paths)
	add_child(audio)
	add_child(ads)
	services = AppServices.new(
		store, settings, records, diagnostics, audio, ads, registry, FakeSeedSource.new([1, 2, 3])
	)


func open() -> Shell:
	shell = load(SHELL).instantiate()
	shell.setup(services)
	shell.url_opener = func(url: String) -> Error:
		opened_urls.append(url)
		return url_result
	shell.leave_requested.connect(func() -> void: left += 1)
	add_child(shell)
	return shell


## The base or cover that is visible in the screen column.
func top() -> Control:
	var column := shell.get_node(^"ScreenColumn")
	for index in range(column.get_child_count() - 1, -1, -1):
		var child := column.get_child(index) as Control
		if child != null and child.visible and not child.is_queued_for_deletion():
			return child
	return null


## The modal panel, or null.
func modal() -> Screen:
	for child in shell.get_node(^"ModalColumn").get_children():
		if child is Screen and not child.is_queued_for_deletion():
			return child
	return null


func cues() -> Array[StringName]:
	var result: Array[StringName] = []
	for entry in audio.calls:
		if entry[0] == &"play_cue":
			result.append(entry[1])
	return result
