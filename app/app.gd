class_name App
extends Node
## Composition root: creates the services in order, creates Shell and forwards the
## Android notifications (docs/architecture/component-responsibilities.md#app-the-composition-root,
## docs/architecture/game-lifecycle.md#foreground-screen-and-back). No Autoload (ADR-0003).

const SHELL := preload("res://shell/shell.tscn")
const STORE_DIRECTORY := "user://"

## Set only by tests, before App enters the tree. Null in the product.
var services: AppServices
## Moves the task to the background; replaced by tests.
var task_mover: Callable = _move_task_to_back

var _shell: Shell
var _has_foreground := true

@onready var _services_node: Node = $Services


func _ready() -> void:
	var supplied := services != null
	if not supplied:
		services = _create_services()
	_services_node.add_child(services.audio)
	_services_node.add_child(services.ads)
	# Step 3: the language.
	_apply_language()
	services.settings.changed.connect(_on_settings_changed)
	# Step 4: storage failures reported so far, then the later ones.
	for error in services.local_store.reported_failures():
		services.diagnostics.record_error(error.code, error.message)
	services.local_store.failed.connect(_on_storage_failed)
	# Step 8. Shell records the rejected registry entries (step 5).
	_shell = SHELL.instantiate()
	_shell.setup(services)
	_shell.leave_requested.connect(_on_leave_requested)
	add_child(_shell)
	# Step 9, after the library's first frame.
	get_tree().process_frame.connect(_begin_ads, CONNECT_ONE_SHOT)


func _notification(what: int) -> void:
	if _shell == null:
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if _has_foreground:
				_has_foreground = false
				_shell.foreground_lost()
				services.audio.suspend()
				services.diagnostics.set_foreground(false)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			if not _has_foreground:
				_has_foreground = true
				_shell.refresh_safe_area()
				services.audio.restore()
				_shell.foreground_gained()
				services.diagnostics.set_foreground(true)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_shell.handle_back()


## Steps 1, 2, 4, 5, 6 and 7 of the initialization order.
func _create_services() -> AppServices:
	var store := LocalStore.new(STORE_DIRECTORY)
	var settings := Settings.new(store, Languages.ACTIVE)
	var records := Records.new(store)
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	var diagnostics := Diagnostics.new(store, version, Time.get_ticks_msec, _unix_seconds)
	var registry := GameRegistry.new()
	registry.load_definitions(GameList.DEFINITION_PATHS)
	var seeds := SeedSource.new()
	var audio := AudioService.new()
	audio.name = "AudioService"
	audio.setup(settings)
	var ads := AdsService.new()
	ads.name = "AdsService"
	var provider := _choose_provider()
	provider.name = "AdProvider"
	ads.setup(provider, diagnostics, Time.get_ticks_msec, _unix_seconds)
	ads.add_child(provider)
	return AppServices.new(store, settings, records, diagnostics, audio, ads, registry, seeds)


func _choose_provider() -> AdProvider:
	return choose_provider(
		OS.has_feature("android"), OS.is_debug_build(), OS.has_feature("live_ads")
	)


## Step 7 (docs/services/advertising.md#which-provider-and-which-identifier): the mock
## outside Android; on Android the AdMob provider with the unit that AdUnits selects.
static func choose_provider(android: bool, debug_build: bool, live_ads: bool) -> AdProvider:
	if not android:
		return MockAdProvider.new()
	return AdMobProvider.new(AdUnits.select(debug_build, live_ads), debug_build)


static func _unix_seconds() -> int:
	return int(Time.get_unix_time_from_system())


func _apply_language() -> void:
	var settings := services.settings
	TranslationServer.set_locale(
		Languages.resolve(OS.get_locale(), settings.language, settings.languages)
	)


func _on_settings_changed(field: StringName) -> void:
	if field == &"language":
		_apply_language()


func _on_storage_failed(_document: StringName, error: GameError) -> void:
	services.diagnostics.record_error(error.code, error.message)


func _begin_ads() -> void:
	if is_inside_tree():
		services.ads.begin()


# docs/architecture/game-lifecycle.md#leaving-the-app
func _on_leave_requested() -> void:
	task_mover.call()


func _move_task_to_back() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var activity: Object = runtime.call("getActivity")
	if activity == null:
		return
	var move := func() -> void: activity.call("moveTaskToBack", true)
	activity.call("runOnUiThread", runtime.call("createRunnableFromGodotCallable", move))
