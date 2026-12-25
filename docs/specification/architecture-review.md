# Independent architecture review

- **Issue:** #40
- **Date:** 2026-12-25, after the device experiment of #3 was applied
- **Inputs:** every document linked from the [index](../README.md), the 14 ADRs, the [traceability matrix](traceability-matrix.md) and the [compatibility experiment](../android/compatibility-experiment.md)
- **Residual items:** [assumptions and risks](assumptions-and-risks.md)

The reviewer's question was not "does every document exist" but "would a coding agent build one coherent, small app from these documents without inventing behaviour, and would it work on Android". Each item of section 12 of the [charter](agent-charter.md) has a finding or the evidence that the problem is absent.

**Severity.** *Critical*: the app cannot be built or would break a requirement as specified. *High*: a likely defect or a contradiction between documents. *Medium*: a real weakness with a defined check or fallback. *Low*: a cost or a simplification that is accepted.

## Result

**No critical or high finding is open.** Four medium and four low findings remain. Each has a correction that is applied in this review, assigned to a named device or development check, or, for R-10, proposed to the owner because it changes a documented decision. The design is one engineering system: the layers have no cycle, each decision has one owner, and every requirement reaches a test (traceability matrix).

| Severity | Found | Corrected | Assigned to a check | Proposed to the owner | Accepted |
| --- | --- | --- | --- | --- | --- |
| Critical | 0 | | | | |
| High | 2 | 2, by the #3 changes of 2026-12-25 (R-01, R-02) | | | |
| Medium | 4 | 1 in this review (R-05) | 2 (R-03, R-04) | 1 (R-10) | |
| Low | 4 | | | | 4 (R-06 to R-09) |

## Checks against section 12

