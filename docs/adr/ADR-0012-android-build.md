# ADR-0012: Five export presets, a generated Gradle project and an exact permission list

- **Status:** Accepted; the Gradle export and the removal lines were confirmed on 2026-12-25 (#3, [experiment](../android/compatibility-experiment.md)). The five presets themselves have not been exported
- **Date:** 2026-12-22; fifth preset added on 2026-12-23 (#35)
- **Issue:** #32
- **Requirements:** FR-ADS-007, NFR-COMPAT-001, NFR-SEC-001, FR-LIFE-004

## Context

The ad plugin and Google Play's bundle format need a Gradle build ([ADR-0002](ADR-0002-ad-provider.md)). Libraries can add permissions to the final manifest without any visible change in the project. Test builds must never show live ads.

## Problem

How are development, testing and production separated, and who controls the final manifest?

## Options considered

**Environments**

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. One preset for each purpose, five in total** | Every difference is visible in one file and can be checked by a script | Common values are repeated five times |
| B. One preset changed by a script before each export | No repetition | The state of a build depends on a script; an error could publish test values or show live ads |
| C. Two presets, debug and release | Simplest | Performance and device tests of a release build would use live ads |

**Manifest**

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. Generated Gradle project and a small export plugin of our own** | The template can be deleted and created again at any time; the change is a few lines in Git | One editor script to maintain |
| B. Edit the generated project and commit it | Every manifest value can be changed | Hundreds of generated files in Git; each engine update needs a manual merge |
| C. Accept what the libraries add | No work | Topics, attribution and possibly location permissions without use, against NFR-SEC-001 |

## Decision

1. Presets `dev`, `device_tests`, `release_check`, `closed_test` and `store`, with the values of [configuration](../android/configuration.md#environments). Only `store` has the feature `live_ads`.
2. `android/` is generated and not in Git. `addons/app_export/`, an `EditorExportPlugin`, adds the lines that remove unwanted permissions.
3. The permissions of the finished artifact must equal the [allowed list](../android/permissions.md#allowed). A difference stops the release.
4. Immersive mode with edge to edge, target SDK 36, no opt-out of predictive Back, and app category *Game*.
5. No audio focus in the MVP.

## Rationale

An exact list of the result is the only check that also covers libraries whose manifests nobody has read. `closed_test` was added because Google's closed test needs a bundle, and invited testers must not load live ads ([comparison](../android/release-process.md#which-build-goes-where)). The repeated values of five presets are harmless, because a script compares them.

## Consequences

- `addons/` may contain one folder of our own, because Godot loads editor plugins only from there.
- An update of the engine, the plugin or the ad SDK includes the permission check.
- Attributes of the activity cannot be changed. If the test of configuration changes (DV-20) shows a fault, option B is examined again.

## Risks

- Removing a permission could affect the ads. The [removed ones](../android/permissions.md#removed) did not in #3, but `ACCESS_NETWORK_STATE` is indispensable, and its absence showed only from the second start on.
- Without audio focus the app plays over other players. During a call shown as a banner it [mutes itself](../services/audio.md#calls).

## Validation requirements

1. Done in #3: export with the removal lines and list of the real permissions.
2. The checks of [configuration](../android/configuration.md#validation) and [permissions](../android/permissions.md#validation).

## Sources

In [configuration](../android/configuration.md#evidence-and-assumptions) and [permissions](../android/permissions.md#evidence). Facts, decisions and assumptions are separated there. Nothing was exported or run. That editor plugins must be inside `addons/` is known from Godot's plugin documentation and was not read again.
