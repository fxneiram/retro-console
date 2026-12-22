# Specification state

Snapshot rewritten at the end of every run. History is in #1.

- **Last run:** 2026-12-22 20:12 UTC
- **Progress:** 15 of 37 work issues done (excludes the log and two epics)
- **Done:** #2, #4, #5, #6, #11, #12, #13, #14, #15, #16, #18, #20, #21, #22, #26
- **In progress:** none
- **Blocked:** none
- **Next:** #33 test framework, then #37 privacy and #32 Android configuration. #7 visual system and #23 diagnostics are also ready; #3 is ready but needs an Android SDK. The five games (#27 to #31) still wait for #17 and #7.

## Decisions in force

- ADR-0001 (Accepted): Godot 4.7.2-stable, minimum SDK 24, target SDK 36
- ADR-0002 (Accepted, untested): AdMob through the Poing Studios plugin 5.1.0, which uses the Next-Gen SDK of Google; ads may be requested only with consent status `NOT_REQUIRED` or `OBTAINED`
- ADR-0003 (Accepted): no application Autoloads; `App` owns and injects the services
- ADR-0004 (Accepted): `Shell` owns app navigation, `GameSession` owns one open game; the creator of a scene is its only owner
- ADR-0005 (Accepted): games extend the abstract class `MiniGame`; one instance per run; `SceneTree.paused` freezes the game and only `GameSession` sets it
- ADR-0006 (Accepted): `GameList` names one definition file per game; broken entries are excluded one by one
- ADR-0007 (Accepted): threaded loading by `GameLoader`; cancelling drops the result; games may `preload` only scripts
- ADR-0008 (Accepted): three JSON files, verified after writing and replaced by rename with one backup ([persistence](../services/persistence.md))
- ADR-0009 (Accepted): one ad position, after a run ends and before its result; `AdsService` with a replaceable provider and a mock ([advertising](../services/advertising.md)). It replaced the ad after *Play again* or *Library*
- ADR-0010 (Accepted): 60 fixed ticks per second and integer rules in every game; no engine physics; one seed per run ([common rules](../games/common-rules.md))
- [Data models](../architecture/data-models.md): typed objects between components, one owner for each piece of state, one `GameError` type
- [Game lifecycle](../architecture/game-lifecycle.md): `App` reacts only to `FOCUS_OUT`, `FOCUS_IN` and Back; Back in the library moves the app to the background; one recorder per error category; leak check with pass criteria
- [Project structure](../architecture/project-structure.md): folders by feature with a table of allowed dependencies; one text file for all languages
- Back resumes a paused game; the consent form opens only over the library ([user flows](../product/user-flows.md))
- Layout: 720 × 1280 reference with `canvas_items` and `expand`; every game uses a fixed 672 × 960 playfield ([screens](../design/screens.md))
- Requirements baseline: 80 requirements, 38 critical, in [requirements.md](../product/requirements.md)

## Main risks

- Ad frequency (3 runs first, 2 after, 180 s) is a hypothesis; opening an ad within 1 s and its effect on the foreground are untested on a device (#3).
- Equal results of the integer rules on Linux and Android are expected but not observed (#33).
- Ad plugin on Godot 4.7.2 is documented but untested (#3). The test needs an Android SDK and preferably a device. The plugin has no `can_request_ads`, and part of its privacy interface is undocumented.
- Google ends support for its legacy Android ad SDK in June 2027; this rules out plugins that still use it.
- File handling on Android was read from source, not observed (#3 or the first device test).
- Godot 4.7.2 has no screen reader support on Android; accepted by the owner for the MVP (Q-008).
- Back on Android 16: Godot 4.7.2 uses the AndroidX callback, which stays supported when targeting API 36. Only the device check in #3 is pending, together with `moveTaskToBack` called from the engine.
- Changing Android's font size while the app lives may recreate the activity; the effect is unknown (#32).
- A scene with a missing asset loads without an error in an exported package, so only an automated test can catch it (#33).
- Threaded loading was tried on Linux only; Android behaviour and times are unmeasured (#33).
- The export preset must include all resources, because scenes are named by path (#32).
- A paused tree also stops a pausable test runner; #33 must handle it.
- One new game instance per run costs an instantiation at *Play again*; target 50 ms or less, unmeasured (#33).
- A call shown as a banner does not pause the activity; #19 must decide what happens to sound.
- The only test device is a Galaxy S21 FE, so low-end performance stays unvalidated.
- A new personal Google Play account adds at least 14 days of closed testing with 12 testers before production.

## Owner input

Q-001 to Q-008 were answered on 2026-12-22. No owner question is open.
