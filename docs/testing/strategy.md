# Testing strategy

- **Issue:** #33
- **Decision:** [ADR-0011](../adr/ADR-0011-test-framework.md)
- **Depends on:** [contracts](../architecture/contracts.md), [game lifecycle](../architecture/game-lifecycle.md), [common rules](../games/common-rules.md), [advertising](../services/advertising.md), [persistence](../services/persistence.md)
- **Used by:** #32 (test app preset), #34 (automation), #35 (release), #36 (test cases)

This document defines tools, levels and methods. The checks themselves are in the *Validation* section of each document; #36 turns them into numbered test cases. Code blocks are contract illustrations, not product code. **(H)** marks a project hypothesis.

## Levels

| Level | Runs | Contains | Verify column |
| --- | --- | --- | --- |
| **Unit** | Computer, no display | Classes without the scene tree | Unit |
| **Scene** | Computer, no display | Nodes, signals, input, pause, layout | Scene |
| **Check** | Computer, no display | Searches in source files, names, project settings, texts | Unit, or Review where the requirement says *Review* and a search helps |
| **Device** | Reference device | What needs Android, a renderer or real time | Device |
| **Review** | A person | Reading, looking, comparing | Review |

A test goes to the lowest level that can fail for the right reason. All levels except *Device* and *Review* run in one command.

## Test types

