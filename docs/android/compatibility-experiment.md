# Compatibility experiment: Godot 4.7.2, AdMob plugin 5.1.0 and a real phone

- **Issue:** #3
- **Evidence for:** NFR-COMPAT-001, NFR-SEC-001, FR-ADS-003, FR-ADS-005, FR-AUD-003, FR-PRIV-002, FR-PRIV-003 and NFR-OFF-001; see the [traceability matrix](../specification/traceability-matrix.md)
- **Date:** 2026-12-25
- **Tests:** [ADR-0001](../adr/ADR-0001-godot-version.md), [ADR-0002](../adr/ADR-0002-ad-provider.md), [ADR-0012](../adr/ADR-0012-android-build.md)
- **See also:** [permissions](permissions.md), [configuration](configuration.md), [advertising](../services/advertising.md), [privacy](../product/privacy-and-compliance.md)

The experiment was a disposable project outside this repository. It had buttons that call the plugin and a log, and nothing of the product. Only Google's sample application ID and test interstitial unit were used. **Observed** means seen in this experiment. Most timings are single measurements on one phone and one network: they show an order of magnitude, not a limit.

## Result

**ADR-0001 and ADR-0002 hold.** The combination exports, and the test ad and the consent form work. Two findings changed the specification:

1. **`ACCESS_NETWORK_STATE` is required.** Without it the app crashes when the ads are initialized, but not on its first start.
2. **The request configuration is lost if it is set before `initialize`.** It must be set after the initialization callback and before the first ad request.

### Questions of the issue

