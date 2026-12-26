# Android configuration

- **Issue:** #32
- **Decision:** [ADR-0012](../adr/ADR-0012-android-build.md)
- **Depends on:** [ADR-0001](../adr/ADR-0001-godot-version.md), [ADR-0002](../adr/ADR-0002-ad-provider.md), [user flows](../product/user-flows.md), [game lifecycle](../architecture/game-lifecycle.md)
- **Requirements:** FR-NAV-004, FR-ADS-007, NFR-COMPAT-001 to NFR-COMPAT-003, NFR-SEC-001
- **Used by:** #3 (experiment), #19 (sound), [workflow](../development/workflow.md) (automation), [release process](release-process.md) (signing, versions, release), #38 (icons)

This document fixes the export presets and the behaviour that the app expects from Android. Permissions are in [permissions](permissions.md). The presets are in `export_presets.cfg` since #59, and TC-CHK-15 compares them with the tables below; the main values were tried in the [compatibility experiment](compatibility-experiment.md). **(H)** marks a project hypothesis.

## Environments

| | Development | Testing | Testing | Closed test | Production |
| --- | --- | --- | --- | --- | --- |
| **Preset** | `dev` | `device_tests` | `release_check` | `closed_test` | `store` |
| **Purpose** | Daily work, test ads, log | [Test app](../testing/strategy.md#test-app) | Performance and the full device pass | [Testers](release-process.md#which-build-goes-where) of Google Play | Users of Google Play |
| **Application ID** | `com.faxavi.retroconsole.dev` | `com.faxavi.retroconsole.tests` | `com.faxavi.retroconsole` | `com.faxavi.retroconsole` | `com.faxavi.retroconsole` |
| **App name** | FRE Dev | FRE Tests | Faxavi Retro Experience | Faxavi Retro Experience | Faxavi Retro Experience |
| **Template** | Debug | Debug; release only for a [timing that failed](../testing/strategy.md#timed-actions) | Release | Release | Release |
| **Format** | APK | APK | APK | AAB | AAB |
| **Architectures** | `arm64-v8a` | `arm64-v8a` | `arm64-v8a` | `arm64-v8a`, `armeabi-v7a` | `arm64-v8a`, `armeabi-v7a` |
| **Custom features** | None | `device_tests` | None | None | `live_ads` |
| **Ads** | Google test unit | Mock | Google test unit | Google test unit | Live unit |
| **Exclusion filter** | A | B | A | A | A |
| **Inclusion filter** | C | C, `*.json` | C | C | C |
| **Signature** | Debug key | Debug key | Debug key, given as release key; never uploaded | [Upload key](release-process.md#keys) | Upload key |

- **Exclusion filter** A is `tests/*, addons/gut/*, addons/app_export/*`; B is `addons/app_export/*`.
- **Inclusion filter** C is `shell/credits/*.txt`. A text file is not a resource and would otherwise be missing ([credits](../product/store-and-ip.md#credits-and-licences)).
- The computer (editor, desktop, automated tests) needs no preset. It uses the mock provider.
- The three application IDs can be installed side by side. `release_check`, `closed_test` and `store` share one, because the check must measure the product. `release_check` has another signature than an app from Google Play, so one must be uninstalled before the other is installed; this erases its records.
- `release_check` differs from `store` only in format, architectures, feature and signature. It exists because a person who tests the product would otherwise see live ads.
- `closed_test` is `store` without `live_ads`, for the [closed test](release-process.md#closed-test) of Google Play.
- An emulator needs `x86_64`. It is added to `dev` locally when necessary and never to `store`.

## Common values

They are equal in the five presets. An option that is not listed keeps the engine's default.

| Option | Value | Reason |
| --- | --- | --- |
| `gradle_build/use_gradle_build` | true | Needed by the plugin and by AAB |
| `gradle_build/min_sdk`, `target_sdk` | `24`, `36` | ADR-0001. Written explicitly, so that a new template cannot change them unnoticed |
| `gradle_build/compress_native_libraries` | false | Libraries stay aligned for [16 KB pages](#16-kb-pages) |
| `package/app_category` | Game | Keeps the portrait orientation on [large screens](#orientation-and-large-screens) |
| `package/retain_data_on_uninstall` | false | Uninstalling erases everything, as the privacy inventory says |
| `package/show_as_launcher_app`, `show_in_android_tv`, `exclude_from_recents` | false | Not used |
| `package/show_in_app_library` | true | Normal launcher entry |
| `user_data_backup/allow` | false | [Persistence](../services/persistence.md) |
| `screen/immersive_mode` | true | [System bars](#system-bars-and-safe-area) |
| `screen/edge_to_edge` | true | Same section |
| `screen/background_color`, `splash_screen/background_color` | `#0B0E1A` | Token `bg`; no flash of another colour at the start |
| `splash_screen/disable_godot_boot_splash` | false | SC-01. Both splashes show the same mark on the same colour |
| `screen/support_small`, `normal`, `large`, `xlarge` | true | NFR-COMPAT-003 |
| `launcher_icons/*` | The [files of the mark](../product/store-and-ip.md#the-mark): 192 px, and adaptive foreground, background and monochrome of 432 px | |
| `permissions/*` | [Permissions](permissions.md) | |
| `version/code` | The same number in all presets | [Versions](release-process.md#versions) |
| `version/name` | **Empty** | The engine then uses `application/config/version` |
| `keystore/*` | **Empty in Git.** Supplied by environment variables | [Keys](release-process.md#no-secret-in-the-repository) |
| `xr_features/xr_mode` | Regular | No XR |
| `shader_baker/enabled` | false | Not supported by the [renderer](../adr/ADR-0013-screen-effects-and-renderer.md) |
| Export mode | *Export all resources in the project* | [ADR-0006](../adr/ADR-0006-game-registration.md) |

Project settings that belong to the platform:

| Setting | Value |
| --- | --- |
| `rendering/renderer/rendering_method`, `rendering_method.mobile` | `gl_compatibility` ([ADR-0013](../adr/ADR-0013-screen-effects-and-renderer.md)) |
| `rendering/viewport/hdr_2d` | false |
| `rendering/textures/vram_compression/import_etc2_astc` | true. The engine refuses an Android export without it (observed in #59); the 2D images are imported lossless and do not use it |
| `application/boot_splash/image`, `application/boot_splash/bg_color` | The [splash file](../product/store-and-ip.md#the-mark), `#0B0E1A` |
| `display/window/handheld/orientation` | Portrait (1) |
| `display/window/energy_saving/keep_screen_on` | false ([lifecycle](../architecture/game-lifecycle.md#keeping-the-screen-on)) |
| `input_devices/pointing/emulate_mouse_from_touch`, `emulate_touch_from_mouse` | true, true ([input](../architecture/contracts.md#rules-for-nodes)) |
| `application/config/quit_on_go_back` | false |
| `application/run/main_scene.device_tests` | `res://tests/device/device_menu.tscn`, the menu of the test app; set by #60 together with the menu, because a setting must not name a missing scene |
| AdMob, Android, *Enabled* and *App Id* (set by the plugin's page) | See below |

**AdMob application ID.** The plugin offers one value for the project and none for each preset. Until the owner has an account it is the sample ID that Google publishes for tests. Afterwards it is the ID of the real app in every build, because the consent messages belong to it. This cannot show live ads: only the ad **unit** decides that, and `App` [selects it](../services/advertising.md#which-provider-and-which-identifier).

The plugin, enabled in `project.godot` together with `addons/app_export/`, registers its settings at each start of the editor and saves `project.godot` if one is missing, which rewrites the file. **All its settings are therefore written out in the `[admob]` section**, with mediation off. It also writes `addons/admob/csharp/.gdignore` in a project without C#; that file is committed ([third-party code](../../addons/VERSIONS.md)).

## The Gradle project

- `android/` is generated from the engine's template and **never edited or committed**. The command-line option `--install-android-build-template`, used together with an export, creates it again ([steps](../development/workflow.md#package)).
- Everything the manifest needs beyond the presets comes from one small export plugin of our own, `addons/app_export/`, which runs only in the editor:

| Property | Value |
| --- | --- |
| Files | `plugin.cfg`, `plugin.gd` (`EditorPlugin`, registers the next one), `app_export_plugin.gd` (`EditorExportPlugin`) |
| `_supports_platform` | True only for Android |
| `_get_android_manifest_element_contents` | Returns the [removal lines](permissions.md#removed), the same in debug and release |
| Anything else | Nothing. It adds no code to the app |
| In the package | No: excluded in every preset |

- Tool versions are those of the engine's template (ADR-0001): Java 17, compile SDK 36, build tools 36.1.0, NDK 29.0.14206865. The Godot 4.7 manual still lists version 35 packages; the template is the stronger source.

## System bars and safe area

**Facts**

- For an app that targets API 35 or higher, Android 15 and later always draw it edge to edge. With target 36, on Android 16 there is no way to opt out. The three-button bar has a translucent background, the gesture bar a transparent one.
- The engine's option `edge_to_edge` gives translucent bars with content behind them; `immersive_mode` hides both bars.
- The engine's safe area leaves out the cutout and any visible bar ([screens](../design/screens.md#verified-platform-facts-2026-12-22)).

**Decision:** immersive mode **and** edge to edge. The second matters only when Android shows the bars in spite of the first, for example in a split screen: old and new versions then behave alike.

| Situation | Expected result |
| --- | --- |
| Normal | No bars. Background fills the display, also behind the cutout; controls stay in the safe area |
| User swipes from an edge | Bars appear over the app for a moment. No layout change is required; if the engine reports a new size, `SafeColumn` follows it |
| Android keeps the bars visible | The safe area excludes them; the layout has room ([minimum safe height](../design/screens.md#safe-area)) |
| Another app or an ad was in front | Bars are hidden again after the return. DV-18 checks it. If they are not, `App` requests full screen again on *foreground gained* |

**Consequence for play.** With hidden bars, Android may need a second gesture or tap for Home and Back. This protects a run from accidental exits. It never locks the user in, because every screen has a visible control for the way back (FR-NAV-001). *Assumption:* the exact number of gestures varies by version and maker; DV-06 records it.

Google Play may warn about old edge-to-edge calls in the engine. A Godot maintainer describes the warning as harmless if the app is displayed correctly. It does not block a release.

## Back

**Facts:** with target 36 on Android 16, the predictive Back animations are on, `onBackPressed` is not called and the Back key is not sent. Callbacks of the supported Back interfaces still work.

- The engine registers such a callback and does not depend on the two removed ways ([evidence](../product/user-flows.md#verified-platform-facts-2026-12-22)). The app therefore needs **no** opt-out, and `android:enableOnBackInvokedCallback="false"` must not be added: Google calls it temporary.
- The callback is always active, so Android shows no preview of the home screen during the gesture. The app accepts this.
- What each screen does is in [game lifecycle](../architecture/game-lifecycle.md#back). FR-NAV-004 is met there with `moveTaskToBack`.

## Orientation and large screens

**Fact:** with target 36, Android 16 ignores a fixed orientation on displays at least 600 dp wide. Games, as declared by `android:appCategory`, are exempt, unless the user chooses otherwise in the device settings.

`package/app_category` = *Game* therefore keeps portrait on tablets. If a user or a maker overrides it, the layout remains the centred column of [screens](../design/screens.md#behaviour-by-aspect-ratio). In landscape or a short window the screens may scroll and the playfield shrinks. That is usable but not a supported layout, and it is not tested in the MVP.

## Changes of the device configuration

**Fact:** when something changes that the activity does not declare in `configChanges`, Android ends the activity and creates a new one. The engine's manifest does not declare the font size (`fontScale`).

Normally the user leaves the app to change such a setting, so the run is already paused. From the quick settings it can also happen during a run. Records and settings are saved in both cases, because they are written when they change. **Accepted results:** the same screen, or a normal start at the library as after process death (FR-LIFE-003). A crash, a black screen or a blocked app is a fault. DV-20 tests font size, display size, dark mode and language.

If DV-20 finds a fault, the remedy is a declaration in the manifest, which the export plugin of this document cannot make, because it can only add content inside the activity. A new issue would then compare an edited template with a correction in the engine. This is not prepared in advance.

## Audio focus

**Facts**

- Android asks an app to request audio focus before it plays. The automatic fading of Android 12 and its muting during a call apply to apps that have requested the focus. The page read does not say what happens to an app that never asks.
- Requests need the app to be in front if it targets API 35 or higher.
- No interface for audio focus was found in Godot. A [proposal](https://github.com/godotengine/godot-proposals/issues/8582) that asks for related features had no decision in the copy read, from September 2026.

**Decision:** the MVP neither requests nor observes audio focus.

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. No request** | Nothing to maintain. The user's own music continues, which is common in casual games | The game's music plays over it until the user sets *Music* to 0. Android does not mute the app during a call; the app [does it itself](../services/audio.md#calls) |
| B. Request through `AndroidRuntime` | Correct behaviour with other players | Native calls with a listener that nobody has tried on this engine; stops the user's music |
| C. A native plugin | Complete control | A second native part to maintain |

| Event | Result |
| --- | --- |
| Home, lock, full-screen call, ad | *Foreground lost*: the app is silent (FR-AUD-002, FR-AUD-003) |
| Call shown as a banner | The activity stays in front, so the app would keep playing. `AudioService` asks for the [audio mode](../services/audio.md#calls) and mutes itself within 1 s. DV-09 confirms it |
| Headphones unplugged | Not handled. Android sends the sound to the speaker |

## 16 KB pages

**Fact:** Google Play requires that apps targeting API 35 or higher support memory pages of 16 KB on 64-bit devices. From 1 February 2027 it refuses updates that do not.

The native libraries come from the engine and possibly from the ad plugin. A [check in every release](release-process.md#b-bundle): `zipalign -c -P 16 -v 4 <apk>` for `release_check`, and `bundletool dump config --bundle=<aab>` must show `PAGE_ALIGNMENT_16K`. A failure blocks the release.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| The presets have the values of both tables | Automated check that reads `export_presets.cfg` | NFR-COMPAT-001, FR-ADS-007 |
| `live_ads` exists only in `store`; no preset contains a password or key path | Same | FR-ADS-007 |
| The manifest of the artifact shows minimum 24, target 36, category game, portrait, backup off, the right application ID, not debuggable in release | Review of `aapt2 dump badging` and `aapt2 dump xmltree`, or `bundletool dump manifest` | NFR-COMPAT-001 |
| Permissions equal the list | [Permissions](permissions.md#validation) | NFR-SEC-001 |
| The package contains neither `tests/`, `addons/gut/` nor `addons/app_export/` | File list (TC-CHK-19, RV-03) | NFR-SEC-001 |
| System bars, cutout, return from an ad | Device, DV-18 | NFR-COMPAT-002 |
| Back by gesture and button on the reference device | Device, DV-06, DV-07 | FR-NAV-002, FR-NAV-004 |
| Font size, display size, dark mode and language changed while *Paused* and in *Library* | Device, DV-20 | FR-LIFE-002, FR-LIFE-003, NFR-STAB-001 |
| 16 KB alignment | [Release checklist](release-process.md#b-bundle), RV-19 for bundles | NFR-STAB-001 |

## Evidence and assumptions

**Verified, 2026-12-22,** in stored copies dated between September and December 2026, read through a summarizing tool:

- Names and meaning of the export options, and the variables `GODOT_ANDROID_KEYSTORE_*` that replace the keystore fields. ([EditorExportPlatformAndroid, 4.7](https://docs.godotengine.org/en/4.7/classes/class_editorexportplatformandroid.html), [Exporting for Android, 4.7](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html))
- `--install-android-build-template` and its use with an export. ([Command line, 4.7](https://docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html))
- An export plugin can add content to the elements `manifest`, `application` and `activity`, only with a Gradle build. ([EditorExportPlugin, 4.7](https://docs.godotengine.org/en/4.7/classes/class_editorexportplugin.html))
- AAB and plugins need the Gradle build; Google Play demands 64-bit libraries. ([Android for Godot](https://developer.android.com/games/engines/godot/godot-export))
- Edge to edge, Back and orientation. ([Android 16](https://developer.android.com/about/versions/16/behavior-changes-16), [edge to edge](https://developer.android.com/develop/ui/views/layout/edge-to-edge)) The Play warning: [engine issue 111220](https://github.com/godotengine/godot/issues/111220).
- [Audio focus](https://developer.android.com/media/optimize/audio-focus), [configuration changes](https://developer.android.com/guide/topics/manifest/activity-element), [page sizes](https://developer.android.com/guide/practices/page-sizes).
- Place of the AdMob application ID. ([Plugin](https://poingstudios.github.io/godot-admob-plugin/stable/))

**Not read:** the two manifest files of the engine's template; the fetch service was at its limit. That is why the [permission check](permissions.md#validation) compares the finished artifact and not the sources.

**Observed on 2026-12-25** in the [experiment](compatibility-experiment.md), with a disposable project: the Gradle export as APK and AAB, minimum 24 and target 36, category game, backup off, the removal lines of an export plugin, the version name taken from the project setting, and 16 KB alignment. The ad plugin has no native code. The engine hides the bars again after an ad, with three-button navigation. **Not run:** the five presets themselves, and a release build on a phone. The commands of `bundletool` were confirmed in its help on 2026-12-23; those of `aapt2` are named from general knowledge.