GUT means GUT 9.7.1 on Godot 4.7.2. "Automatic" means at every push (#34).

| # | Type | Tool | Scope | Folder | When |
| --- | --- | --- | --- | --- | --- |
| 1 | Unit | GUT | `Settings`, `Records`, `AdPolicy`, `GameRegistry`, `SeedSource`, layout functions | `tests/unit/` | Automatic |
| 2 | Integration | GUT | `App` with real services, a temporary directory, `MockAdProvider` and the fake game: start, one run, record, new start | `tests/scene/` | Automatic |
| 3 | Scene-level | GUT | Each screen alone, with fakes: content, signals, sizes and texts in every active language and the [test language](../architecture/project-structure.md#languages) at four sizes | `tests/scene/` | Automatic |
| 4 | Game mechanics | GUT | Rules classes, difficulty tables, replays | `tests/games/<id>/` | Automatic |
| 5 | State machine | GUT | Every cell of the [session table](../architecture/game-lifecycle.md#state-and-event-table) and of the [ad table](../services/advertising.md#states); states of each game | `tests/scene/`, `tests/games/<id>/` | Automatic |
| 6 | Persistence | GUT | Every row of reading and writing, on real files | `tests/unit/` | Automatic |
| 7 | Advertising mock | GUT, `MockAdProvider` | Every outcome of the mock table; random sequences | `tests/unit/`, `tests/scene/` | Automatic |
| 8 | Navigation | GUT | Transitions N1 to N18; Back in every state | `tests/scene/` | Automatic |
| 9 | Lifecycle | GUT; Device | Notifications sent to `App`; [leak check](../architecture/game-lifecycle.md#leak-check). On the device, the real Android events | `tests/scene/` | Automatic; before a release |
| 10 | Performance | `adb`, timing scene | [Performance](#performance) | `tests/device/` | When a game is finished; before a release |
| 11 | Android device | Test app, product app, a person | [Device-only tests](#device-only-tests) | `tests/device/` | Before a release |
| 12 | Regression | All of the above | [Regression](#regression) | As above | Automatic; before a release |

The contract tests CT-01 to CT-20 are of types 3 and 4. They are in `tests/contract/`, receive the games from `GameList` as parameters and need no change for a new game.

## Running the tests

```text
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 -s addons/gut/gut_cmdln.gd \
      -gconfig=res://tests/gut_config.json -gexit -gjunit_xml_file=<file>
```

- The first command is needed after a fresh copy of the repository.
- `--fixed-fps 60` removes the wait for real time, so a run of 3 minutes takes seconds.
- `-d`, which GUT's documentation shows, is left out: it opens a console debugger, which could wait for input on an error. The editor build is a debug build in any case.
- Target for the complete run: 5 minutes or less (H). #34 sets a hard limit.

`tests/gut_config.json`: directory `res://tests` with subdirectories, prefix `test_`, `failure_error_types` = `["engine", "gut", "push_error"]`, and these hooks:

| Hook | Does |
| --- | --- |
| `tests/pre_run.gd` | Sets the process mode of the runner to `ALWAYS` and the window to 720 × 1280. Deletes and creates `user://tests/` |
| `tests/post_run.gd` | Sets exit code 1 if fewer scripts ran than there are `test_*.gd` files, or if a test is pending |

An engine error therefore fails any test, which is the meaning of "no engine error" in this specification. A test that provokes an error on purpose must expect it with `assert_engine_error` or `assert_push_error`.

## Controlled conditions

| Condition | Method |
| --- | --- |
| **Pause** | The runner is `ALWAYS`, and so are the scenes under test. A game tested alone is added to `TestPlayfield`: a `Control` of 672 × 960 with process mode `PAUSABLE`, like the real `Playfield` |
| **Ticks** | `wait_physics_frames`. Rules classes are tested by calling `step` in a loop, without waiting |
| **App timers** (countdown, card, limits) | They count frames; with `--fixed-fps 60`, 2 s are 120 frames |
| **Clocks of `AdsService`** | `FakeClock`, passed as `Callable` |
| **Work in another thread** (`GameLoader`) | Real time, not frames: with a fixed rate, 300 frames may pass before a file is loaded. The helper `wait_real(condition, 5000)` waits for frames until the condition holds or 5 s of the system clock have passed |
| **Chance** | `FakeSeedSource` with a given list; `run_seed` for a game alone |
| **Ads and consent** | `MockAdProvider` with set outcomes |
| **Files** | A new directory in `user://tests/` for each test. No test reads or writes the real documents |
| **Language, size, margins** | Set by the test and restored in `after_each` |
| **Foreground and Back** | The engine notification is sent to `App` |

### Fakes and helpers

| File in `tests/fakes/` | Replaces |
| --- | --- |
| `fake_local_store.gd` | `LocalStore`, in memory; can be told to fail |
| `fake_clock.gd` | Both clocks |
| `fake_seed_source.gd` | `SeedSource` |
| `fake_ads_service.gd` | `AdsService`, for the session table only |
| `fake_audio_service.gd`, `fake_diagnostics.gd` | The services of the same name; they list the calls |
| `fake_game/` | A `MiniGame` with scene and definition, on which a test triggers every signal, also illegal ones |

A fake extends the class it replaces, so a changed signature is an error when the script loads. `tests/support.gd` holds the helpers `wait_real`, `tap`, `drag` and `TestPlayfield`.

**Touch.** `tap(position)` and `drag(...)` send `InputEventScreenTouch` and `InputEventScreenDrag` through `Input.parse_input_event`, then call `Input.flush_buffered_events()`. This is the route that applies the project's touch settings; `Viewport.push_input` skips them. Both take an optional finger, 0 by default; other fingers are used only by the tests of [input](../architecture/contracts.md#validation-of-input). Without a display the window measures 64 × 64 pixels and touches miss their targets, so `pre_run.gd` sets it to 720 × 1280, and a test that needs another size restores this one. "Ten taps in one frame" are ten calls without a wait.

### Replays

Each game has `tests/games/<id>/replays.json` with at least three entries:

| Field | Type | Content |
| --- | --- | --- |
| `seed` | integer | `run_seed` |
| `actions` | list of `[tick, action]` | In order; the meaning of an action is that of the game |
| `ticks` | integer | Number of calls of `step` |
| `score` | integer | Expected score |
| `hash` | text | SHA-256 over `var_to_bytes(snapshot())` after every tick, in order |

- At least one entry reaches the end of a run, and one reaches the highest difficulty.
- A changed hash is a changed rule. The file is replaced only in the commit that changes the rule on purpose, and the message says why.
- The replay at other frame rates is a second run of the scene replays only, with `--fixed-fps 30` (2 ticks per frame) and `--fixed-fps 7` (8 or more). The test asserts the number of ticks that a frame really had.
- The test *500 ms frame runs 8 ticks* runs without `--fixed-fps`, because that option may change the limit. It blocks one frame with `OS.delay_msec(500)`.

## What cannot be tested without a display

`--headless` uses a display driver that draws nothing. Not covered there: the look of the CRT effects, shader errors, contrast, colours and text rendering. These belong to *Review*, on a computer with a display or on the device. For the [effect card](../design/visual-system.md#measuring-the-budget) a virtual display with software OpenGL is enough. Layout sizes, visibility of nodes and the absence of an effect pass (NFR-PERF-005) are properties of nodes and are tested without one.

## Test app

A separate export preset, `device_tests`, defined with the others in [Android configuration](../android/configuration.md#environments):

| Property | Value |
| --- | --- |
| Application ID | `com.faxavi.retroconsole.tests`, so it is installed next to the product and cannot touch its data |
| Content | Everything except `addons/app_export/`, with `tests/`, `addons/gut/` and `*.json` files |
| Feature | `device_tests`; the project setting `application/run/main_scene.device_tests` = `res://tests/device/device_menu.tscn` |
| Ads | `MockAdProvider` only, because the tests always [supply the services](../architecture/component-responsibilities.md#services-supplied-by-a-test); never a network request |
| Signature | Debug. Never uploaded |

`device_menu.tscn` has two buttons:

1. **Tests:** a `GutControl` that runs the replays, the loader cases, the contract tests and the leak check, and writes the JUnit file to `user://`. The result is on the screen.
2. **Timings:** a scene without GUT, so that it also works in a release build. It shows median, 95th percentile and maximum of each [timed action](#timed-actions).

Every other preset also excludes `tests/*` and `addons/gut/*`.

## Performance

**Device:** Samsung Galaxy S21 FE, the only one (Q-006). The report states model, chipset, Android version, build, date and screen effects level. Results say nothing about weaker phones.

**Conditions:** release build of the product, except where stated; airplane mode; battery saver off; battery above 50 %; other apps closed; 5 minutes of rest before each series. Frame rate is measured with *Motion smoothness* at its standard and at its high setting; both must pass.

| Requirement | Method | Pass |
| --- | --- | --- |
| **NFR-PERF-001**, smooth play | See below, for each game | At least 95 % of frames in buckets up to 17 ms |
| **NFR-PERF-002**, cold start | `adb shell am start -S -W com.faxavi.retroconsole/<activity>`, 10 times; value `TotalTime` | Median under 2,000 ms, none of 5,000 or more |
| **NFR-PERF-003**, opening a game | Timed action, 20 times for each game, the first after a new start of the app | 1,000 ms or less in every case (H) |
| **NFR-PERF-004**, memory | Leak check in the test app, debug | As stated there |

**Frames.** A person plays for 3 minutes with *full* effects, starting new runs as needed.

```text
adb shell dumpsys SurfaceFlinger --timestats -clear -enable     # when play begins
adb shell dumpsys SurfaceFlinger --timestats -dump              # after 3 minutes
adb shell dumpsys SurfaceFlinger --timestats -disable
```

1. Take the section whose `layerName` contains `SurfaceView` and the application ID.
2. Add the values of `presentToPresent` from `0ms` to `17ms` and divide by the sum of all its values.
3. Report also the share above 50 ms, which Android vitals calls slow; more than 25 % would be a slow session.

The limit of 16.7 ms falls inside the bucket `17ms` or below. A missed frame appears at 25 ms or more on a 120 Hz screen and at 33 ms on a 60 Hz screen, so the boundary is not ambiguous. The method needs no code in the app.

`TotalTime` ends with the first frame of the activity, which may be the engine's start image and not the library. The time until the library is visible is read from a screen recording and reported without a limit.

### Timed actions

Measured by the timings scene with `Time.get_ticks_usec()`, from the simulated tap to `RenderingServer.frame_post_draw` of the first frame that shows the target. A debug build is measured first; its times are normally longer. Only if a limit is exceeded, the same preset is exported as a release build and that value decides.

| Action | Repetitions | Limit | If exceeded |
| --- | --- | --- | --- |
| Library to *Ready* | 20 for each game | 1,000 ms (H), NFR-PERF-003 | Reduce the assets of the game |
| *Play again* to the first frame of the new run | 20 for each game | 50 ms (H), ADR-0005 | Prepare the instance during *Result* |
| *Library* to the first frame of the library | 20 | 50 ms (H), ADR-0004 | Keep the library in memory |
| One `step` of the rules at the highest difficulty | 10,000 for each game | 95th percentile 1 ms, maximum 4 ms (H), ADR-0010 | Reduce objects or simplify the rule |
| `write_document` of `records` | 200 | 8 ms, 95th percentile (H) | Examine before any change: a write never happens during play |

## Device-only tests

These cannot be replaced by a test on a computer. They are done by a person with the product app unless stated, before every release, in the debug build for ads (test ads only).

| ID | Test | Requirement |
| --- | --- | --- |
| DV-01 | Test app, *Tests*: replays give the same score and hash as on Linux | FR-GAME-009 |
| DV-02 | Test app, *Tests*: loader cases, contract tests, leak check | FR-GAME-008, FR-GAME-010, FR-NAV-005, NFR-PERF-004 |
| DV-03 | Test app, *Timings* | NFR-PERF-003 |
| DV-04 | Frames, five games | NFR-PERF-001 |
| DV-05 | Cold start | NFR-PERF-002 |
| DV-06 | Back by gesture and by button, on every screen | FR-NAV-002 |
| DV-07 | Back in the library, then return | FR-NAV-004 |
| DV-08 | Home, screen lock and full-screen call during play and during the countdown | FR-LIFE-001, FR-AUD-002 |
| DV-09 | Call banner, ringing and then answered, during play and in *Library*: silent within 1 s, sound afterwards. Notification shade during play | FR-LIFE-001, FR-AUD-002 |
| DV-10 | One minute in the background on each screen | FR-LIFE-002 |
| DV-11 | End the process from Android while *Result* is visible and during a run; start again | FR-REC-001, FR-LIFE-003 |
| DV-12 | First start after installation: no step before the library, except a consent form | FR-LIFE-004 |
| DV-13 | Screen timeout of 15 s on each screen | FR-LIFE-005 |
| DV-14 | Full session in airplane mode from the first start | NFR-OFF-001 |
| DV-15 | Test ad: opens, closes, sound silent, Back, Home during the ad | FR-ADS-003, FR-AUD-003 |
| DV-16 | Consent with the provider's test settings: required, refused, not required; *Privacy options*; ad requests carry the age treatment, by the method found in #3 | FR-ADS-005, FR-PRIV-002, FR-PRIV-003 |
| DV-17 | Privacy policy opens; with the browser disabled, the address is shown | FR-PRIV-001 |
| DV-18 | Screens with cutout and both kinds of system navigation; no symbol under a rounded corner | NFR-COMPAT-002 |
| DV-19 | All tests of this table without a crash or an ANR | NFR-STAB-001 |
| DV-20 | Change font size, display size, dark mode and language of Android in *Library*, *Paused* and, from the quick settings if offered, *Playing*; return. The same screen or a normal start at the library ([accepted results](../android/configuration.md#changes-of-the-device-configuration)) | FR-LIFE-002, FR-LIFE-003 |
| DV-21 | Repeat DV-04 with *Screen effects* off, for the game with the lowest share in DV-04. The share with *Full* is at most 2 percentage points lower (H). Otherwise the [fallback steps](../design/visual-system.md#performance-budget-and-fallback) | NFR-PERF-001, NFR-PERF-005 |
| DV-22 | [Listening](../services/audio.md#validation): every cue and both tracks at levels 1, 6 and 10; delay between touch and sound | FR-AUD-001 |

**Not covered by the device:** API 24 to the version before that of the phone, weak processors, small and wide screens. #35 decides whether an emulator with API 24 and the pre-launch report of Google Play are used; until then NFR-COMPAT-001 is proved only by the manifest.

For DV-19 the log is examined after the session with `adb logcat -b crash -d`, and any "not responding" window counts as a failure. The rates of Android vitals exist only after publication.

## Regression

1. The complete automatic set runs at every push. There is no reduced set, because it is short.
2. A corrected fault gets a test that failed before the correction, at the lowest level that shows it. If only the device shows it, it gets a row in the table above.
3. DV-01 to DV-22 are repeated for every release. After a change that touches only one game, DV-04 is limited to that game.
4. A new version of Godot, GUT or the ad plugin requires FW-01 to FW-09, all automatic tests and all device tests.
5. A failing or unreliable test is corrected or its fault is. It is not disabled and not repeated until it passes.

## Verified facts and assumptions

**Verified, 2026-12-22**

- `--headless` selects the headless display driver and the dummy audio driver; `--import` needs an editor build; `--fixed-fps` disables synchronization with real time; `--script` and `--path` do not work in the official export templates, so the test app starts from a scene. ([Command line, 4.7](https://docs.godotengine.org/en/4.7/tutorials/editor/command_line_tutorial.html))
- `Viewport.push_input` does not apply the project's input emulation settings. ([Viewport, 4.7](https://docs.godotengine.org/en/4.7/classes/class_viewport.html), [Input, 4.7](https://docs.godotengine.org/en/4.7/classes/class_input.html))
- Project settings can be overridden with a feature tag, including a custom feature of a preset, and only in the exported project. ([Feature tags, 4.7](https://docs.godotengine.org/en/4.7/tutorials/export/feature_tags.html))
- On a device GUT is started by a scene with `GutControl`, needs `*.json` in the export filter, ignores its exit flags and can write only to `user://`. ([GUT 9.7.0](https://gut.readthedocs.io/en/v9.7.0/Running-On-Devices.html))
- The `timestats` commands, the histogram and the definition of a slow session. ([Slow sessions](https://developer.android.com/games/optimize/vitals/slow-session), [Frame rate](https://developer.android.com/games/optimize/framerate))
- The `am start` command and its values. ([Startup time](https://developer.android.com/topic/performance/issues/launch-time))

**Assumptions**

| Assumption | Checked by |
| --- | --- |
| GUT behaves as documented on 4.7.2 | FW-01 to FW-09 |
| The simulated touch reaches the interface without a display | FW-04. Otherwise the helper sends touch and mouse events with `push_input` |
| The main scene can be overridden by a feature | First export of the test app. Otherwise the setting is changed for that export only |
| `var_to_bytes` gives equal bytes on Linux and Android for dictionaries of integers | DV-01, which compares the score separately from the hash |
| `--fixed-fps` keeps the number of ticks per second | FW-08 and the tick count asserted by the replay test |
| Histogram labels are whole milliseconds, not rounded up | First use: a 60 Hz screen must show its peak at 16 or 17 ms |

Nothing in this document has been run. The tests of the engine described in earlier documents were made without GUT.
