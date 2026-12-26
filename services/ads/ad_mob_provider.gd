class_name AdMobProvider
extends AdProvider
## The real provider, through the Poing Studios plugin 5.1.0 (ADR-0002). The only file
## that names the plugin (docs/services/advertising.md#admobprovider, TC-CHK-09).
## Without the plugin's native singletons, or with an empty ad unit, nothing is
## contacted and every operation answers with its failure signal.

## Native singletons that the operations need; all exist only in an Android build.
const SINGLETONS: Array[String] = [
	"PoingGodotAdMob",
	"PoingGodotAdMobConsentInformation",
	"PoingGodotAdMobUserMessagingPlatform",
	"PoingGodotAdMobInterstitialAd",
]
## Package of the Google SDK, reached with JavaClassWrapper for the age treatment.
const SDK := "com.google.android.libraries.ads.mobile.sdk"
const TREATMENT := "TEEN"
const RATING := "G"

var _unit: String
var _debug_build: bool
var _form: ConsentForm
var _ad: InterstitialAd
## Rises when an ad or a load is given up, so that its late result is dropped.
var _ad_generation := 0
var _sdk_started := false


func _init(unit: String, debug_build: bool) -> void:
	_unit = unit
	_debug_build = debug_build


## The ad unit that this provider requests; empty contacts nothing.
func ad_unit() -> String:
	return _unit


## True when the plugin's native part is in this build.
static func plugin_available() -> bool:
	for singleton in SINGLETONS:
		if not Engine.has_singleton(singleton):
			return false
	return true


## The plugin's status, translated by name; any other value is UNKNOWN.
static func status_from_name(status_name: Variant) -> ConsentStatus:
	match str(status_name):
		"REQUIRED":
			return ConsentStatus.REQUIRED
		"NOT_REQUIRED":
			return ConsentStatus.NOT_REQUIRED
		"OBTAINED":
			return ConsentStatus.OBTAINED
	return ConsentStatus.UNKNOWN


## False only for NOT_REQUIRED; REQUIRED and UNKNOWN need the entry.
static func privacy_entry_from_name(requirement_name: Variant) -> bool:
	return str(requirement_name) != "NOT_REQUIRED"


## Step 2 of the request configuration: both values read back as set.
static func teen_holds(treatment: String, rating: String) -> bool:
	return treatment == TREATMENT and rating == RATING


## Step 3: the rating and the stricter tag for under age of consent read back.
static func fallback_holds(rating: String, under_age: String) -> bool:
	return rating == RATING and under_age.to_lower() in ["true", "1"]


## The plugin's region for CONSENT_TEST_REGION: 1 EEA, 2 outside, otherwise off.
static func debug_geography(region: int) -> DebugGeography.Values:
	match region:
		1:
			return DebugGeography.Values.EEA
		2:
			return DebugGeography.Values.NOT_EEA
	return DebugGeography.Values.DISABLED


func update_consent() -> void:
	if not _usable():
		consent_updated.emit.call_deferred(false)
		return
	var request := ConsentRequestParameters.new()
	if _debug_build and AdUnits.CONSENT_TEST_REGION != 0:
		var settings := ConsentDebugSettings.new()
		settings.debug_geography = debug_geography(AdUnits.CONSENT_TEST_REGION)
		settings.test_device_hashed_ids = AdUnits.CONSENT_TEST_DEVICES.duplicate()
		request.consent_debug_settings = settings
	UserMessagingPlatform.consent_information.update(
		request,
		func() -> void: consent_updated.emit.call_deferred(true),
		func(_error: FormError) -> void: consent_updated.emit.call_deferred(false)
	)


func consent_status() -> ConsentStatus:
	if not plugin_available():
		return ConsentStatus.UNKNOWN
	var value: int = UserMessagingPlatform.consent_information.get_consent_status()
	return status_from_name(ConsentInformation.ConsentStatus.find_key(value))


func privacy_options_required() -> bool:
	if not plugin_available():
		return true
	var info := UserMessagingPlatform.consent_information
	var value: int = info.get_privacy_options_requirement_status()
	return privacy_entry_from_name(
		ConsentInformation.PrivacyOptionsRequirementStatus.find_key(value)
	)


func load_consent_form() -> void:
	if (
		not _usable()
		or not UserMessagingPlatform.consent_information.get_is_consent_form_available()
	):
		consent_form_loaded.emit.call_deferred(false)
		return
	UserMessagingPlatform.load_consent_form(
		func(form: ConsentForm) -> void:
			_form = form
			consent_form_loaded.emit.call_deferred(true),
		func(_error: FormError) -> void: consent_form_loaded.emit.call_deferred(false)
	)


func show_consent_form() -> void:
	var form := _form
	_form = null
	if form == null or not _usable():
		consent_form_closed.emit.call_deferred(false)
		return
	form.show(func(error: FormError) -> void: consent_form_closed.emit.call_deferred(error == null))


func show_privacy_options() -> void:
	if not _usable():
		privacy_options_closed.emit.call_deferred(false)
		return
	UserMessagingPlatform.show_privacy_options_form(
		func(error: FormError) -> void: privacy_options_closed.emit.call_deferred(error == null)
	)


## Starts the SDK once, then applies the request configuration after its completion
## callback. A later call only repeats the configuration.
func initialize() -> void:
	if not _usable():
		initialized.emit.call_deferred(false)
		return
	if _sdk_started:
		_configure.call_deferred()
		return
	var listener := OnInitializationCompleteListener.new()
	listener.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_sdk_started = true
		_configure.call_deferred()
	MobileAds.initialize(listener)


