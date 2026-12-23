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
| `android.permission.ACCESS_NETWORK_STATE` | Ads | App: `permissions/access_network_state` | Lets the ad SDK see whether there is a connection | *Assumption* that the SDK wants it; #3 tests a build without it, and it is dropped if ads work |
| `com.google.android.gms.permission.AD_ID` | Ads | Ad SDK, merged | Advertising ID, for ads and fraud prevention. Kept with age treatment `TEEN`; declared in the Play Console | Google says that its ads SDK may declare it and that it is merged by default |

`device_tests` uses the mock provider, but contains the plugin like every build. Its list is the same.

## Expected, not confirmed

Libraries often add the following. They are **not** allowed yet. If #3 finds them, each moves to the first table with its reason or to *Removed*, in the same change that records the result.

| Permission | Probable origin | Proposed answer |
| --- | --- | --- |
| `<application ID>.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | AndroidX | Allow. It is private to the app and protects its own receivers |
| `WAKE_LOCK`, `FOREGROUND_SERVICE`, `RECEIVE_BOOT_COMPLETED` | A background work library inside an SDK | Find which SDK needs it and for what. Allow only if ads or consent fail without it |

This table is general knowledge, not a verified fact.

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

**Fact:** Google's Next-Gen SDK declares the three `ADSERVICES` permissions by default and describes how to leave them out.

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
| Test ads load and open with the removals in place | Device, #3 and DV-15 | FR-ADS-003 |

If a removal breaks the ads, the permission is not simply restored: the finding goes to this document with its effect on the [store declarations](../product/privacy-and-compliance.md#store-declarations).

## Evidence

Read on 2026-12-22 as stored copies: [Privacy Sandbox and the Next-Gen SDK](https://developers.google.com/admob/android/next-gen/privacy/sandbox), [advertising ID](https://support.google.com/googleplay/android-developer/answer/6048248), [data disclosure](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure). The manifests of the engine, the plugin and the SDK were not read. The list of a real artifact is a result of #3.
