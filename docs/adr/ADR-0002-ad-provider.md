# ADR-0002: AdMob through the Poing Studios plugin

- **Status:** Accepted; confirmed on the reference device on 2026-12-25 (#3, [experiment](../android/compatibility-experiment.md))
- **Date:** 2026-12-22 (proposed and accepted)
- **Issue:** #21
- **Requirements:** FR-ADS-003, FR-ADS-005, FR-ADS-007, FR-SET-002, FR-PRIV-002, NFR-MAINT-002, NFR-COMPAT-001

## Context

The MVP plans interstitial ads behind an abstraction owned by the application, with a mock during development. Users in the target markets may need a consent form and a way back to it.

## Problem

Which production integration is the abstraction designed against?

## Verified facts (2026-12-22)

Facts about plugins come from their published pages; some were served from stored copies up to two months old.

**Google**

- The older Google Mobile Ads SDK for Android (25.x) is *legacy* since July 2026: supported until 30 June 2027 and sunset on 30 June 2028, when it may stop serving and block releases on Google Play. The successor is the Next-Gen SDK. ([Google](https://developers.google.com/ads/blog/posts/2026/07/announcing-google-mobile-ads-next-gen))
- The consent SDK (UMP) must be asked for an update at every start. If that fails, the status of the previous session applies. ([Google](https://developers.google.com/admob/android/privacy))
- `canRequestAds()` is true when the consent status is `NOT_REQUIRED` or `OBTAINED`. The status is `UNKNOWN` until the update has been requested. ([UMP reference](https://developers.google.com/admob/android/reference/privacy/com/google/android/ump/ConsentInformation))

**Candidates**

| | Poing Studios `godot-admob-plugin` | `godot-sdk-integrations/godot-admob` (cengiz-pz) | CrossIndie Ads |
| --- | --- | --- | --- |
| Version | 5.1.0, 13 September 2026 | 7.0, 27 May | Not re-examined |
| Licence | MIT | MIT | Not confirmed |
| Godot | Templates for 4.5.0 to **4.7.2** | Tested with 4.7 | Publisher reports 4.7.2 |
| Android SDK | **Next-Gen** 1.4.0 | Legacy 24.9.0 in release 5.3; not stated for 7.0 | Not stated |
| Minimum API | 24 | Not stated | Not stated |
| Privacy options form | Added in 5.0.0 | Not found in its published pages | Not stated |
| Remark | Nightly builds continue (October) | Node added to the scene | Falls back to its own promotion network, with unknown privacy effect |

The former repository `poingstudios/godot-admob-android` was archived in March 2026 and is not used.

## Needed events

| Need | Offered by the plugin | Source |
| --- | --- | --- |
| Initialize | `MobileAds.initialize()`, with a completion callback | [Get started](https://poingstudios.github.io/godot-admob-plugin/stable/) |
| Update consent | `consent_information.update(request, on_success, on_failure)` | [Consent](https://poingstudios.github.io/godot-admob-plugin/latest/privacy/user_messaging_tools/get_started/) |
| Read consent | `get_consent_status()` | Same |
| Load and show the form | `get_is_consent_form_available()`, `UserMessagingPlatform.load_consent_form(on_success, on_failure)`, `ConsentForm.show(on_dismissed)`; the last one receives a `FormError` | Same |
| May ads be requested? | **No `can_request_ads` found.** An issue in the plugin's repository has the title "Missing UMP canRequestAds() support in AdMob v5.1.0" (#571; only the title could be read) | See *Decision*, point 3 |
| Is the privacy entry needed? | `get_privacy_options_requirement_status()`, with the enumeration `ConsentInformation.PrivacyOptionsRequirementStatus` | Run in #3 |
| Open the privacy form | `UserMessagingPlatform.show_privacy_options_form(on_dismissed)` | Run in #3 |
| Load an ad | `InterstitialAdLoader.load()` with `InterstitialAdLoadCallback`: `on_ad_loaded`, `on_ad_failed_to_load` | [Interstitial](https://poingstudios.github.io/godot-admob-plugin/latest/ad_formats/interstitial/) |
| Show, close, failure to show | `FullScreenContentCallback`: `on_ad_showed_full_screen_content`, `on_ad_dismissed_full_screen_content`, `on_ad_failed_to_show_full_screen_content`, `on_ad_impression`, `on_ad_clicked` | Same |
| Release an ad | `destroy()`, required after use | Same |

Pages under `latest` describe the development branch. The names of this table were checked in 5.1.0 by #3.

## Without a network

By documentation, nothing blocks: the consent update calls its failure callback and the status of the previous session applies; loading calls `on_ad_failed_to_load`. How long each takes, and whether a callback can be missing, is not documented. In airplane mode each failure arrived in less than 0.4 s and none was missing (#3); a slow network was not tried. The app therefore never waits for them, and #22 gives each call its own time limit.

## Data collected by the SDK

The SDK collects and shares, for advertising, analytics and fraud prevention: the IP address, from which it estimates the location; product interactions such as launches and taps; diagnostics such as crash logs and launch time; and device identifiers, including the advertising ID and the app set ID. Data is encrypted in transit. ([Google, Next-Gen SDK](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure))

- It also uses the approximate location if the app has that permission. The app does not request it.
- Google's page names SDK version 25.6.0 although it belongs to the Next-Gen section. The check is repeated for the version that ships (#35).
- No page of the plugin states whether its own code collects anything. The merged manifest is in the [experiment](../android/compatibility-experiment.md#permissions); the declarations are in [privacy](../product/privacy-and-compliance.md#store-declarations).

## Options considered

### A. Poing Studios
- Advantages: the only candidate with a stated 4.7.2 build and the current Google SDK; privacy form; mock ads in the editor.
- Disadvantages: no `can_request_ads`; incomplete documentation of the privacy entry.

### B. godot-sdk-integrations
- Advantages: active; same licence; closest replacement.
- Disadvantages: last stated Google SDK is the legacy line; privacy form not found.

### C. CrossIndie Ads
- Disadvantages: a second advertising network that the user did not consent to separately.

### D. Our own native plugin
- Advantages: full control.
- Disadvantages: Kotlin code to maintain for one ad format. Rejected for the MVP.

## Decision

1. Option A, version **5.1.0**, unmodified in `addons/` except for one [marker file for iOS](../development/workflow.md#files-of-the-ad-plugin).
2. Only the real provider in `services/ads/` may name it ([project structure](../architecture/project-structure.md#responsibilities-and-allowed-dependencies)).
3. **Ads may be requested only if** the consent update of this process has ended, with or without success, **and** `get_consent_status()` is `NOT_REQUIRED` or `OBTAINED`. This is the rule that Google documents for `canRequestAds()`. Any other value, or failing to read it, means no.
4. If the requirement status of the privacy entry cannot be read, the entry is **shown**. An unnecessary entry is harmless, a missing one breaks FR-PRIV-002.
5. If #3 fails and has no simple remedy, option B is tested next with the same questions. The app's own interface does not change.

## Rationale

The Google SDK decides: choosing the legacy line would force a migration within the first year or two of the product. The missing method is replaced by two documented values.

## Consequences

- Android export needs the Gradle build.
- `OBTAINED` means that the user has answered, not that the user agreed. The SDK itself then limits the ads.
- The plugin adds no Autoload (observed in an import without a window). If a later version adds one, ADR-0003 already allows it.
- The plugin loses a request configuration that is set before `initialize`, and has no age treatment. `AdMobProvider` therefore sets it afterwards, directly in the SDK ([how](../services/advertising.md#applying-the-request-configuration)).
- Without a window, the plugin downloads missing native files without checking them. They are kept in Git instead ([workflow](../development/workflow.md#files-of-the-ad-plugin)).
- The mock ads of the plugin are not the mock provider of the app (#22), because tests must run without the plugin.

## Risks

- **Maintenance by a small team.** The interface keeps a replacement inside one component.
- **Next-Gen SDK is recent.** The plugin has used it since July 2026.
- **Class names of the SDK.** The age treatment is set through them. An update may break it; the read-back then notices, and the stricter tag or no ads follow.
- **Upgrade of Godot.** A new engine version needs a new Android template from the plugin (ADR-0001).

## Validation requirements

All were run in #3 with Google test ad units only; the results are in the [experiment](../android/compatibility-experiment.md#validation-requirements-of-adr-0002). Open: the callback for an ad that fails to open, and the plugin enabled from the editor window.

1. An empty 4.7.2 project with 5.1.0 exports through Gradle with target SDK 36 and minimum 24.
2. The test interstitial loads, shows, closes and is destroyed; each callback of the table arrives, on which thread, and in which order relative to `FOCUS_OUT` and `FOCUS_IN`.
3. The consent form completes with the debug region EEA; all four status values exist in the enumeration.
4. The privacy form opens; the name of the method that returns the requirement status.
5. In airplane mode, the time until each failure callback.
6. The permissions and services in the merged manifest, `AD_ID` included.
7. Whether enabling the plugin adds an Autoload or changes `project.godot`.
8. Added by #37: whether the plugin exposes the age treatment `TEEN` and the maximum ad content rating, or else the older tag for age of consent ([request configuration](../product/privacy-and-compliance.md#request-configuration)).
