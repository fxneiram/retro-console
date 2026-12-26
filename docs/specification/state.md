# Specification state

Snapshot rewritten at the end of every run. History is in #1.

- **Last run:** 2026-12-25 22:40 UTC, with the owner in a chat (not a scheduled run)
- **Progress:** 37 of 37 work issues done (excludes the log and two epics). Both epics, #10 and #25, are closed
- **Done:** #2 to #9, #11 to #24, #26 to #40
- **In progress:** none
- **Blocked:** none
- **Specification:** complete. The [completeness checklist](completeness-checklist.md) is fully evidenced; [traceability matrix](traceability-matrix.md), [architecture review](architecture-review.md) and [assumptions and risks](assumptions-and-risks.md) are written. The `[GATE]` issue, #41, waits for the owner's approval in a chat
- **Next:** nothing for the specification loop. Development starts only with the owner's explicit approval to Claude in a chat (operating note 7)
- **Scheduled task:** paused since 2026-12-23 and left paused, because the `[GATE]` issue exists (operating note 10)

## Decisions in force

- ADR-0001 (Accepted): Godot 4.7.2-stable, minimum SDK 24, target SDK 36
- ADR-0002 (Accepted, confirmed on the device): AdMob through the Poing Studios plugin 5.1.0, which uses the Next-Gen SDK of Google; ads may be requested only with consent status `NOT_REQUIRED` or `OBTAINED`, and only after the request configuration was read back from the SDK
- ADR-0003 (Accepted): no application Autoloads; `App` owns and injects the services
- ADR-0004 (Accepted): `Shell` owns app navigation, `GameSession` owns one open game; the creator of a scene is its only owner
- ADR-0005 (Accepted): games extend the abstract class `MiniGame`; one instance per run; `SceneTree.paused` freezes the game and only `GameSession` sets it
- ADR-0006 (Accepted): `GameList` names one definition file per game; broken entries are excluded one by one
- ADR-0007 (Accepted): threaded loading by `GameLoader`; cancelling drops the result; games may `preload` only scripts
- ADR-0008 (Accepted): three JSON files, verified after writing and replaced by rename with one backup ([persistence](../services/persistence.md))
- ADR-0009 (Accepted): one ad position, after a run ends and before its result; `AdsService` with a replaceable provider and a mock ([advertising](../services/advertising.md)). It replaced the ad after *Play again* or *Library*
- ADR-0010 (Accepted): 60 fixed ticks per second and integer rules in every game; no engine physics; one seed per run ([common rules](../games/common-rules.md))
- ADR-0011 (Accepted, first-run checks pending): GUT 9.7.1 with hand-written fakes; the test runner is `ALWAYS`; a separate test app for the phone ([testing strategy](../testing/strategy.md))
- ADR-0012 (Accepted, export confirmed, presets pending): presets `dev`, `device_tests`, `release_check`, `closed_test`, `store`; generated Gradle project; the permissions of the artifact must equal a list ([configuration](../android/configuration.md), [permissions](../android/permissions.md)). No audio focus in the MVP
- ADR-0013 (Accepted, speed on the device pending): Compatibility renderer; scanlines and edge shading in one static overlay for the whole app; no glow, colour distortion, curvature or flicker ([screen effects](../design/visual-system.md#screen-effects))
- ADR-0014 (Accepted): touches through the engine's interface, no input manager; each game uses one `GameTouch`, which gives encoded actions per tick ([input](../architecture/contracts.md#input))
- [Interactions](../design/interactions.md): tap on release, swipe 48 u, scroll 24 u; motion only on arrival, 120 ms, never blocking input; nine console sound cues; limits for flashes in games
- [Audio](../services/audio.md): three buses; music only in the library and while playing; a game's cue finds its file by name; the app mutes itself during a call by asking for Android's audio mode; **provisional**: sounds generated from recipes (Q-012)
- [Overview](../architecture/overview.md): the whole system on one page; components in eight layers, each naming only lower ones ([dependencies](../architecture/component-responsibilities.md#dependencies))
- [Memory Grid](../games/memory-grid.md): boards from 3 × 4 to 5 × 6 cards, a number of tries for each board, no time limit and no points for speed, 24 symbols in 12 families
- [Pixel Runner](../games/pixel-runner.md): one press to jump, a second to drop; three lives; sections measured in steps, each proved passable from every state of the runner. A change of its values needs that check again (PR-11)
- [Number Merge](../games/number-merge.md): 5 × 5 cells; a pressed number pulls in the equal ones it sees in straight lines and grows by one for each; 7 leaves the board; new numbers are announced one move ahead; over only when the board is full without a pair
- [Neon Dodge](../games/neon-dodge.md): relative drag; shards cross in lanes after a warning of at least 700 ms; an invisible guide keeps a way free, and the discs mark it
- [Reflex Grid](../games/reflex-grid.md): 4 × 6 cells, three lives, decoys, score from reaction and streak
- [Diagnostics](../services/diagnostics.md): local counters only, one write at the end of a run, no analytics SDK and no screen; local data cannot measure retention
- [Privacy](../product/privacy-and-compliance.md): no age question; **provisional**: non-personalized ads for everyone (`TEEN`), no age signal SDK, first release without Brazil and the United States (owner); there is no budget for a lawyer
- [Visual system](../design/visual-system.md): colour tokens, one font (Share Tech Mono), square flat shapes, an effect budget, and the effects that respect it
- [Data models](../architecture/data-models.md): typed objects between components, one owner for each piece of state, one `GameError` type
- [Game lifecycle](../architecture/game-lifecycle.md): `App` reacts only to `FOCUS_OUT`, `FOCUS_IN` and Back; Back in the library moves the app to the background; one recorder per error category; leak check with pass criteria
- [Project structure](../architecture/project-structure.md): folders by feature with a table of allowed dependencies; one text file for all languages. **The MVP is in Spanish only**, ready for more, with no text in code ([languages](../architecture/project-structure.md#languages))
- [Test cases](../testing/test-cases.md) and [acceptance matrix](../testing/acceptance-matrix.md): 303 test IDs; each of the 82 requirements has at least one; six have only manual tests
- [Workflow](../development/workflow.md): one permanent branch, pull requests with squash, all checks as scripts in `ci/` that GitHub Actions only calls; no secret and no `store` build on GitHub; engine warnings are errors; gdtoolkit 4.8.0
- [Release process](../android/release-process.md): Google holds the app signing key, the owner alone the upload key; one upload = one commit, name, code and tag; the closed test uses a bundle with test ads; one check on an Android 7 emulator (DV-24)
- [Store and names](../product/store-and-ip.md): Spanish listing texts, image sizes, bitmap of the mark, one line in `source_assets/register.csv` for each asset (TC-CHK-20), credits built from `credits.txt` and the engine; the highest ad rating is `G`. The [privacy policy](../product/privacy-policy-es.md) is a draft with empty fields
- `App` never calls `SceneTree.quit`; on a computer Back in the library does nothing
- Back resumes a paused game; the consent form opens only over the library ([user flows](../product/user-flows.md))
- Layout: 720 × 1280 reference with `canvas_items` and `expand`; every game uses a fixed 672 × 960 playfield ([screens](../design/screens.md))
- Requirements baseline: 82 requirements, 39 critical, in [requirements.md](../product/requirements.md)

## Main risks

Consolidated with likelihood, impact and checks in [assumptions and risks](assumptions-and-risks.md). Review finding R-10 (a run without a press kept the screen on) was approved by the owner on 2026-12-26 and corrected: idle pause after 120 s.

- **Laws on minors in apps** (Brazil's Law 15.211/2025, Texas, California from January 2027) may demand a local representative or the use of age signals. Legal questions LQ-1 to LQ-6 are open.
- Plugin 5.1.0 does not expose the age treatment `TEEN`; it is set directly in the SDK by class names that an update may change. If neither it nor the stricter older tag can be confirmed, no ad is requested.
- Non-personalized ads probably earn less; the amount is unknown.
- Ad frequency (3 runs first, 2 after, 180 s) is a hypothesis. A test ad opened in about 0.1 s and took the foreground; slow networks are untested.
- Equal results of the integer rules on Linux and Android are expected but not observed (DV-01 of the testing strategy).
- The ad plugin works on Godot 4.7.2 with test ads on one phone, in debug builds. It has no `can_request_ads`, and part of its privacy interface is undocumented.
- Google ends support for its legacy Android ad SDK in June 2027; this rules out plugins that still use it.
- File handling on Android was read from source; only the replacement by rename was observed (#3).
- Godot 4.7.2 has no screen reader support on Android; accepted by the owner for the MVP (Q-008).
- Back on Android 16: Godot 4.7.2 uses the AndroidX callback, which stays supported when targeting API 36. The device check is pending (DV-06, DV-07), together with `moveTaskToBack` called from the engine; #3 did not try them.
- Changing Android's font size while the app lives may recreate the activity; accepted results are defined and DV-20 checks them.
- `ACCESS_NETWORK_STATE` must stay: without it the app crashes from the second start on. `WAKE_LOCK` is removed; a rare need of it by a library would show as a crash (DV-19).
- Google Play refuses updates without 16 KB page support from 1 February 2027; the files passed in #3 and are checked at every release; no phone with 16 KB pages is available.
- A scene with a missing asset loads without an error in an exported package, so only an automated test can catch it.
- Threaded loading was tried on Linux only; Android behaviour and times are unmeasured (DV-02, DV-03).
- The export preset must include all resources, because scenes are named by path (set in the [presets](../android/configuration.md#common-values)).
- GUT 9.7.1 ran simple tests on 4.7.2; checks FW-01 to FW-09 come first in development.
- No workflow on GitHub has been tried; times and use of minutes are estimates.
- Android 7 (API 24) cannot be tested on the available phone; whether an emulator draws the app is untried (DV-24).
- One new game instance per run costs an instantiation at *Play again*; target 50 ms or less, unmeasured (DV-03).
- Muting during a call banner relies on `AudioManager.getMode()`, which works while ringing; during a conversation it is unproved (DV-09). Nobody has heard the sounds (DV-22).
- The numbers of all five games come from simulations with invented players. Very good players may have runs of 10 minutes or more in Number Merge and Neon Dodge. A run of Memory Grid or Number Merge without a press has no end of its own; the idle pause stops it after 120 s.
- Neon Dodge: late in a run, a player far from the discs can be caught without a way out (5 to 8 % of random places in the model). Four of the five game names are already used on Google Play; *Pixel Runner* also in the same genre (Q-013).
- The only test device is a Galaxy S21 FE, so low-end performance stays unvalidated.
- A new personal Google Play account adds at least 14 days of closed testing with 12 testers before production; about 3 to 4 weeks in total.
- AdMob limits ads until the app is public, reviewed and verified with `app-ads.txt` in the root of the developer's site.

- Speed and look of the screen effects were never seen on a phone; DV-04 and DV-21 decide, with four fallback steps. The Compatibility renderer has no Swappy frame pacing.
- Touch behaviour was observed on Linux with simulated touches only.

## Owner input

Q-001 to Q-008 and Q-010 were answered on 2026-12-22. **Open:** Q-009 (non-personalized ads), Q-011 (responsible person, contact and address of the privacy policy), Q-012 (who makes music and sounds), Q-013 (whether four games keep their names), Q-014 (personal or organization account in Google Play), Q-015 (declaring store images as AI-generated). The owner also has to make the [name checks](../product/store-and-ip.md#checks-by-the-owner) for "Faxavi" before the app is created in the Play Console. Provisional values are in [unresolved questions](unresolved-questions.md); nothing waits for them.
