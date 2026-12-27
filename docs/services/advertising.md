# Advertising

- **Issue:** #22
- **Decisions:** [ADR-0009](../adr/ADR-0009-ad-placement-and-abstraction.md) (placement and abstraction), [ADR-0002](../adr/ADR-0002-ad-provider.md) (provider)
- **Requirements:** FR-ADS-001 to FR-ADS-007, FR-PRIV-002, FR-PRIV-003, NFR-MAINT-002, NFR-OFF-001
- **Used by:** #19 (sound), #23 (counters), #32 (builds and identifiers), #36 (tests), #37 (privacy)

This document defines when an ad may appear, how the app talks to an ad provider and what happens when anything fails. Code blocks are contract illustrations, not product code. **(H)** marks a project hypothesis.

## Parts

| Part | Type | Responsibility |
| --- | --- | --- |
| `AdsService` | `Node`, one per process, child of `Services` | States, retries, history, the only object that the rest of the app knows |
| `AdPolicy` | Class with one static function | The decision table. No state, no engine calls |
| `AdProvider` | Abstract `Node` | Interface to an ad system |
| `MockAdProvider` | `AdProvider` | Scripted outcomes; needs no plugin and no network |
| `AdMobProvider` | `AdProvider` | The only code that names the ad plugin |

All are in `services/ads/`. `App` creates the provider, passes it to `AdsService.setup` and adds it as a child of the service.

```mermaid
flowchart LR
    GameSession -->|run_finished, show_ad| AdsService
    Shell -->|consent and privacy forms| AdsService
    AdsService --> AdPolicy
    AdsService --> AdProvider
    MockAdProvider -. extends .-> AdProvider
    AdMobProvider -. extends .-> AdProvider
    AdMobProvider --> plugin[Ad plugin]
```

## Where an ad may appear

**One place: after a run has finished, before its result is shown.** The sequence is: the run ends, the record is saved, a card says "Game over" for 1 s (H), the ad appears, and then *Result*.

