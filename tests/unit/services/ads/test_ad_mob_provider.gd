extends GutTest
## AdMobProvider without a phone (docs/services/advertising.md#admobprovider): the
## translations, the read-back rules of the request configuration, the failure answers
## when the plugin's native part is missing, and the choice of provider in App (step 7).
## The plugin itself is exercised on the device: DV-16, DV-19 (docs/testing/test-cases.md).

const CS := AdProvider.ConsentStatus

var _events: Array[String] = []


func before_each() -> void:
	_events.clear()


func _provider(unit: String) -> AdMobProvider:
	var provider := AdMobProvider.new(unit, true)
	add_child_autofree(provider)
	provider.consent_updated.connect(func(ok: bool) -> void: _events.append("consent_%s" % ok))
	provider.consent_form_loaded.connect(func(ok: bool) -> void: _events.append("form_%s" % ok))
	provider.consent_form_closed.connect(
		func(ok: bool) -> void: _events.append("form_closed_%s" % ok)
	)
	provider.privacy_options_closed.connect(
		func(ok: bool) -> void: _events.append("privacy_%s" % ok)
	)
	provider.initialized.connect(func(ok: bool) -> void: _events.append("initialized_%s" % ok))
	provider.ad_loaded.connect(func() -> void: _events.append("ad_loaded"))
	provider.ad_load_failed.connect(func(_reason: String) -> void: _events.append("load_failed"))
	provider.ad_opened.connect(func() -> void: _events.append("ad_opened"))
	provider.ad_closed.connect(func() -> void: _events.append("ad_closed"))
	provider.ad_open_failed.connect(func(_reason: String) -> void: _events.append("open_failed"))
	return provider


func test_status_translated_by_name() -> void:
	assert_eq(AdMobProvider.status_from_name("UNKNOWN"), CS.UNKNOWN)
	assert_eq(AdMobProvider.status_from_name("REQUIRED"), CS.REQUIRED)
	assert_eq(AdMobProvider.status_from_name("NOT_REQUIRED"), CS.NOT_REQUIRED)
	assert_eq(AdMobProvider.status_from_name("OBTAINED"), CS.OBTAINED)
	assert_eq(AdMobProvider.status_from_name(null), CS.UNKNOWN, "a value without a name")
	assert_eq(AdMobProvider.status_from_name("OTHER"), CS.UNKNOWN)


func test_privacy_entry_false_only_for_not_required() -> void:
	assert_false(AdMobProvider.privacy_entry_from_name("NOT_REQUIRED"))
	assert_true(AdMobProvider.privacy_entry_from_name("REQUIRED"))
	assert_true(AdMobProvider.privacy_entry_from_name("UNKNOWN"))
	assert_true(AdMobProvider.privacy_entry_from_name(null))


# docs/services/advertising.md#applying-the-request-configuration, steps 2 and 3.
func test_read_back_rules_of_the_request_configuration() -> void:
	assert_true(AdMobProvider.teen_holds("TEEN", "G"))
	assert_false(AdMobProvider.teen_holds("UNSPECIFIED", "G"))
	assert_false(AdMobProvider.teen_holds("TEEN", "PG"))
	assert_false(AdMobProvider.teen_holds("", ""), "nothing read back")
	assert_true(AdMobProvider.fallback_holds("G", "TRUE"))
	assert_true(AdMobProvider.fallback_holds("G", "true"))
	assert_true(AdMobProvider.fallback_holds("G", "1"))
	assert_false(AdMobProvider.fallback_holds("G", "UNSPECIFIED"))
	assert_false(AdMobProvider.fallback_holds("", "TRUE"))


func test_consent_test_region_mapping() -> void:
	assert_eq(int(AdMobProvider.debug_geography(0)), 0, "off")
	assert_eq(int(AdMobProvider.debug_geography(1)), 1, "EEA")
	assert_eq(int(AdMobProvider.debug_geography(2)), 2, "outside the EEA")


func test_without_the_native_plugin_every_operation_fails_later() -> void:
	assert_false(AdMobProvider.plugin_available(), "no native singletons on the desktop")
	var provider := _provider(AdUnits.TEST_INTERSTITIAL)
	assert_eq(provider.consent_status(), CS.UNKNOWN)
	assert_true(provider.privacy_options_required(), "true if unknown")
	provider.update_consent()
	provider.load_consent_form()
	provider.show_consent_form()
	provider.show_privacy_options()
	provider.initialize()
	provider.load_ad()
	provider.show_ad()
	provider.release_ad()
	provider.release_ad()
	assert_eq(_events, [] as Array[String], "never inside the call")
	await wait_physics_frames(2)
	var expected: Array[String] = [
		"consent_false",
		"form_false",
		"form_closed_false",
		"privacy_false",
		"initialized_false",
		"load_failed",
		"open_failed",
	]
	assert_eq(_events, expected)


func test_empty_unit_contacts_nothing() -> void:
	var provider := _provider("")
	assert_eq(provider.ad_unit(), "")
	provider.update_consent()
	provider.initialize()
	provider.load_ad()
	await wait_physics_frames(2)
	var expected: Array[String] = ["consent_false", "initialized_false", "load_failed"]
	assert_eq(_events, expected)


# Step 7 and TC-ADS-18 at the level of App.
func test_app_chooses_the_provider() -> void:
	var desktop := App.choose_provider(false, true, false)
	assert_true(desktop is MockAdProvider, "editor, desktop and tests")
	desktop.free()
	var cases := [
		[true, false, AdUnits.TEST_INTERSTITIAL],
		[true, true, AdUnits.TEST_INTERSTITIAL],
		[false, false, AdUnits.TEST_INTERSTITIAL],
		[false, true, AdUnits.LIVE_INTERSTITIAL],
	]
	for case: Array in cases:
		var provider := App.choose_provider(true, case[0], case[1])
		assert_true(provider is AdMobProvider, str(case))
		if provider is AdMobProvider:
			assert_eq((provider as AdMobProvider).ad_unit(), case[2], str(case))
		provider.free()
