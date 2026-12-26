extends GutTest
## Scene tests of Shell (docs/architecture/scene-architecture.md#navigation-transitions):
## TC-NAV-02 to 04 and 06 to 12 for the shell, TC-LIB-02 to 04 and 06 to 08,
## TC-SET-01, 02 and 05, TC-ERR-01 for the shell dialogs, TC-ERR-02.

const SECOND_DEFINITION := "res://tests/scene/fixtures/second_definition.tres"

var _rig: ShellRig


func before_each() -> void:
	FakeGame.reset()


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()
	await _frames(2)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


func _open(rig: ShellRig = null) -> Shell:
	_rig = rig if rig != null else ShellRig.new()
	add_child_autofree(_rig)
	var shell := _rig.open()
	await _frames(2)
	return shell


func _library() -> LibraryScreen:
	return _rig.top() as LibraryScreen


func _press(screen: Control, path: String) -> void:
	(screen.get_node(path) as Button).pressed.emit()


func _wait_for(condition: Callable) -> bool:
	return await TestSupport.wait_real(get_tree(), condition, 5000)


# TC-LIB-02
func test_library_lists_games_with_records() -> void:
	var rig := ShellRig.new([ShellRig.FAKE_DEFINITION, SECOND_DEFINITION])
	rig.records.submit(&"fake_game", 120)
	await _open(rig)
	var entries := _library().entries()
	assert_eq(entries.size(), 2)
	assert_eq(entries[0].definition.id, &"fake_game")
	assert_true(entries[0].get_node(^"Row/Record/BestValue").visible)
	assert_eq((entries[0].get_node(^"Row/Record/BestValue") as Label).text, "120")
	assert_false(entries[1].get_node(^"Row/Record/BestValue").visible)
	assert_true(entries[1].get_node(^"Row/Record/NoRecord").visible)
	assert_eq((_library().get_node(^"TopBar/Title") as Label).text, "Faxavi Retro Experience")


# TC-LIB-03
func test_empty_library_shows_message() -> void:
	await _open(ShellRig.new([]))
	assert_not_null(_library().get_node_or_null(^"EmptyMessage"))
	assert_true(_library().entries().is_empty())


# TC-LIB-04
func test_records_refresh_while_open() -> void:
	await _open()
	_rig.records.submit(&"fake_game", 45)
	var value := _library().entries()[0].get_node(^"Row/Record/BestValue") as Label
	assert_eq(value.text, "45")


# TC-NAV-02, TC-NAV-03, TC-LIB-06
func test_play_loads_and_opens_the_session() -> void:
	await _open()
	_library().entries()[0].pressed.emit()
	assert_true(_rig.modal() is LoadingPanel)
	assert_true(_rig.cues().has(&"ui_press"))
	assert_true(await _wait_for(func() -> bool: return _rig.top() is GameSession))
	assert_null(_rig.modal())
	assert_false((_rig.shell.get_node(^"ModalBlocker") as ColorRect).visible)


# TC-NAV-04, TC-ERR-01
func test_load_failure_shows_dialog_and_records_error() -> void:
	await _open()
	var definition := _rig.registry.find(&"fake_game")
	var path := definition.scene_path
	# A resource that is not a scene.
	definition.scene_path = ShellRig.FAKE_DEFINITION
	_library().entries()[0].pressed.emit()
	assert_true(await _wait_for(func() -> bool: return _rig.modal() is DialogPanel))
	definition.scene_path = path
	assert_true(_rig.cues().has(&"ui_error"))
	var codes: Array = []
	for entry in _rig.diagnostics.calls:
		if entry[0] == &"record_error":
			codes.append(entry[1])
	assert_true(codes.has(GameLoader.CODE))
	await _frames(2)
	_rig.modal().handle_back()
	assert_null(_rig.modal())
	assert_true(_rig.top() is LibraryScreen)


# TC-NAV-06 (cancel while loading)
func test_back_cancels_loading() -> void:
	await _open()
	_library().entries()[0].pressed.emit()
	await _frames(2)
	_rig.shell.handle_back()
	assert_null(_rig.modal())
	await _frames(30)
	assert_true(_rig.top() is LibraryScreen)
	assert_true(_library().accepts_input)


# TC-NAV-07 (close a session)
func test_closing_session_returns_to_library_with_last_played() -> void:
	var rig := ShellRig.new([ShellRig.FAKE_DEFINITION, SECOND_DEFINITION])
	await _open(rig)
	_library().entries()[0].pressed.emit()
	assert_true(await _wait_for(func() -> bool: return _rig.top() is GameSession))
	await _frames(2)
	(_rig.top() as GameSession).closed.emit()
	await _frames(2)
	assert_true(_rig.top() is LibraryScreen)
	assert_true(_library().entries()[0].is_highlighted())
	assert_false(_library().entries()[1].is_highlighted())
	assert_eq(_library().entries()[0].theme_type_variation, &"LastPlayedEntry")


# TC-NAV-08, TC-SET-01
func test_settings_open_and_close() -> void:
	await _open()
	var library := _library()
	_press(library, "TopBar/SettingsButton")
	await _frames(2)
	assert_true(_rig.top() is SettingsScreen)
	assert_false(library.visible)
	_rig.shell.handle_back()
	await _frames(2)
	assert_eq(_rig.top(), library)
	assert_true(library.accepts_input)
	assert_true(_rig.cues().has(&"ui_back"))


