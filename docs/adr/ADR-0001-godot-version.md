# ADR-0001: Pin the engine to Godot 4.7.2

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #2
- **Requirements:** NFR-COMPAT-001 (supported and target Android versions), FR-ADS-005 and NFR-MAINT-002 (an ad plugin must exist for the pinned version); see the [traceability matrix](../specification/traceability-matrix.md)

## Context

The app is a 2D, GDScript-only Android game monetized with interstitial ads. Besides the engine, it depends on an ad plugin with a native Android part and on a test framework. Both are tied to specific engine versions.

## Problem

Which exact Godot 4 version should the specification target?

## Verified facts (2026-12-22)

- Godot 4.8 became stable on 10 December 2026. The Godot documentation recommends the newest stable version for new projects.
- 4.7.2 is the highest 4.7 patch tag found in the engine repository; tags 4.7.3 and 4.7.4 do not exist.
- The Android template of 4.7.2 and of 4.8 declare the same values: minimum SDK 24, target and compile SDK 36, build tools 36.1.0, NDK 29.0.14206865, Java 17.
- Google Play requires new apps to target API 36 or higher.
- Poing Studios AdMob plugin 5.1.0 publishes Android templates for 4.5.0 through 4.7.2. None was listed for 4.8. The release page was read from a copy dated 31 October 2026, so a later release is possible. **Corrected on 2026-12-25:** release 5.1.0 does contain a template for 4.8.0, identical to the one for 4.7.2. It was not tried.
- The same plugin's store page includes 4.8 in its compatibility list. This conflicts with the release files; the files are the stronger evidence.
- GUT 9.7.1 is listed for 4.7.x. Its README lists no version for 4.8.
- gdUnit4 6.2.x lists 4.7 and 4.7.1. Its unreleased 7.0.0 branch lists 4.8.dev7, not 4.8 stable. Neither row names 4.7.2.

## Options considered

### A. Godot 4.8
- Advantages: newest stable version, longest remaining support, automated Android SDK setup in the editor.
- Disadvantages: no confirmed ad plugin template and no stable test framework listing it; released 12 days ago.

### B. Godot 4.7.2
- Advantages: ad plugin template and GUT version both listed; already meets the Google Play target.
- Disadvantages: support ends sooner; one upgrade is likely during the product's life.

### C. Godot 4.6.x
- Advantages: broad tooling support.
- Disadvantages: older, with no benefit over 4.7.2 for this app.

## Decision

Option B. Editor, export templates and CI all use exactly **4.7.2-stable**, standard build (no .NET).

## Rationale

Ads are the only revenue source, so a listed ad plugin template outweighs newer engine features. No feature exclusive to 4.8 is required by the charter.

## Consequences

- Specifications must not use APIs introduced in 4.8.
- Prefer APIs that the 4.7 to 4.8 migration guide leaves unchanged.
- Minimum SDK may not go below 24; target SDK is 36.

## Reconsider when

Before development starts, move to 4.8.x if **all** of these hold: a 4.8 patch release exists, the chosen ad plugin publishes a 4.8 Android template, and the chosen test framework lists 4.8 in a stable release.

## Risks

- A listed template is not proof that it works. The one for 4.7.2 was proved by the [experiment](../android/compatibility-experiment.md); the one for 4.8.0 was not.
- Google Play may raise the target API level in 2027. Check before release.

## Validation requirements

An empty 4.7.2 project with the plugin exports for Android and shows a Google test interstitial on a device. **Passed on 2026-12-25** in #3 ([experiment](../android/compatibility-experiment.md)).

## Sources

- https://docs.godotengine.org/en/stable/about/release_policy.html
- https://godotengine.org/download/archive/4.8-stable/
- https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/app/config.gradle
- https://github.com/godotengine/godot/blob/4.8-stable/platform/android/java/app/config.gradle
- https://support.google.com/googleplay/android-developer/answer/11926878
- https://github.com/poingstudios/godot-admob-plugin/releases
- https://store.godotengine.org/asset/poingstudios/admob/
- https://github.com/bitwes/Gut/blob/main/README.md
- https://github.com/godot-gdunit-labs/gdUnit4/blob/master/README.md
