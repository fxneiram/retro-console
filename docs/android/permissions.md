# Android permissions

- **Issue:** #32
- **Decision:** [ADR-0012](../adr/ADR-0012-android-build.md)
- **Requirements:** NFR-SEC-001, FR-DIAG-002, FR-PRIV-003, FR-LIFE-004
- **See also:** [configuration](configuration.md), [privacy](../product/privacy-and-compliance.md)

**Rule:** the finished artifact may contain only the permissions of the first table. Any other one fails the check, wherever it comes from. All of them are granted at installation; the app never shows a permission dialog.

## Allowed

| Permission | Needed by | Origin | Reason | Evidence |
| --- | --- | --- | --- | --- |
| `android.permission.INTERNET` | Ads, consent | App: `permissions/internet` in the presets | The ad and consent SDKs use the network. The app's own code does not. In `dev` the engine's remote debugger uses it too | Declared by us, so it does not depend on a library |
| `android.permission.ACCESS_NETWORK_STATE` | Ads | App: `permissions/access_network_state` | The ad SDK reads the state of the connection. **Without it the app crashes** when the ads are initialized, from the second start on | Observed in the [experiment](compatibility-experiment.md#crash-without-access_network_state) |
| `com.google.android.gms.permission.AD_ID` | Ads | Ad SDK, merged | Advertising ID, for ads and fraud prevention. Kept with age treatment `TEEN`; declared in the Play Console | Observed in the merged manifest |
| `<application ID>.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | AndroidX | `androidx.core`, merged | Private to the app; protects its own receivers | Observed in the merged manifest |

`device_tests` uses the mock provider, but contains the plugin like every build. Its list is the same.

## Removed

The [export plugin](configuration.md#the-gradle-project) writes one line for each, so that a library cannot add it:

```xml
<uses-permission android:name="…" tools:node="remove" />
```

| Permission | Why it is removed |
| --- | --- |
| `android.permission.ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION` | The app does not use the location. An ad SDK from version 1.7.0 uses it if available ([privacy](../product/privacy-and-compliance.md#boundaries)) |
| `android.permission.ACCESS_ADSERVICES_TOPICS` | Interests derived from app use, which contradicts ads without personalization |
| `android.permission.ACCESS_ADSERVICES_ATTRIBUTION`, `ACCESS_ADSERVICES_AD_ID` | Measurement for Privacy Sandbox, which Google has declared deprecated |
| `android.permission.AD_ID` | Declared by the ad plugin. It is not the permission that Google documents, which is allowed above |
| `android.permission.READ_BASIC_PHONE_STATE` | Declared by the ad SDK. The app has no use for it, and ads work without it |
| `android.permission.WAKE_LOCK`, `FOREGROUND_SERVICE` | Declared by `androidx.work`, which the ad SDK brings. Ads and the consent update work without them; the form was not opened in that variant |

**Fact:** Google's documentation says that the Next-Gen SDK declares the three `ADSERVICES` permissions by default. Version 1.4.0 did **not** add them, nor a location permission. Their lines stay, because they are harmless and cover a later version.

**Consent form.** Every preset carries these removal lines, so DV-16 opens the consent form and the privacy options in a build without these permissions, and DV-19 then reads the crash log (review finding R-05 of [#40](../specification/architecture-review.md)).

**Risk:** `androidx.work` might need `WAKE_LOCK` in a situation that the experiment did not produce. If the crash log of DV-19 names it, the permission moves to *Allowed* with that evidence.

If the owner answers Q-009 with personalized ads, only the `TOPICS` line is examined again.

## Never requested

Camera, microphone, contacts, telephone, storage, notifications, vibration, alarms, Bluetooth, and the list of installed apps. No feature uses them. In particular:

- `user://` is internal storage and needs no permission ([persistence](../services/persistence.md)).
- The privacy policy opens through a normal intent.
- Keeping the screen on during play uses a window flag of the engine, not `WAKE_LOCK`. *Assumption*, seen when `release_check` is examined.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| The permissions of the artifact equal *Allowed*, exactly | `aapt2 dump permissions <apk>` for `release_check`; `bundletool dump manifest --bundle=<aab>` for `closed_test` and `store`. At every [release](release-process.md#b-bundle), and by the [package workflow](../development/workflow.md#package) for `release_check` | NFR-SEC-001 |
| No *Removed* permission after an update of the engine, plugin or SDK | Same | FR-PRIV-003 |
| First start: no permission dialog | Device, DV-12 | FR-LIFE-004 |
| Test ads load and open with the removals in place, **on several starts**. A missing permission did not show on the first start after installation | Device: passed in the [experiment](compatibility-experiment.md#permissions); DV-15 repeats it | FR-ADS-003 |

If a removal breaks the ads, the permission is not simply restored: the finding goes to this document with its effect on the [store declarations](../product/privacy-and-compliance.md#store-declarations).

## Evidence

Read on 2026-12-22 as stored copies: [Privacy Sandbox and the Next-Gen SDK](https://developers.google.com/admob/android/next-gen/privacy/sandbox), [advertising ID](https://support.google.com/googleplay/android-developer/answer/6048248), [data disclosure](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure). The list of a real artifact, and the library that adds each permission, were observed on 2026-12-25 in the [experiment](compatibility-experiment.md#permissions).
