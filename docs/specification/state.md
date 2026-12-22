# Specification state

Snapshot rewritten at the end of every run. History is in #1.

- **Last run:** 2026-12-22 15:51 UTC
- **Progress:** 7 of 37 work issues done (excludes the log and two epics)
- **Done:** #2, #4, #5, #6, #11, #12, #13
- **In progress:** none
- **Blocked:** none
- **Next:** #14 shared data models, then #15 registration and loading. #21 advertising provider and #7 visual system are also ready; #3 is ready but needs an Android SDK.

## Decisions in force

- ADR-0001 (Accepted): Godot 4.7.2-stable, minimum SDK 24, target SDK 36
- ADR-0002 (Proposed): AdMob through the Poing Studios plugin
- ADR-0003 (Accepted): no application Autoloads; `App` owns and injects the services
- ADR-0004 (Accepted): `Shell` owns app navigation, `GameSession` owns one open game; the creator of a scene is its only owner
- ADR-0005 (Accepted): games extend the abstract class `MiniGame`; one instance per run; `SceneTree.paused` freezes the game and only `GameSession` sets it
- Back resumes a paused game; the consent form opens only over the library ([user flows](../product/user-flows.md))
- Layout: 720 × 1280 reference with `canvas_items` and `expand`; every game uses a fixed 672 × 960 playfield ([screens](../design/screens.md))
- Requirements baseline: 80 requirements, 38 critical, in [requirements.md](../product/requirements.md)

## Main risks

- Ad plugin on Godot 4.7.2 is documented but untested (#3). The test needs an Android SDK and preferably a device.
- Godot 4.7.2 has no screen reader support on Android; accepted by the owner for the MVP (Q-008).
- Back on Android 16: Godot 4.7.2 uses the AndroidX callback, which stays supported when targeting API 36. Only the device check in #3 is pending.
- A paused tree also stops a pausable test runner; #33 must handle it.
- One new game instance per run costs an instantiation at *Play again*; target 50 ms or less, unmeasured (#33).
- A call shown as a banner does not pause the activity; #19 must decide what happens to sound.
- The only test device is a Galaxy S21 FE, so low-end performance stays unvalidated.
- A new personal Google Play account adds at least 14 days of closed testing with 12 testers before production.

## Owner input

Q-001 to Q-008 were answered on 2026-12-22. No owner question is open.