- Without an ad there is no card: *Result* follows in the same frame.
- *Play again* and *Library* are never followed by an ad.
- The card stops accidental touches: the player may still be tapping when the run ends. It accepts no input.
- `GameSession` is the only caller, and calls only from the end of a valid run. No other state can lead to an ad (FR-ADS-001, FR-ADS-002). The states are in [game lifecycle](../architecture/game-lifecycle.md#an-ad-before-the-result).

### Check against the policies

| Rule | Source | How it is met |
| --- | --- | --- |
| No interstitial at the beginning of a level, or when the user has chosen to do something else. A user who presses a button to start does not expect an ad | Google Play [policy](https://support.google.com/googleplay/android-developer/answer/9857753?hl=en) and [explanation](https://support.google.com/googleplay/android-developer/answer/12271244?hl=en) | No ad follows *Play* or *Play again* |
| The end of a game level is an expected place | Same explanation | It is the only place |
| Show the ad before the break page and before any *Continue* or *Next level* button | AdMob [recommended implementations](https://support.google.com/admob/answer/6201350?hl=en) | The ad comes before *Result* and its buttons |
| Insert a delay between the end of a level and the ad where users tap often | Same page | The 1 s card |
| Not on app load or exit; not after every action, at most one for every two user actions; not directly after another interstitial; not suddenly during a task | AdMob [disallowed implementations](https://support.google.com/admob/answer/6201362?hl=en) | No other place exists; the frequency rules below |
| Load in advance, so that an ad does not appear late over new content | Same page | An ad is shown only if already loaded; 1 s limit to open |

## Policy

`AdPolicy.decide` examines the rows from top to bottom. The first condition that is true gives the only outcome.

| # | Condition | Decision |
| --- | --- | --- |
| 1 | Ads are not permitted by consent | `NO_PERMISSION` |
| 2 | No ad shown yet in this process, fewer than **3** (H) finished runs, and less than **3 minutes** (H) of play in them | `TOO_FEW_RUNS` |
| 3 | An ad was shown before, fewer than **2** (H) finished runs since, and less than **3 minutes** (H) of play in them | `TOO_FEW_RUNS` |
| 4 | Less than **180 s** (H) since the last ad ended or, without one, since `setup` | `TOO_SOON` |
| 5 | No loaded ad, or it is 55 minutes old or older | `NOT_READY` |
| 6 | None of the above | `ALLOW` |

```gdscript
class_name AdPolicy

enum Decision { ALLOW, NO_PERMISSION, TOO_FEW_RUNS, TOO_SOON, NOT_READY }

static func decide(permitted: bool, finished_runs: int, any_ad_shown: bool,
		msec_since: int, ready: bool, played_msec: int = 0) -> Decision
```

- **Finished run** means one with a valid result. Restarted, abandoned and failed runs do not count. The run that has just ended counts.
- **Time of play** is the sum of the PLAYING ticks of those finished runs, without pauses and countdowns, that `GameSession` passes with `run_finished`. Owner decision, 2026-12-27 (#100): a good player can stay in one run of Double Slide or Kite Gates for many minutes, and such a run should count like several short ones. Each game thus finds its own rhythm without a setting of its own: short games reach the number of runs, long ones the time. Rows 1 and 4 to 6 still hold, so no ad comes sooner than 180 s after the last, and only after a finished run.
- **"Shown"** means that `show_ad` returned true, even if the ad then failed to open. A failure therefore also starts the wait. This errs on the side of fewer ads.
- **First session.** Every process starts as if it were the first. The history is not stored: the initial wait is as long as the wait between ads and needs more runs, so closing and reopening the app can never bring an ad sooner.
- The limits are constants in `AdPolicy`. Frequency caps in the AdMob console may be added as a second limit; the app does not depend on them.

### Clocks

Both are passed in as `Callable`, so that tests control them.

| Use | Clock | Reason |
| --- | --- | --- |
| Waits between ads and between attempts | `Time.get_ticks_msec()` | The user cannot change it. It may stand still while the device sleeps, which only lengthens a wait |
| Age of a loaded ad | `Time.get_unix_time_from_system()` | It includes sleep. An age below zero counts as too old, so a changed clock costs one extra load |

Google states that ads expire after one hour ([Android guide](https://developers.google.com/admob/android/interstitial), of the older SDK; the [Next-Gen guide](https://developers.google.com/admob/android/next-gen/interstitial) gives no time). 55 minutes leaves a margin.

## `AdsService`

```gdscript
class_name AdsService
extends Node

signal consent_form_ready()
signal privacy_options_finished(success: bool)
signal ad_finished()

func setup(provider: AdProvider, diagnostics: Diagnostics,
		ticks_msec: Callable, unix_seconds: Callable) -> void
func begin() -> void
func run_finished() -> bool
func show_ad() -> bool
func is_consent_form_ready() -> bool
func present_consent_form() -> void
func privacy_options_required() -> bool
func open_privacy_options() -> void
```

| Member | Called or heard by | Meaning |
| --- | --- | --- |
| `begin` | `App`, step 9 of the [start](../architecture/component-responsibilities.md#initialization-order) | Contacts the provider for the first time. A second call does nothing |
| `run_finished(played_msec)` | `GameSession`, once for each valid result, with its time of play | Counts the run and its time, takes the decision, then does the **upkeep** below. True only for `ALLOW` |
| `show_ad` | `GameSession`, when the card ends | Decides again. True: the ad was requested and exactly one `ad_finished` follows, never inside the call. False: nothing happens and no signal follows |
| `ad_finished` | `GameSession` | The ad closed, did not open or exceeded its limit. The session does the same in each case |
| `consent_form_ready`, `is_consent_form_ready` | `Shell` | A form waits to be shown |
| `present_consent_form` | `Shell`, row [N17](../architecture/scene-architecture.md#navigation-transitions) | Opens it. Does nothing if none is waiting |
| `privacy_options_required` | `Shell`, for `SettingsScreen` | False only if the provider has said that no entry is needed |
| `open_privacy_options`, `privacy_options_finished` | `Shell`, row N14 | False leads to ES-09 |

### States

```mermaid
stateDiagram-v2
    [*] --> OFF
    OFF --> CONSENT: begin
    CONSENT --> FORM_LOADING: answer required
    FORM_LOADING --> FORM_READY: form loaded
    FORM_READY --> FORM_OPEN: library visible
    CONSENT --> STARTING: permitted
    FORM_OPEN --> STARTING: permitted
    STARTING --> LOADING: initialized
    LOADING --> READY: loaded
    LOADING --> EMPTY: failed
    READY --> SHOWING: show_ad
    SHOWING --> LOADING: closed
    SHOWING --> EMPTY: did not open
    EMPTY --> LOADING: upkeep
    CONSENT --> WAITING: not permitted
    WAITING --> CONSENT: upkeep
```

Three actions are shared. **Permitted** means that `provider.consent_status()` is `NOT_REQUIRED` or `OBTAINED` and the consent update of this process has ended, with or without success (ADR-0002).

| Action | Steps |
| --- | --- |
| **resolve** | 1. Permitted: if the provider was initialized earlier, **fill**; otherwise call `initialize` and enter STARTING. 2. Status `REQUIRED`, the last update succeeded and no form has been opened in this process: call `load_consent_form`, enter FORM_LOADING. 3. Otherwise enter WAITING |
| **fill** | If permitted, call `load_ad` and enter LOADING; otherwise enter WAITING |
| **end** | Stop the open limit; set the time of the last ad to now and the run count to 0 |

| Event | State | Effect |
| --- | --- | --- |
| `begin` | OFF | `update_consent`; CONSENT |
| `consent_updated` | CONSENT | Remember success; **resolve** |
| `consent_form_loaded` | FORM_LOADING | True: FORM_READY, emit `consent_form_ready`. False: WAITING |
| `present_consent_form` | FORM_READY | Remember that a form was opened; `show_consent_form`; FORM_OPEN |
| `consent_form_closed` | FORM_OPEN | **resolve** |
| `initialized` | STARTING | True: **fill**. False: WAITING |
| `ad_loaded` | LOADING | Note the time; READY |
| `ad_load_failed` | LOADING | EMPTY |
| `show_ad`, decision `ALLOW` | READY | `provider.show_ad`; start the open limit of 1 s (H); SHOWING |
| `ad_opened` | SHOWING | Stop the open limit |
| `ad_closed` | SHOWING | **end**; `release_ad`; **fill**; emit `ad_finished` |
| `ad_open_failed`, or the open limit ends | SHOWING | **end**; EMPTY; emit `ad_finished`. The ad is not released yet, because it might still be opening; the next `load_ad` releases it |
| `privacy_options_closed(true)` | EMPTY, LOADING, READY | `release_ad`, then **resolve**: an ad requested under the earlier choice is not used |
| `privacy_options_closed(true)` | WAITING, FORM_LOADING, FORM_READY | **resolve** |
| `privacy_options_closed` | Any | Afterwards, emit `privacy_options_finished` |
| Any other combination | | Ignored |

**Upkeep** runs at the end of `run_finished`, only if at least 60 s (H) have passed since the last call to `update_consent`, `load_consent_form`, `initialize` or `load_ad`:

| State | Upkeep |
| --- | --- |
| WAITING, CONSENT, FORM_LOADING, STARTING | `update_consent`; CONSENT |
| EMPTY, LOADING | **fill** |
| READY with an ad of 55 minutes or more | `release_ad`; **fill** |
| Others | Nothing |

This is the complete retry rule. It covers a failure and a missing answer in the same way, needs no background timer, and never works while a game is being played. Without a network it costs one attempt per finished run and at most one per minute. While an ad is held, there are no attempts.

### Time limits

| Operation | Limit | When it is exceeded |
| --- | --- | --- |
| Consent update, form, initialization, loading | 60 s (H), checked by the upkeep | Repeated. Nothing in the app waits for them |
| Opening an ad | 1 s (H), a `Timer` | *Result* appears. An ad that opens later covers *Result*, or takes the foreground from a new run, which pauses it |
| Closing an ad | None; the ad provider controls it | The session leaves the AD state by itself [1 s after the foreground returns](../architecture/game-lifecycle.md#an-ad-before-the-result) |

If the session leaves by itself, `AdsService` stays in SHOWING until `ad_closed` arrives. The decision is then `NOT_READY`, so the only cost of a lost event is that no more ads appear in this process.

## Provider interface

```gdscript
@abstract
class_name AdProvider
extends Node

enum ConsentStatus { UNKNOWN, REQUIRED, NOT_REQUIRED, OBTAINED }

signal consent_updated(success: bool)
signal consent_form_loaded(success: bool)
signal consent_form_closed(success: bool)
signal privacy_options_closed(success: bool)   # false: it could not open
signal initialized(success: bool)
signal ad_loaded()
signal ad_load_failed(reason: String)
signal ad_opened()
signal ad_closed()
signal ad_open_failed(reason: String)

@abstract func update_consent() -> void
@abstract func consent_status() -> ConsentStatus
@abstract func privacy_options_required() -> bool   # true if unknown
@abstract func load_consent_form() -> void
@abstract func show_consent_form() -> void
@abstract func show_privacy_options() -> void
@abstract func initialize() -> void
@abstract func load_ad() -> void
@abstract func show_ad() -> void
@abstract func release_ad() -> void
```

Rules for every implementation:

1. Signals are emitted on the main thread and never inside the call that causes them. A callback from the plugin is forwarded with `call_deferred`.
2. The provider holds at most one ad. `load_ad` first releases the previous one.
3. A result that belongs to an ad or a load given up by `load_ad` or `release_ad` is dropped without a signal, and that ad is destroyed.
4. `release_ad` without an ad does nothing.
5. An operation that cannot be carried out answers with its failure signal, never with an error.
6. `reason` is for diagnostics only and never reaches the user.

### `MockAdProvider`

Used on the desktop and in all automated tests. It shows nothing on the screen.

| Property | Type | Default |
| --- | --- | --- |
| `status` | `ConsentStatus`: the status before this process's update, as the previous session left it; also read when the update fails | `UNKNOWN` |
| `status_after_update`, `status_after_form`, `status_after_privacy` | `ConsentStatus` | `NOT_REQUIRED`, `OBTAINED`, `OBTAINED` |
| `privacy_entry` | `bool` | true |
| `outcomes` | `Dictionary[StringName, Outcome]`, from an operation to its outcome | empty: every operation succeeds |
| `delay_frames` | `int`, at least 1 | 1 |
| `calls` | `Array[StringName]`, read by tests | empty |

`Outcome` is `SUCCEED`, `FAIL` or `SILENT`; the last sends no signal. The operations are the names of the methods, and `close_ad` for the closing of an opened ad.

| Outcome to test | Setting |
| --- | --- |
| Consent: not required, obtained, refused by status, unknown | `status_after_update` |
| Form needed, then answered or left without an answer | `status_after_update = REQUIRED`; `status_after_form` |
| Update, form or privacy form fails | `FAIL` for that operation |
| Initialization fails | `initialize`: `FAIL` |
| Ad loads; no ad available; answer never comes | `load_ad`: `SUCCEED`, `FAIL`, `SILENT` |
| Ad opens and closes | Default |
| Ad fails to open; never opens | `show_ad`: `FAIL`, `SILENT` |
| Ad opens and the closing is never reported | `close_ad`: `SILENT` |
| Ad opens late | `show_ad`: `SILENT`; the test emits `ad_opened` itself |

`Outcome` is an enumeration of the mock. The dictionary is inside a test tool, so the rule of [data models](../architecture/data-models.md#which-kind-of-object) does not apply. Loss of the foreground is simulated by the test, which sends the engine notification to `App`.

### `AdMobProvider`

The names were run with plugin 5.1.0 on the reference device on 2026-12-25 ([experiment](../android/compatibility-experiment.md)), except the failure to open an ad, which did not occur.

| Interface | Plugin |
| --- | --- |
| `update_consent` | `UserMessagingPlatform.consent_information.update(request, on_success, on_failure)`. The request sets [no age tag](../product/privacy-and-compliance.md#request-configuration) |
| `consent_status` | `get_consent_status()`, translated by name; any other value is `UNKNOWN` |
| `load_consent_form` | `get_is_consent_form_available()`; if true, `UserMessagingPlatform.load_consent_form(on_success, on_failure)`; if false, failure |
| `show_consent_form` | `ConsentForm.show(on_dismissed)` |
| `show_privacy_options` | `UserMessagingPlatform.show_privacy_options_form(on_dismissed)`, which receives a `FormError` or null |
| `privacy_options_required` | `get_privacy_options_requirement_status()` of `consent_information`: false only for `NOT_REQUIRED`; true for `REQUIRED` and `UNKNOWN` |
| `initialize` | `MobileAds.initialize()` with its completion callback, **then** the [request configuration](#applying-the-request-configuration). `initialized(true)` only if the configuration was read back as expected; otherwise `initialized(false)` |
| `load_ad` | `InterstitialAdLoader.new().load(unit_id, AdRequest.new(), callback)` |
| `show_ad` | `show()` of the loaded ad, whose `full_screen_content_callback` was set when it was loaded |
| `ad_opened`, `ad_closed`, `ad_open_failed` | `on_ad_showed_full_screen_content`, `on_ad_dismissed_full_screen_content`, `on_ad_failed_to_show_full_screen_content` |
| `release_ad` | `destroy()`, which the plugin requires to avoid a memory leak. Harmless for an ad that never opened |

The consent page of the plugin mentions only `OBTAINED` as the value that permits ads. ADR-0002 also accepts `NOT_REQUIRED`, following Google's definition.

- **Construction.** `AdMobProvider.new(unit, debug_build)`. `App.choose_provider(android, debug_build, live_ads)` is the pure form of step 7: the mock without the feature `android`, otherwise this provider with the unit of `AdUnits.select`.
- **Nothing to contact.** If one of the plugin's native singletons is missing (every build except Android), or the unit is empty, the provider calls nothing of the plugin: every operation answers with its failure signal (rule 5), `consent_status` is `UNKNOWN` and `privacy_options_required` is true. `AdsService` then stays in WAITING, as without a network. *Added by #58: the specification said only that an empty unit contacts nothing.*
- **Read-back text (provisional until DV-16).** The SDK's values are read with the getters `getAgeRestrictedTreatment`, `getMaxAdContentRating` and `getTagForUnderAgeOfConsent` of `getRequestConfiguration()`, and compared by their text: `TEEN` and `G`; for the older tag, `true` in any case or `1`. #3 saw the values but did not record the getter names. A wrong name reads as empty text, which leads to step 4: no ad is requested.

#### Applying the request configuration

**Observed** ([experiment](../android/compatibility-experiment.md#request-configuration)): the plugin's `initialize` starts the SDK with an empty configuration. One that was set before is lost **without an error**. The plugin has no setting for the age treatment, but the SDK has, and the engine's `JavaClassWrapper` reaches it.

| # | After the completion callback of `MobileAds.initialize()` |
| --- | --- |
| 1 | Build the configuration with `JavaClassWrapper`: age treatment `TEEN`, rating `G`. Give it to the SDK's `MobileAds.setRequestConfiguration` |
| 2 | Read it back with `getRequestConfiguration()`. If both values are right, `initialized(true)` |
| 3 | Otherwise use the plugin's `MobileAds.set_request_configuration` with the rating `G` and `tag_for_under_age_of_consent` true, which is stricter, and read back again. If both values are right, `initialized(true)` |
| 4 | Otherwise `initialized(false)`: no ad is requested |

- The classes are in `com.google.android.libraries.ads.mobile.sdk`: `MobileAds`, `common.RequestConfiguration$Builder`, `common.AgeRestrictedTreatment` and `common.RequestConfiguration$MaxAdContentRating`. The builder is created with `call("RequestConfiguration$Builder")`. Values come from `values()`, compared by their text, because the shipped class of the age treatment has no `valueOf`.
- If the SDK has already started, a repeated `initialize` does not start it again and only repeats steps 1 to 4.
- Steps 1 and 3 are never combined: each call replaces the whole configuration.
- In a debug build the provider prints the values that it read back, for DV-16.
- `load_ad` cannot come earlier, because `AdsService` waits for `initialized(true)`.
- The class names belong to the SDK. An update of the plugin repeats DV-16.

## Consent

- The update is requested once at every start, as [Google asks](https://developers.google.com/admob/android/next-gen/privacy). If it fails, the status of the previous session applies.
- A form opens only over the visible library, and at most once per process. A user who closes it without an answer sees no ads and is not asked again until the next start; *Privacy options* stays available.
- Until ads are permitted, `load_ad` is never called. That is the point where FR-ADS-005 is enforced, in **fill**.
- The app does not read or store the content of the choice. Regions and age treatment are in [privacy](../product/privacy-and-compliance.md#consent).

## Application lifecycle

- `AdsService` does not react to the foreground. Its calls start from the end of a run or from an answer of the provider.
- An ad runs in its own activity, so `App` receives *foreground lost* and suspends the sound (FR-AUD-003). [Observed](../android/compatibility-experiment.md#interstitial): the loss came before `ad_opened`, and `ad_closed` just after the return. The app is silent even without that, because an open game has [no music outside play](audio.md#interruptions).
- If the player leaves during an ad and opens the app again from its icon, Android may end the ad. `ad_closed` then arrives, as after a normal closing (observed).
- While the engine is stopped, answers wait and are delivered in the first frame after the return. If the open limit ends in that same frame, the outcome is the same: *Result*.
- If Android ends the process during an ad, the record is already saved and the next start is ordinary.

## Which provider and which identifier

| Build | Provider | Ad unit |
| --- | --- | --- |
| Editor, desktop, automated tests | `MockAdProvider` | None |
| Android, debug | `AdMobProvider` | Google's test interstitial `ca-app-pub-3940256099942544/1033173712` |
| Android, release without the feature `live_ads` | `AdMobProvider` | The same test unit |
| Android, release with the feature `live_ads` | `AdMobProvider` | The live unit |

- `App` decides once, in step 7. The live unit needs **both** `OS.has_feature("live_ads")` and a build that is not debug. Only the [preset `store`](../android/configuration.md#environments) has this custom feature. Forgetting it costs revenue, never the account (FR-ADS-007).
- Both identifiers are constants in `services/ads/ad_units.gd`. They are not secret. Until the owner has an AdMob account the live one is empty, and an empty identifier means that no provider is contacted.
- Google may suspend an account that tests with live ads ([Google](https://developers.google.com/admob/android/next-gen/interstitial)).

### Consent test values

Added by #36, because DV-16 needs a way to see the European form outside Europe. `ad_units.gd` also holds two constants:

| Constant | Type | Value in Git |
| --- | --- | --- |
| `CONSENT_TEST_REGION` | `int`: 0 off, 1 EEA, 2 outside the EEA | 0 |
| `CONSENT_TEST_DEVICES` | `Array[String]`, hashed device IDs that the consent SDK prints in the log | empty |

- `AdMobProvider.update_consent` adds them to its request only in a **debug** build and only if the region is not 0. The tester changes them locally and does not commit them; TC-CHK-16 checks it.
- In the plugin the names are `ConsentDebugSettings.debug_geography`, with `DebugGeography.Values` `DISABLED`, `EEA` and `NOT_EEA`, `test_device_hashed_ids`, and `consent_debug_settings` of the request ([plugin](https://poingstudios.github.io/godot-admob-plugin/privacy/user_messaging_tools/get_started), run on 2026-12-25). Without the ID of the phone in the list, the region has no effect and the status is `NOT_REQUIRED` (observed).
- The plugin's `reset()` is not used. *Clear storage* gives the same first start without test code.

## Diagnostics

`AdsService` reports these events: `requested`, `loaded`, `load_failed`, `shown` (on `ad_opened`), `open_failed`, `open_timeout`, `closed`. It calls [`Diagnostics.ad_event`](diagnostics.md#interface). Decisions are not counted. Advertising never calls `record_error`.

## Privacy

This service sends nothing by itself and stores nothing. What the SDK collects is listed in [ADR-0002](../adr/ADR-0002-ad-provider.md#data-collected-by-the-sdk); the declarations are in [privacy](../product/privacy-and-compliance.md#store-declarations).

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Every row of the policy, and the limits 2 and 3 runs, 179,999 and 180,000 ms | Unit | FR-ADS-004 |
| The same inputs twice give the same decision | Unit | FR-ADS-004 |
| Every row of the event table; every state with every event that it ignores | Scene, mock | FR-ADS-003 |
| 1,000 random sequences of events with fixed seeds: no `load_ad` without permission, one `ad_finished` for each true `show_ad`, all distances respected | Unit | FR-ADS-004, FR-ADS-005 |
| Each status, with the update succeeding and failing: `calls` contains `load_ad` only if permitted | Unit | FR-ADS-005 |
| Each outcome of the mock table leads to *Result*, within 1 s of the card's end unless an ad opened | Scene | FR-ADS-003 |
| Restart, exit, failure, *Play again*, *Library*, start, Back in the library and return to the foreground never call `show_ad` | Scene | FR-ADS-001, FR-ADS-002 |
| `load_ad` with everything silent: one new attempt per 60 s at most, only at the end of a run | Unit | NFR-OFF-001 |
| The form closed without an answer is not opened again | Scene | FR-ADS-005 |
| Plugin names appear only in `services/ads/ad_mob_provider.gd` | Automated search | NFR-MAINT-002 |
| The live identifier is selected only for *release* with `live_ads` | Unit, for the pure selection function; Review of the presets | FR-ADS-007 |
| Test ad on the reference device: order of events and of the foreground, sound silent, Back | Device | FR-ADS-003, FR-AUD-003 |

## Evidence and assumptions

**Tried, 2026-12-22.** The interface, the policy and the event table were written as a disposable model, outside this repository, and run on the official Godot 4.7.2 Linux build. It is not product code. The declarations compile. The limits, the retry rule, an expired ad, a withdrawn permission, a missing answer and late events behaved as described. 3,000 random sequences with 719 ads broke no rule.

**Verified in source.** In 4.7.2 `get_ticks_msec` uses the raw monotonic clock on Linux-based systems. ([os_unix.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/unix/os_unix.cpp))

The policy pages were read on 2026-12-22 as stored copies from December 2026.

**Observed on the reference device, 2026-12-25** ([experiment](../android/compatibility-experiment.md)): the ad takes the foreground; it opened 68 to 101 ms after the call; `destroy()` on an ad that never opened is harmless; without a network each failure arrived in less than 0.4 s; callbacks come on the main thread. Loading took 1.2 to 6.5 s and caused no frame over 25 ms in an almost empty scene.

**Assumptions left:** loading an ad causes no visible stutter in a real game (DV-04); an ad on a slow network behaves as one without a network, or is covered by the limits.