func load_ad() -> void:
	_give_up_ad()
	if not _usable():
		ad_load_failed.emit.call_deferred("plugin or ad unit missing")
		return
	var generation := _ad_generation
	var callback := InterstitialAdLoadCallback.new()
	callback.on_ad_loaded = func(ad: InterstitialAd) -> void: _on_ad_loaded(generation, ad)
	callback.on_ad_failed_to_load = func(error: AdError) -> void:
		if generation == _ad_generation:
			ad_load_failed.emit.call_deferred(_reason(error))
	InterstitialAdLoader.new().load(_unit, AdRequest.new(), callback)


func show_ad() -> void:
	if _ad == null:
		ad_open_failed.emit.call_deferred("no ad")
		return
	_ad.show()


func release_ad() -> void:
	_give_up_ad()


func _usable() -> bool:
	return plugin_available() and AdUnits.is_usable(_unit)


func _give_up_ad() -> void:
	_ad_generation += 1
	if _ad != null:
		# Required by the plugin to avoid a leak; harmless for an ad that never opened.
		_ad.destroy()
		_ad = null


func _on_ad_loaded(generation: int, ad: InterstitialAd) -> void:
	if generation != _ad_generation:
		ad.destroy()
		return
	var content := ad.full_screen_content_callback
	content.on_ad_showed_full_screen_content = func() -> void:
		if generation == _ad_generation:
			ad_opened.emit()
	content.on_ad_dismissed_full_screen_content = func() -> void:
		if generation == _ad_generation:
			ad_closed.emit()
	content.on_ad_failed_to_show_full_screen_content = func(error: AdError) -> void:
		if generation == _ad_generation:
			ad_open_failed.emit(_reason(error))
	_ad = ad
	ad_loaded.emit.call_deferred()


static func _reason(error: AdError) -> String:
	if error == null:
		return "unknown"
	return "%d %s" % [error.code, error.message]


# docs/services/advertising.md#applying-the-request-configuration. Steps 1 and 3 are
# never combined: each call replaces the whole configuration.
func _configure() -> void:
	var ok := _apply_teen()
	if not ok:
		ok = _apply_fallback()
	initialized.emit(ok)


## Steps 1 and 2: TEEN and G, built in the SDK itself and read back.
func _apply_teen() -> bool:
	var mobile_ads: Object = JavaClassWrapper.wrap(SDK + ".MobileAds")
	var builder_class: Object = JavaClassWrapper.wrap(SDK + ".common.RequestConfiguration$Builder")
	var treatments: Object = JavaClassWrapper.wrap(SDK + ".common.AgeRestrictedTreatment")
	var ratings: Object = JavaClassWrapper.wrap(
		SDK + ".common.RequestConfiguration$MaxAdContentRating"
	)
	if mobile_ads == null or builder_class == null or treatments == null or ratings == null:
		return false
	var treatment: Object = _value_named(treatments.call("values"), TREATMENT)
	var rating: Object = _value_named(ratings.call("values"), RATING)
	var builder: Object = builder_class.call("RequestConfiguration$Builder")
	if treatment == null or rating == null or builder == null:
		return false
	builder.call("setAgeRestrictedTreatment", treatment)
	builder.call("setMaxAdContentRating", rating)
	mobile_ads.call("setRequestConfiguration", builder.call("build"))
	var held: Object = mobile_ads.call("getRequestConfiguration")
	var read_treatment := _text(held, "getAgeRestrictedTreatment")
	var read_rating := _text(held, "getMaxAdContentRating")
	_print_read_back("TEEN", read_treatment, read_rating, _text(held, "getTagForUnderAgeOfConsent"))
	return teen_holds(read_treatment, read_rating)


## Step 3: the plugin's own configuration, rating G and the stricter older tag.
func _apply_fallback() -> bool:
	var configuration := RequestConfiguration.new()
	configuration.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_G
	configuration.tag_for_under_age_of_consent = (RequestConfiguration.TagForUnderAgeOfConsent.TRUE)
	MobileAds.set_request_configuration(configuration)
	var mobile_ads: Object = JavaClassWrapper.wrap(SDK + ".MobileAds")
	if mobile_ads == null:
		return false
	var held: Object = mobile_ads.call("getRequestConfiguration")
	var read_rating := _text(held, "getMaxAdContentRating")
	var read_under_age := _text(held, "getTagForUnderAgeOfConsent")
	_print_read_back(
		"fallback", _text(held, "getAgeRestrictedTreatment"), read_rating, read_under_age
	)
	return fallback_holds(read_rating, read_under_age)


## Values come from values(), compared by their text: the shipped class of the age
## treatment has no valueOf.
static func _value_named(values: Variant, wanted: String) -> Object:
	if not values is Array:
		return null
	for value: Variant in values:
		if value is Object and _text_of(value) == wanted:
			return value
	return null


static func _text(holder: Object, getter: String) -> String:
	if holder == null:
		return ""
	return _text_of(holder.call(getter))


static func _text_of(value: Variant) -> String:
	if value is Object and value != null:
		return str((value as Object).call("toString"))
	return "" if value == null else str(value)


## For DV-16: the values that the SDK holds, printed only in a debug build.
func _print_read_back(step: String, treatment: String, rating: String, under_age: String) -> void:
	if _debug_build:
		print(
			(
				"AdMobProvider %s: request configuration read back: treatment=%s rating=%s under_age=%s"
				% [step, treatment, rating, under_age]
			)
		)