| Question | Result | Evidence |
| --- | --- | --- |
| Does an empty 4.7.2 project with the plugin export through Gradle? | **Pass** | Debug APK and release AAB, exit code 0; minimum SDK 24, target 36 |
| Does a Google test interstitial load, show and close on a device? | **Pass** | [Interstitial](#interstitial) |
| Does the consent form flow complete? | **Pass** | [Consent](#consent) |
| Which permissions end up in the merged manifest? | **Answered** | [Permissions](#permissions) |

### Validation requirements of ADR-0002

| # | Check | Result |
| --- | --- | --- |
| 1 | Export through Gradle, target 36, minimum 24 | **Pass** |
| 2 | Load, show, close, destroy; callbacks, thread, order | **Pass**. `on_ad_failed_to_show_full_screen_content` was never provoked |
| 3 | Form with debug region EEA; four status values | **Pass**. The enumeration has `UNKNOWN`, `NOT_REQUIRED`, `REQUIRED`, `OBTAINED`, and all four were returned |
| 4 | Privacy form; name of the requirement method | **Pass**. `UserMessagingPlatform.show_privacy_options_form()` and `ConsentInformation.get_privacy_options_requirement_status()` |
| 5 | Airplane mode: time until each failure callback | **Pass**, all under 0.4 s |
| 6 | Permissions and services of the merged manifest | **Answered**, with permissions that were not expected |
| 7 | Autoload or changes in `project.godot` | **None** for the import without a window. The engine only reformatted the file. Enabling the plugin in the editor window was not tried |
| 8 | Age treatment `TEEN`, maximum rating, older tag | **Partly.** The plugin has the rating (`G` included) and the older tag, but **not** `TEEN`. There is a [way around it](#request-configuration) |

### Checks added in comments

| From | Check | Result |
| --- | --- | --- |
| Persistence | `DirAccess.rename` replaces an existing file in `user://` | **Pass**. Error 0, new content, no `.tmp` left |
| #22 | The ad opens within 1 s of `show()` | **Pass**. 68 to 101 ms in four openings |
| #22 | `destroy()` on an ad that never opened | **Pass**. No error; the next ad loaded |
| #22 | Loading causes no visible stutter | **Pass** for this small scene. Worst frame 18.8 ms, none over 25 ms, at 120 frames per second. Not tried with a game |
| #22 | The ad takes the foreground and the app's sound stops | **Pass**. Android reported the app's audio player as paused during the ad and started after it |
| #32 | Removal lines work and ads still load | **Pass** |
| #32 | Build without `ACCESS_NETWORK_STATE` | **Fail**: crash |
| #32 | Bars hidden again after an ad | **Pass** with three-button navigation. Gesture navigation was not tried |
| #32 | Native libraries of the plugin | **None.** Only `libgodot_android.so` and `libc++_shared.so`, for both architectures |
| #32 | 16 KB alignment | **Pass** in the files. The phone uses 4 KB pages, so it was not run on 16 KB |
| #19 | Audio mode while ringing | **Pass**. 0 became 1; the read took 0.3 to 0.7 ms and needed no permission |
| #19 | Audio mode during a call | **Not observed.** See [Calls](#calls) |
| #34 | Exact versions of the plugin's libraries | **Yes**, for the two that it names. See [Libraries](#libraries-and-licences) |
| #34 | Names of the consent test values | **Confirmed**: `debug_geography`, `DebugGeography.Values` `DISABLED`, `EEA`, `NOT_EEA`, `test_device_hashed_ids`, `consent_debug_settings` |
| #35 | Bundle like `closed_test`, with a throw-away key | **Pass**. `bundletool validate`, `PAGE_ALIGNMENT_16K`, `jar verified`. Download 34.9 to 36.5 MB |
| #35 | `.android/release.keystore` left after an export | **Not found** after the AAB export. The source was not read again, so `package.sh` should still delete `android/` |
| #35 | Empty `version/name` | **Pass**. The value of `application/config/version` appears |

## Environment

| Item | Version |
| --- | --- |
| Computer | macOS 15.7.4, arm64 |
| Godot | 4.7.2.stable.official.ed1daf0bf, and its export templates (SHA-512 verified) |
| Plugin | Poing Studios 5.1.0, unmodified, and its Android template for 4.7.2 (SHA-256 verified) |
| Java | OpenJDK 17.0.20.1 |
| Android SDK | Platform 36, build tools 36.1.0, NDK 29.0.14206865 |
| Build | Gradle 8.11.1, Android Gradle plugin 8.6.1, from the engine's template |
| bundletool | 1.18.3 |
| Phone | Samsung Galaxy S21 FE, SM-G990E, **Exynos 2100**, **Android 16** (API 36), One UI 8.0, security patch 2026-08-05, 1080 × 2340, 4 KB pages |

## Steps

1. Install the tools above. Set `JAVA_HOME` and `ANDROID_HOME`; no editor setting was needed.
2. Create a project with the renderer `gl_compatibility`, copy the plugin to `addons/`, unpack its Android template in `addons/admob/android/bin/`, and enable it.
3. Import: `godot --headless --path . --import`.
4. Export: `godot --headless --path . --install-android-build-template --export-debug <preset> <apk>`. The key came from the `GODOT_ANDROID_KEYSTORE_…` variables. The first export took 1 min 48 s, later ones 13 to 39 s.
5. Build variants. A small `EditorExportPlugin` returned the removal lines from `_get_android_manifest_element_contents`.

   | Variant | Difference |
   | --- | --- |
   | `full` | Nothing removed |
   | `rm` | Removes the permissions of the [table](#permissions) marked *Removed* |
   | `nonet` | `rm`, and also without `ACCESS_NETWORK_STATE` |
   | `bundle` | `rm`, release, AAB, `arm64-v8a` and `armeabi-v7a` |

6. Examine the files with `aapt2`, `zipalign -c -P 16`, `bundletool`, `llvm-readelf` and `jarsigner`.
7. Install on the phone and run each function. The owner answered the consent forms, switched airplane mode and took the call.

`textures/vram_compression/import_etc2_astc` was set to true from the start; an export without it was not tried.

## Permissions

| Permission | Added by | Removed in `rm` | Proposed answer |
| --- | --- | --- | --- |
| `android.permission.INTERNET` | Preset, plugin, Google SDK | No | Allowed |
| `android.permission.ACCESS_NETWORK_STATE` | Preset, plugin, Google SDK | No | **Allowed and required** |
| `com.google.android.gms.permission.AD_ID` | Google SDK | No | Allowed |
| `<application ID>.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | `androidx.core` | No | Allow |
| `android.permission.AD_ID` | **Plugin.** Not expected. It is not the permission that Google documents | Yes | Remove |
| `android.permission.READ_BASIC_PHONE_STATE` | **Google SDK.** Not expected | Yes | Remove |
| `android.permission.WAKE_LOCK` | `androidx.work` 2.7.0, through the Google SDK | Yes | Remove, and watch for errors in long use |
| `android.permission.FOREGROUND_SERVICE` | `androidx.work` 2.7.0, through the Google SDK | Yes | Same |

- **None of the three `ADSERVICES` permissions appeared**, nor any location permission. This differs from the documentation cited in [permissions](permissions.md#removed). The removal lines are harmless and protect against a later version.
- `RECEIVE_BOOT_COMPLETED` does not appear, because the Google SDK itself removes it.
- With the removals, the APK and the AAB contain exactly the first four permissions, and the ad loaded, opened and closed. Several starts gave no error. `androidx.work` could still need `WAKE_LOCK` in a situation that did not occur here.

### Crash without `ACCESS_NETWORK_STATE`

On the first start after installation, the ad loaded and opened. In all three later starts the app ended during or just after the initialization of the ads. The exception was captured in the last one:

```text
FATAL EXCEPTION: CronetInit
java.lang.SecurityException: ConnectivityService: Neither user … nor current process
has android.permission.ACCESS_NETWORK_STATE.
```

The call comes from Android's own HTTP engine, which the Google SDK uses. The app cannot catch it. **A test of a removed permission must therefore include several starts, not only the first.**

### Other content of the manifest

Libraries add three activities (`AdActivity`, `GoogleApiActivity`, `HsdpShimActivity`), four services and several receivers of `androidx.work` and `androidx.room`, one receiver of `androidx.profileinstaller`, and the provider `androidx.startup`. `<queries>` names the Play Store and a few intents, such as browser and dialer. The app category is *game*, the backup is off and the orientation is portrait.

## Consent

| Step | Result |
| --- | --- |
| Before any update | `UNKNOWN` |
| Update with region EEA, phone **not** registered as a test device | Success, `NOT_REQUIRED`: the test region is ignored |
| Update with region EEA, phone registered | Success after 0.4 s, `REQUIRED`, form available, privacy options `REQUIRED` |
| Load and show the form | Loaded in 0.5 s. Google's message *Publisher Test Ads* |
| Answer *Consent* | Dismissed without error, `OBTAINED` |
| Privacy options, answer *Do not consent* | Form opened again, dismissed without error, still `OBTAINED` |
| Test ad afterwards | Loaded and opened |

- `OBTAINED` after both answers confirms the meaning given in ADR-0002: the user has answered, not agreed.
- The hashed ID of the phone is printed in the log by the consent SDK. It identifies the phone, so it is not in this report.
- The plugin still has no `can_request_ads`.
- The system bars are visible while the form is open.

## Request configuration

The configuration that the Google SDK really holds was read with `JavaClassWrapper`, from `MobileAds.getRequestConfiguration()`.

| Order | Rating | Under age of consent | Age treatment |
| --- | --- | --- | --- |
| Plugin's `set_request_configuration(G, true)`, **then** `initialize` | Unspecified | Unspecified | Unspecified |
| `initialize`, **then** the plugin's `set_request_configuration(G, true)` | `G` | True | Unspecified |
| `initialize`, **then** a configuration built with `JavaClassWrapper` | `G` | Unspecified | **`TEEN`** |

**Cause.** The plugin starts the SDK with an `InitializationConfig` that has no request configuration, and this replaces the earlier one. No error is reported. Before the initialization, the SDK returns no configuration at all.

**`TEEN` without changing the plugin.** SDK 1.4.0 has `RequestConfiguration.Builder.setAgeRestrictedTreatment` with `UNSPECIFIED`, `CHILD` and `TEEN`. From GDScript:

- Wrap `com.google.android.libraries.ads.mobile.sdk.common.RequestConfiguration$Builder` and create it with `call("RequestConfiguration$Builder")`.
- Take the values from `values()`. `valueOf` is not in the shipped class.
- Set the age treatment and the rating, and give the result of `build()` to `MobileAds.setRequestConfiguration`.

An ad loaded with this configuration. The method depends on class names of the SDK, so it must be checked at each update. A call to the plugin's own method afterwards would replace it.

**How to see it.** Reading the configuration back, as above, shows what the SDK holds. The request itself is encrypted and was not examined, so its content is not proved. For DV-16, the read-back is the available method.

## Interstitial

Order of events, in milliseconds after the call:

| Event | Typical time |
| --- | --- |
| `show()` | 0 |
| `FOCUS_OUT`, then `PAUSED` | 32 to 53 |
| `on_ad_showed_full_screen_content` | 68 to 101 |
| `on_ad_impression` | 226 to 294 |
| *The ad is closed* | |
| Plugin's dismissed signal and `FOCUS_IN` | Same moment |
| `RESUMED`, then `on_ad_dismissed_full_screen_content` | About 20 ms later |

- **Thread.** Every callback arrived on the main thread of the engine, also while the app was paused.
- **Time to load.** 1.2 to 6.5 s, with and without the removed permissions. Initialization: 0.6 to 1.9 s.
- **Back** did not close the ad during its countdown. Later in the ad it was not tried.
- A touch on the ad opened the browser, and `on_ad_clicked` arrived. When the app was opened again from its launcher icon, the ad was gone and the dismissed callback arrived.
- In the plugin, `destroy()` only drops its reference to the ad.

## Without a network

Airplane mode on and Wi-Fi off, new process:

| Call | Result |
| --- | --- |
| Consent update | Failure after 325 ms, code 2. The status of the previous session was kept |
| Load the consent form | Failure after 10 ms, code 3, none available |
| `initialize` | Completed normally after 571 ms |
| Load an ad | Failure after 174 and 137 ms, code 2, `ERR_INTERNET_DISCONNECTED` |

No callback was missing. A slow or blocked connection was not tried, so the app's own time limits stay necessary.

## Calls

A real call arrived as a banner while the app was in front.

| Moment | Observed |
| --- | --- |
| Ringing | The mode changed from 0 to 1. The app kept the foreground |
| Answered | The app received `FOCUS_OUT` and `PAUSED`, so the normal suspension applies |
| Ended | `FOCUS_IN` and `RESUMED`, and the mode was 0 again |

The app was not in front during the conversation, so the mode *in call* was never read. DV-09 must cover it.

## Libraries and licences

The plugin names two libraries with exact versions: `com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.4.0` and `androidx.constraintlayout:constraintlayout:2.2.0`. It also adds lines to the generated `build.gradle` that exclude the legacy `play-services-ads` and force `androidx.browser:browser:1.8.0`. The rest is resolved from them.

Main libraries, with the licence that their published descriptions name:

| Library | Version | Licence |
| --- | --- | --- |
| Poing Studios plugin | 5.1.0 | MIT |
| `ads-mobile-sdk` | 1.4.0 | Android Software Development Kit License |
| `user-messaging-platform` | 4.0.0 | Same |
| `play-services-ads-identifier`, `-appset`, `-base`, `-basement`, `-cronet`, `-tasks` | 18.0.0, 16.0.1, 18.0.1, 18.9.0, 18.0.1, 18.2.0 | Same |
| `com.google.android.play:hsdp` | 2.0.1 | Same |
| `org.chromium.net` `cronet-api`, `-common`, `-fallback`, `-shared`, `httpengine-native-provider` | 143.7445.0 | *Chromium and built-in dependencies* |
| `protobuf-javalite` | 3.22.3 | BSD-3-Clause |
| AndroidX: `constraintlayout` 2.2.0, `browser` 1.8.0, `core` 1.12.0, `webkit` 1.15.0, `work-runtime` 2.7.0, `room-runtime` 2.2.5, `datastore` 1.0.0, `fragment` 1.8.6 and others | As shown | Apache 2.0 where a description was available |
| `kotlin-stdlib` 2.1.21, `kotlinx-coroutines` 1.9.0, `okhttp` 4.11.0, `okio` 3.2.0, `gson` 2.13.2, `guava` 32.0.0, `tink-android` 1.20.0 | As shown | Apache 2.0 |

For 27 small libraries, mostly AndroidX, no description was available on the computer, so their licence was **not checked**. The complete notice texts for `credits.txt` were not collected.

## Other findings

- **Unverified download.** When Godot runs without a window and the Android or iOS files of the plugin are missing, the plugin downloads them from its GitHub release without checking a checksum. An automated build must put the verified files there first, for both systems. This experiment did so for Android and used a stub for iOS.
- **Version 4.8.** Release 5.1.0 of the plugin contains `android-template-v4.8.0.zip`. ADR-0001 states that none was listed. It is byte for byte the same file as for 4.7.2. This removes one of the obstacles named there, but not the others.
- **Content of the package.** With *Export all resources*, the plugin's editor code, mock ads and assets are also packed, about 0.3 MB. Only its sample was excluded here.

## Changes made in other documents

These followed from the results and were made on the same day, after this report was accepted by the owner.

| Document | Change |
| --- | --- |
| [Permissions](permissions.md) | `ACCESS_NETWORK_STATE` is confirmed as required. Move `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` to *Allowed*. Add `android.permission.AD_ID`, `READ_BASIC_PHONE_STATE`, `WAKE_LOCK` and `FOREGROUND_SERVICE` to *Removed* |
| [Privacy](../product/privacy-and-compliance.md#request-configuration), [advertising](../services/advertising.md) | Apply the configuration after `initialize` has completed and before the first request, read it back, and allow no request if it is not as expected. `TEEN` through `JavaClassWrapper` first, the older tag as the stricter fallback |
| [ADR-0002](../adr/ADR-0002-ad-provider.md) | Status, method names, and the results above |
| [ADR-0001](../adr/ADR-0001-godot-version.md) | The plugin's template for 4.8.0 exists |
| [Workflow](../development/workflow.md) | Verified plugin files before any run without a window |
| [Test cases](../testing/test-cases.md) | DV-09, DV-15 with several starts, and DV-16 with the read-back |
| [User flows](../product/user-flows.md), [audio](../services/audio.md), [store](../product/store-and-ip.md), [state](../specification/state.md) and others | Assumptions replaced by what was observed |

## Not verified

- The audio mode during a conversation with the app in front.
- A device with 16 KB pages, a second phone, or an older Android version.
- `on_ad_failed_to_show_full_screen_content`, an expired ad, and a slow network.
- The AAB was examined but not installed. All tests on the phone used debug APKs, so a release build was not run.
- Live ads, by design.
