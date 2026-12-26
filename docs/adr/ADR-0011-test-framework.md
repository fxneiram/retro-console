# ADR-0011: GUT for automated tests, with hand-written fakes

- **Status:** Accepted; first-run checks pending
- **Date:** 2026-12-22
- **Issue:** #33
- **Requirements:** FR-GAME-008, FR-GAME-009, NFR-PERF-001 to NFR-PERF-004, NFR-STAB-001

## Context

The specification asks for tests of rules without a scene, tests with the scene tree, contract tests repeated for each game, and a small set on one Android device. Most tests pause the tree. The engine is fixed at 4.7.2 ([ADR-0001](ADR-0001-godot-version.md)).

## Problem

Which tool runs the tests, and how do they control pause, time, chance and ads?

## Options considered

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. GUT 9.7.1** | Its README lists 4.7.x. Command line with exit code and JUnit file, parameters, waiting, hooks, orphan check, documented run on a device. Engine errors fail a test by default | No touch helper is documented. Its runner is stopped by a paused tree unless configured. Doubles changed their behaviour in 9.7.0 |
| B. gdUnit4 6.2.x | Scene runner with simulated touch; parameters; command line | Lists 4.7 and 4.7.1, not 4.7.2. Larger, with C# support that is not needed. Its next version drops engines below 4.7 |
| C. Own runner | No dependency | Reporting, waiting and error detection would have to be written and tested |

## Decision

1. **GUT 9.7.1**, copied unmodified to `addons/gut/`. Its editor plugin is optional; the command line is the reference.
2. **The runner has process mode `ALWAYS`**, set by the pre-run hook. Scenes under test inherit it, exactly as they inherit it from `App`. Only the parent of a game is `PAUSABLE`, as `Playfield` is.
3. **Fakes are ordinary classes in `tests/fakes/`.** GUT doubles, stubs and spies are not used.
4. Automated tests run without a display. What needs a renderer, Android or a person is a separate, short list.
5. The device runs the same tests from a separate test app, never from the product app.

The details are in the [testing strategy](../testing/strategy.md).

## Rationale

GUT is the only one of the two that lists the 4.7 line without naming patches, and its failure on engine errors covers what most contract tests ask for. The advantage of gdUnit4, touch simulation, is one short helper here.

Doubles in 9.7.0 return a default value where they returned `null`, which its release notes say may cause false results. The app injects every dependency (ADR-0003), so a fake is a few lines and its behaviour is visible.

## Consequences

- `addons/gut/` and `tests/` are excluded from every preset except the test app.
- `App` needs one place where tests supply services ([component responsibilities](../architecture/component-responsibilities.md#services-supplied-by-a-test)).
- An upgrade of Godot includes a check of the GUT version.
- There is no measure of code coverage. Completeness is judged by table rows and requirements (#36).

## Risks

- **Run on 2026-12-26:** the nine checks below passed on 4.7.2 (see *Result*). A new version of Godot or GUT repeats them.
- **A test script that does not load is skipped silently.** The post-run hook counts the scripts.

## Validation requirements

First task of development, before any feature. On 4.7.2, without a display:

| ID | Check | Pass |
| --- | --- | --- |
| FW-01 | One passing and one failing test | Exit codes 0 and 1; JUnit file written |
| FW-02 | With `SceneTree.paused`, wait 10 physics and 10 process frames | The test continues; a `PAUSABLE` child counted no frame, an `ALWAYS` child did |
| FW-03 | `push_error`, a script error and a failed `assert` inside tested code | Each fails the test; each can be expected with `assert_push_error` or `assert_engine_error` |
| FW-04 | The touch helper on a `Button`, and on a `Control` that reads `_gui_input`, at 720 × 1280 and 720 × 1680 | The right node reacts once, also while the tree is paused |
| FW-05 | One lost node | `assert_no_new_orphans` fails |
| FW-06 | A test script with a syntax error | The run ends with exit code 1 |
| FW-07 | A test with parameters built from `GameList` when the script is created | One execution for each entry |
| FW-08 | A run with and without `--fixed-fps 60` | Same results |
| FW-09 | A `ScrollContainer` with buttons set to *Pass* and `scroll_deadzone` 23; the finger moves 23 u, then 24 u | 23 u: the button acts, no scrolling. 24 u: the list scrolls, the button does not act |

### Result

**All nine passed on 2026-12-26** with Godot 4.7.2 and GUT 9.7.1 without a display (#42). FW-02, FW-03 (expected forms), FW-04, FW-07 and FW-09 are `tests/checks/test_framework.gd`; FW-01, FW-03 (unexpected forms), FW-05, FW-06 and FW-08 run alone through `ci/framework_check.sh` on the fixtures of `tests/checks/fixtures/`, whose prefix `fixture_` keeps them out of the normal run. FW-06 writes its broken script only for the run. A failed `assert` in tested code counts as one engine error. FW-07 uses a stand-in list with the shape of `GameList` until the real list exists (#45).

## Sources

Read on 2026-12-22; some pages were stored copies from October to December 2026.

**Verified**

- Version table and features: [GUT](https://github.com/bitwes/Gut/blob/main/README.md), [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4/blob/master/README.md). Changes in 9.7.0 and 9.7.1: [GUT releases](https://github.com/bitwes/gut/releases). gdUnit4 plans: [issue 1354](https://github.com/godot-gdunit-labs/gdUnit4/issues/1354), title only.
- [Command line](https://gut.readthedocs.io/en/latest/Command-Line.html) and [hooks](https://gut.readthedocs.io/en/latest/Hooks.html), from the pages of 9.6.1; [error tracking](https://gut.readthedocs.io/en/v9.7.0/Error-Tracking.html), [parameters](https://gut.readthedocs.io/en/v9.7.0/Parameterized-Tests.html), [waiting](https://gut.readthedocs.io/en/v9.7.0/Awaiting.html), [memory](https://gut.readthedocs.io/en/v9.7.0/Memory-Management.html) and [devices](https://gut.readthedocs.io/en/v9.7.0/Running-On-Devices.html), from those of 9.7.0.
- Process mode is inherited from the nearest ancestor that sets one. ([Godot](https://docs.godotengine.org/en/stable/tutorials/scripting/pausing_games.html))

**Not verified:** how GUT counts frames internally; the source file could not be read. FW-02 decides.