| Item of the charter | Result | Evidence |
| --- | --- | --- |
| Overengineering | R-06, R-07, R-08 (low) | Eight services, nine session states, five presets: each has one stated reason in its document. Nothing exists for a future game or a backend |
| Unnecessary Autoloads | **Absent** | No application Autoload ([ADR-0003](../adr/ADR-0003-autoload-strategy.md)); an automated check refuses one ([overview](../architecture/overview.md#validation)). The experiment found that importing the plugin adds none |
| God objects | R-06 (low) | `GameSession` is the largest component; its decisions are listed in [component responsibilities](../architecture/component-responsibilities.md#components-below-app) and its ad and screen decisions are pure static functions |
| Tight coupling | **Absent** | Eight layers, each naming only lower ones; folder dependencies are checked by a script ([project structure](../architecture/project-structure.md#responsibilities-and-allowed-dependencies)). Games see only `GameContext`, `GameTouch` and `GameResult` ([what a game may use](../architecture/contracts.md#what-a-game-may-use)) |
| Circular dependencies | **Absent** | [Layer table](../architecture/component-responsibilities.md#dependencies) and the three signal chains with the reason each ends |
| Unclear scene ownership | **Absent** | The creator of a scene is its only owner ([ADR-0004](../adr/ADR-0004-scene-architecture.md), [ownership](../architecture/scene-architecture.md#ownership)); `change_scene_to_*` is not used |
| Memory leaks | R-04 (medium); battery: R-10 (medium) | A [leak check](../architecture/game-lifecycle.md#leak-check) with pass values covers every exit of a session; it has only run in design |
| Resource lifecycle | **Absent** | [Cleanup](../architecture/game-lifecycle.md#cleanup) and [release](../architecture/game-loading.md#release): one instance per run, the scene is uncached when the session closes, `release_ad` after each ad |
| Race conditions and asynchronous loading | R-09 (low) | Every event has an outcome in every session state ([state table](../architecture/game-lifecycle.md#state-and-event-table)); a cancelled load drops its result ([ADR-0007](../adr/ADR-0007-game-loading.md)); `latch` defers the end by one call; an ad that opens late is covered |
| Unnecessary abstractions | **Absent** | `AdProvider` has two implementations because tests need the mock and FR-ADS-007 needs builds without live ads. No input manager ([ADR-0014](../adr/ADR-0014-input-handling.md)), no event bus, no service locator |
| Inconsistent game contracts | **Absent** | All five games have the same *Contract* section; cues, keys and limits were compared by a script in #25; CT-01 to CT-20 run for each game |
| Unnecessary plugins | **Absent** | One runtime plugin (ads). GUT is excluded from every export by filter A ([configuration](../android/configuration.md#environments)); gdtoolkit is a tool outside the project |
| Unsupported SDK assumptions | R-01, R-02 (corrected); R-03, R-05 (medium) | Every Android claim is either *observed* on the reference phone or names its device check |
| Excessive complexity for five games | R-07, R-08 (low) | See *Size* below |

## Findings

| ID | Severity | Problem | Impact | Correction | State |
| --- | --- | --- | --- | --- | --- |
| R-01 | High | The specification removed `ACCESS_NETWORK_STATE` as optional. The experiment showed a crash without it from the second start | The store build would crash for most users | Moved to *allowed and required* in [permissions](../android/permissions.md#allowed); a removal test now needs several starts | **Corrected** in #3 (commit `b271d63`) |
| R-02 | High | The request configuration (`TEEN`, rating `G`) was to be set before `initialize`. The plugin's `initialize` replaces it without an error | Ads would be requested with the default treatment, against FR-PRIV-003 | Set after the initialization callback, read back, stricter fallback, no ad if neither is confirmed ([applying the request configuration](../services/advertising.md#applying-the-request-configuration)) | **Corrected** in #3 (commit `b271d63`) |
| R-03 | Medium | `TEEN` is reached through `JavaClassWrapper` by class names of the SDK, not through the plugin | An SDK or plugin update can silently break it | Read-back after every start; fallback to the older tag; no ad if neither is confirmed. DV-16 is repeated at each update of the plugin | Assigned: DV-16 |
| R-04 | Medium | The leak check, threaded loading and the time of *Play again* were never measured on Android | A leak or a slow load would show only on the phone | DV-02, DV-03 and the leak check on the reference phone with a debug APK, once per release | Assigned: DV-02, DV-03 |
| R-05 | Medium | The permission removals were tried with ads and the consent update, but [permissions](../android/permissions.md#removed) said that the form was not opened in that variant | A removed permission could break the consent form only | Every preset carries the removals, so DV-16 opens the form and the privacy options in such a build, and DV-19 reads the crash log afterwards. Stated in permissions | **Corrected** in this review |
| R-06 | Low | `GameSession` owns states, pause, screen keep-on, record timing and ad timing | The largest script; changes concentrate there | Accepted: one owner per open game is the point of ADR-0004. Its pure parts (`keeps_screen_on`, `AdPolicy`) are tested alone; it knows no game rule and no ad rule | Accepted |
| R-07 | Low | 302 test IDs and 82 requirements for five small games | Writing the tests costs time | Accepted: most are one-line scene or unit checks, and they replace decisions that a coding agent would otherwise invent. The [regression set](../testing/test-cases.md#regression-set) limits what runs before each release | Accepted |
| R-08 | Low | Five export presets | More configuration to keep in step | Accepted: each differs in one property that matters (ID, signature, ad unit, format); `release_check` exists so that testers never see live ads ([environments](../android/configuration.md#environments)) | Accepted |
| R-10 | Medium | A run of Memory Grid or Number Merge without a press never ends, and the screen stays on while the session is in PLAYING. Both game documents accepted this for the MVP | A phone left on the table in one of these games keeps its screen on until the battery is empty | **Proposed:** `GameSession` resets an idle counter on every touch it sees in PLAYING and, after 120 s (H) without one, does **freeze** → PAUSED, which releases the screen. It needs one row in the state table, a clause in FR-LIFE-005 and one scene test. Not applied, because it reverses a documented decision | Proposed in the [GATE] issue |
| R-09 | Low | If `ad_closed` is lost after the session left AD by itself, `AdsService` stays in SHOWING | No more ads in that process; never a blocked screen | Accepted as specified: the error is towards fewer ads, and the experiment saw `ad_closed` arrive even when the app was reopened from its icon ([application lifecycle](../services/advertising.md#application-lifecycle)) | Accepted |

R-01 and R-02 were found by the experiment, not by reading. They show why the remaining *expected* Android behaviours are kept as device checks rather than facts: Back on Android 16 and `moveTaskToBack` (DV-06, DV-07), the audio mode during a conversation (DV-09), and the look and speed of the screen effects (DV-04, DV-21).

## Coherence across documents

Checked by script on 2026-12-25:

| Check | Result |
| --- | --- |
| Engine version | `4.7.2` in 142 places; other numbers are history, tools (gdtoolkit 4.8.0) or rejected options |
| Plugin and SDK | Poing Studios 5.1.0 and Next-Gen SDK 1.4.0 wherever a version is pinned; 1.7.0 appears once, as a warning about a later version |
| Android levels | Minimum SDK 24 and target SDK 36 everywhere; the one "minimum SDK 29" belongs to the Vulkan renderer, which ADR-0013 rejected |
| Layout | 720 × 1280 reference and 672 × 960 playfield in every document that names them |
| Ad frequency | 3 runs, then 2, and 180 s exist only in [policy](../services/advertising.md#policy); other documents link to it |
| Languages | Spanish only: no language item in *Settings* with one active language, in requirements, data models and TC-SET-01 |
| Links | Every internal link and anchor in `docs/` resolves (traceability matrix) |
| Stale references | No document still waits for #3 |

## Size

The design is larger than the five games in documents, not in runtime parts. At run time it has one tree, eight services created in code, one session and five games, each split into a view and pure rules. Nothing is built for a backend, accounts, cloud saves, analytics, in-app purchases or a second ad format. The parts that look large are there because the MVP sells ads to a 13+ audience in several countries: consent, the request configuration and the permission list are the minimum that the policies demand, not speculative features.

## What a coding agent must not decide

The review looked for places where an implementer would have to choose. None remains in the architecture. The decisions that remain belong to the owner and have provisional values that the implementation can use: Q-009, Q-011 to Q-015 in [unresolved questions](unresolved-questions.md). Q-011 (responsible person, address and website) blocks only a store release, and the release process refuses a build without it.