# TC-SET-02
func test_selectors_write_settings_at_once() -> void:
	await _open()
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	var screen := _rig.top()
	var before := _rig.settings.music_level
	_press(screen, "List/Items/Music/Row/PreviousButton")
	assert_eq(_rig.settings.music_level, before - 1)
	assert_true(_rig.cues().has(&"ui_step"))
	_press(screen, "List/Items/ScreenEffects/Row/NextButton")
	assert_eq(_rig.settings.screen_effects, Settings.ScreenEffects.REDUCED)
	assert_null(screen.get_node_or_null(^"List/Items/Language"))


# TC-SET-02 (ends of a range)
func test_selector_buttons_disable_at_the_ends() -> void:
	await _open()
	_rig.settings.effects_level = Settings.MAX_LEVEL
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	var row := _rig.top().get_node(^"List/Items/SoundEffects/Row")
	assert_true((row.get_node(^"NextButton") as Button).disabled)
	assert_false((row.get_node(^"PreviousButton") as Button).disabled)


# TC-SET-05, TC-NAV-09
func test_erase_records_after_confirmation() -> void:
	var rig := ShellRig.new()
	rig.records.submit(&"fake_game", 70)
	await _open(rig)
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	_press(_rig.top(), "List/Items/EraseButton")
	await _frames(2)
	var dialog := _rig.modal() as DialogPanel
	assert_not_null(dialog)
	_rig.shell.handle_back()
	assert_null(_rig.modal())
	assert_eq(_rig.records.best(&"fake_game"), 70)
	_press(_rig.top(), "List/Items/EraseButton")
	await _frames(2)
	_press(_rig.modal(), "Panel/Column/ConfirmButton")
	assert_null(_rig.modal())
	assert_eq(_rig.records.best(&"fake_game"), Records.NO_RECORD)
	assert_true((_rig.top() as Screen).accepts_input)


# TC-NAV-10
func test_policy_opens_the_address_or_shows_it() -> void:
	await _open()
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	_press(_rig.top(), "List/Items/PrivacyPolicyButton")
	assert_eq(_rig.opened_urls, [Shell.POLICY_URL] as Array[String])
	assert_null(_rig.modal())
	_rig.url_result = FAILED
	await _frames(2)
	_press(_rig.top(), "List/Items/PrivacyPolicyButton")
	var dialog := _rig.modal() as DialogPanel
	assert_not_null(dialog)
	assert_string_contains(
		(dialog.get_node(^"Panel/Column/Message") as Label).text, Shell.POLICY_URL
	)


# TC-NAV-11
func test_privacy_options_button_follows_the_ads_service() -> void:
	var rig := ShellRig.new()
	rig.ads.privacy_entry = false
	await _open(rig)
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	assert_null(_rig.top().get_node_or_null(^"List/Items/PrivacyOptionsButton"))
	_rig.shell.handle_back()
	await _frames(2)
	_rig.ads.privacy_entry = true
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	_press(_rig.top(), "List/Items/PrivacyOptionsButton")
	assert_true(_rig.ads.calls.has(&"open_privacy_options"))
	_rig.ads.privacy_options_finished.emit(false)
	assert_true(_rig.modal() is DialogPanel)


# TC-NAV-12
func test_credits_list_sections_and_return_to_settings() -> void:
	await _open()
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	_press(_rig.top(), "List/Items/CreditsButton")
	await _frames(2)
	var credits := _rig.top() as CreditsScreen
	assert_not_null(credits)
	var expected := CreditsScreen.sections().size()
	assert_true(
		await _wait_for(
			func() -> bool: return credits.get_node(^"List/Items").get_child_count() == expected
		)
	)
	var first := (credits.get_node(^"List/Items/Section0") as Label).text
	assert_string_contains(first, "Faxavi Games")
	var others := (credits.get_node(^"List/Items/Section2") as Label).text
	assert_string_contains(others, "Share Tech Mono")
	assert_string_contains(others, "SIL OPEN FONT LICENSE")
	_rig.shell.handle_back()
	await _frames(2)
	assert_true(_rig.top() is SettingsScreen)
	assert_true((_rig.top() as Screen).accepts_input)


# TC-LIB-07
func test_back_on_library_asks_to_leave() -> void:
	await _open()
	_rig.shell.handle_back()
	assert_eq(_rig.left, 1)
	assert_true(_library().accepts_input)


# TC-LIB-08
func test_consent_form_is_presented_on_the_library_only() -> void:
	await _open()
	_press(_library(), "TopBar/SettingsButton")
	await _frames(2)
	_rig.ads.form_ready = true
	_rig.ads.consent_form_ready.emit()
	assert_false(_rig.ads.calls.has(&"present_consent_form"))
	_rig.shell.handle_back()
	await _frames(2)
	assert_true(_rig.ads.calls.has(&"present_consent_form"))


# TC-ERR-02
func test_storage_failure_shows_one_notice() -> void:
	await _open()
	var error := GameError.new(LocalStore.WRITE_CODE, "disk full")
	_rig.store.failed.emit(&"records", error)
	assert_true(await _wait_for(func() -> bool: return _rig.modal() is DialogPanel))
	var message := (_rig.modal().get_node(^"Panel/Column/Message") as Label).text
	assert_eq(message, tr(&"MSG_STORAGE_FAILED"))
	_rig.modal().handle_back()
	await _frames(2)
	_rig.store.failed.emit(&"records", error)
	await _frames(3)
	assert_null(_rig.modal())


# TC-NAV-03 (rejected definitions)
func test_rejected_definitions_are_recorded() -> void:
	await _open(ShellRig.new(["res://tests/scene/fixtures/missing_definition.tres"]))
	var codes: Array = []
	for entry in _rig.diagnostics.calls:
		if entry[0] == &"record_error":
			codes.append(entry[1])
	assert_true(codes.has(GameRegistry.CODE))
