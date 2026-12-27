# Test cases

- **Issue:** #36
- **Depends on:** [testing strategy](strategy.md) for tools, fakes and methods; the documents linked in each section for the behaviour
- **Used by:** [acceptance matrix](acceptance-matrix.md), [workflow](../development/workflow.md) (what runs automatically), [release process](../android/release-process.md) (what runs before a release)

This document turns the *Validation* sections of the specification into numbered cases. If a case and the document that it links disagree, the document is right and the case is corrected. Nothing here has been run.

## How to read a case

**Level:** U = unit, S = scene, C = check of the source files, all automatic; **M-D** = manual on the device; **M-R** = manual review. **Every case marked M is manual; every other case is automatic.**

**Where the cases are**

| IDs | Subject | Level | Defined in |
| --- | --- | --- | --- |
| FW-01 to FW-09 | The test tools themselves | S | [ADR-0011](../adr/ADR-0011-test-framework.md#validation-requirements) |
| CT-01 to CT-20 | Game contract, each for five games | S; CT-16 is U, CT-18 is C | [Contracts](../architecture/contracts.md#contract-tests) |
| RG-01 to RG-15 | Reflex Grid | U; RG-14 and RG-15 are S | [Reflex Grid](../games/reflex-grid.md#test-scenarios) |
| MG-01 to MG-17 | Memory Grid | U; MG-15 to MG-17 are S | [Memory Grid](../games/memory-grid.md#test-scenarios) |
| PR-01 to PR-18 | Pixel Runner | U; PR-15 to PR-17 are S | [Pixel Runner](../games/pixel-runner.md#test-scenarios) |
| NM-01 to NM-17 | Number Merge | U; NM-15 to NM-17 are S | [Number Merge](../games/number-merge.md#test-scenarios) |
| ND-01 to ND-18 | Neon Dodge | U; ND-16 to ND-18 are S | [Neon Dodge](../games/neon-dodge.md#test-scenarios) |
| TC-*area*-*nn* | Console and services | U, S, C | Below |
| DV-01 to DV-24 | Device | **M-D** | [Below](#device) |
| RV-01 to RV-20 | Review | **M-R** | [Below](#review) |

For FW the precondition is a project that contains only GUT 9.7.1, with the setup of the strategy; *Check* is the action and *Pass* the expected result.

**Common preconditions**

- **S:** `App` starts with [supplied services](../architecture/component-responsibilities.md#services-supplied-by-a-test): real ones on a new directory, `MockAdProvider`, `FakeClock` and `FakeSeedSource`, unless the case names a fake. "Fake game" is the one in `tests/fakes/fake_game/`. Every case also requires that no unexpected engine error appears.
- **Times** are counted in frames at 60 per second, with a tolerance of 1 frame.
- **"Each …"** means one execution for each value, reported separately.
- **An ad is allowed** means: permission given, ad loaded, enough finished runs and enough time on `FakeClock`, so that the next finished run gets `ALLOW`.
- An assertion or error that a case provokes on purpose is expected by the test.

IDs are permanent, as for requirements. New cases take the next number.

## Navigation

[Scene architecture](../architecture/scene-architecture.md#navigation-transitions), [Back](../architecture/game-lifecycle.md#back), [game loading](../architecture/game-loading.md)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-NAV-01 | S | Services faked, definitions from `GameList` | `App` enters the tree; wait until the library accepts input | One `LibraryScreen` as base, no cover, no modal, tree not paused |
| TC-NAV-02 | S | Each row N2 to N18: the state of its column *State* | Cause its event | Its *Effect* and *New state*; the stated number of nodes in base, covers and modal; one frame later no orphan node |
| TC-NAV-03 | S | Fake game in each of *Ready*, *Playing*, *Countdown*, *Paused*, *Result* after its guard | Tap *Library*, or *Pause* and then *Exit to library* | The library accepts input after at most 2 taps |
| TC-NAV-04 | S | Each row of the *Back* table that the app handles | Send the Back notification to `App` once | Its reaction, and the state given in the [user flows](../product/user-flows.md#android-back) |
| TC-NAV-05 | S | Fake game in *Playing*, score 10; snapshot taken | Back; wait 120 frames | *Paused*; snapshot equal; score 10 on the pause screen; the game was not freed |
| TC-NAV-06 | S | *Playing* | Back twice in one frame | *Paused*: the second one is dropped |
| TC-NAV-07 | S | Library | Ten taps in one frame, on one entry; in a second run, on different entries | One `GameSession` and one `MiniGame`, those of the first tap |
| TC-NAV-08 | S | *Loading* | Back before the scene arrives; wait until the loader has nothing pending, then 120 frames | Library accepts input; no session, no signal; the scene is not cached |
| TC-NAV-09 | S | `GameLoader` alone | Start A, cancel, start B; in a second run start A, cancel, start A | Only B is delivered; A is delivered once and its status is *invalid* afterwards |
| TC-NAV-10 | S | `GameLoader` alone | Load a valid scene, a missing file, and a definition as if it were a scene | `loaded` once; `failed` once with `load_failed` for the other two; never inside `start` |
| TC-NAV-11 | S | *Paused*, score 10 | Open *Settings*, open *Credits*, close both | The pause screen again, tree paused all the time, same instance, score and snapshot |
| TC-NAV-12 | S | Library visible | Back; then tap an entry | No dialog, no ad request; `Shell.leave_requested` once; the entry opens its game |

## Library

[Screens](../design/screens.md#sc-02-library), [game registration](../architecture/game-loading.md#registration)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-LIB-01 | U | The real `GameList` | Load the definitions | Five valid ones: Reflex Grid, Memory Grid, Pixel Runner, Number Merge, Neon Dodge, in this order; `rejected()` is empty |
| TC-LIB-02 | S | The real list; `reflex_grid` has the record 4,120 | Open the library | Five entries in list order, each with title, icon, genre and record; 4120 for the first, `UI_NO_RECORD_YET` and no 0 for the others |
| TC-LIB-03 | S | Library, first frame that accepts input | Tap an entry; in *Ready* tap *Play* | *Playing* after these 2 taps |
| TC-LIB-04 | S | A list longer than the screen; the last game was played | Return to the library | Its entry has the marker and the outline and lies completely in the visible part of the list |
| TC-LIB-05 | U | Lists with one missing file, null icon, duplicated ID, missing scene, and each other invalid field | `load_definitions` | The other entries remain, in order; one rejection for each fault |
| TC-LIB-06 | S | A list with one broken entry | Start | The other entries open their games; no message; `registry_entry` recorded once |
| TC-LIB-07 | S | An empty list | Start; open and close *Settings*; Back | TX-02 in place of the list; *Settings* works; `leave_requested` |
| TC-LIB-08 | S | Library visible, no game opened yet | Ask `ResourceLoader.has_cached` for each `scene_path` | False for all |

## Game session

[Game lifecycle](../architecture/game-lifecycle.md). The game is the fake game unless stated.

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-SES-01 | S | Library, with and without a record | Open the game; wait 120 frames | Goal, controls and the record or "no record" are shown; tree paused; snapshot unchanged; `start` was not called |
| TC-SES-02 | S | Each cell of the [state table](../architecture/game-lifecycle.md#state-and-event-table) except *n/a*: the session is in the state of the column; `FakeAdsService` | Cause the event of the row | The action and next state of the cell. *ignore*: nothing changes. *illegal*: nothing changes and `illegal_event` is recorded |
| TC-SES-03 | S | *Playing*, score 10 | Tap the pause control; wait 120 frames | *Paused*; `on_pause` once; snapshot, status and score unchanged |
| TC-SES-04 | S | *Paused*, score 10, record 5 | Each of *Resume*, *Restart*, *Settings*, *Exit to library* | TX-03 is visible before. *Countdown*; *Playing* with a new instance and score 0; *Settings* over *Paused*; library. No dialog, and the record stays 5 |
| TC-SES-05 | S | *Paused*, for each of the five real games | *Resume*; tap the playfield meanwhile | "2" for 60 frames, then "1" for 60; the snapshot stays equal until then; `on_resume` once; the taps have no effect |
| TC-SES-06 | S | *Countdown*, 60 frames after its start | Each of pause control, Back, loss of the foreground; then *Resume* | *Paused*, without a second `on_pause`; the new countdown begins at 2 |
| TC-SES-07 | S | *Playing*, record 10, no ad allowed | `finished` with 12; in a second run with 10 | *Result* in the frame of **conclude**: score, record 12 with the new-best mark; record 10 without it; *Play again* and *Library* present |
| TC-SES-08 | S | *Playing* | `finished`, then in the same frame `failed`, `finished` again and Back | One *Result* and one call of `Records.submit`; no error message |
| TC-SES-09 | S | *Playing*, record 5 | `finished` with each of: null, −1, 10,000,000, four details, a null detail, a detail with empty label, a detail with empty value | Library with ES-05; `invalid_result` recorded once; record 5 |
| TC-SES-10 | S | *Result*, frame 0; an ad is allowed | Tap *Play again* and send Back during the first 29 frames; tap *Play again* once after frame 31 | Nothing; then *Playing* at once: new instance, new seed, score 0, no *Ready*, no countdown, no call of `show_ad` |
| TC-SES-11 | S | A game that emits `failed` in `setup`, *Ready*, *Playing*, *Countdown*, *Paused*, and in `setup` of the next run | Reach that point; then OK; open another game | ES-04 if no run had begun, otherwise ES-05; one error recorded, during a run with the seed in its message; record unchanged; the other game works |
| TC-SES-12 | S | A definition whose scene file is damaged; one whose root is not a `MiniGame` | Open it; OK; open another game | Library with ES-04; `load_failed` or `contract` recorded once; the other game works |
| TC-SES-13 | S | A fake game with an `Area2D` | It emits `finished` inside `area_entered` | *Result*; no engine error |
| TC-SES-14 | S | A session that closes in each possible way | Read `SceneTree.paused` in the library | False |
| TC-SES-15 | S | Debug build, each real game | [Leak check](../architecture/game-lifecycle.md#leak-check): 20 cycles | All its limits |
| TC-SES-16 | S | Debug build, fake game | Leak check for each of the *other exits* | All its limits |
| TC-SES-17 | U | None | `GameSession.keeps_screen_on` with each state | True only for `PLAYING` and `COUNTDOWN` |
| TC-SES-18 | S | Fake game in PLAYING | 7199 physics ticks without input; then one more. Repeat with a screen touch at tick 7000 | PLAYING after 7199 and PAUSED after 7200, with `keeps_screen_on` false; with the touch, still PLAYING at tick 7200 and PAUSED at tick 14200. The fake game received the touch |

## Records

[Data models](../architecture/data-models.md#records)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-REC-01 | U | No record; then a record of 10 | Submit 0; 1. Then 9; 10; 11 | New only for 1 and for 11; after 0 there is still no record |
| TC-REC-02 | U | A record of 11 was submitted | Create a new `LocalStore` and `Records` on the same directory | `best` is 11 |
| TC-REC-03 | S | Record 5, a run with score 50; copy of `records.json` | Each of restart, exit, failure, and removal of `App` from the tree during the run | `submit` was never called; the file is identical |
| TC-REC-04 | S | An ad is allowed, record 5 | Finish with 12; read the file when "Game over" appears | It contains 12 |
| TC-REC-05 | S | Records, diagnostics and changed settings, each with `.bak` and `.tmp` | *Settings*, *Erase records*, confirm; then start again on the same directory | One dialog; no file of `records` and `diagnostics` is left; every entry shows "no record"; settings unchanged |
| TC-REC-06 | S | As TC-REC-05 | *Cancel*; in a second run Back | All files identical |
| TC-REC-07 | U | A file with a valid entry, a text, −1, 6.5, 10,000,000 and a valid entry of an unknown game | Load; submit a new record; load again | The invalid ones are dropped, the two valid ones remain |
| TC-REC-08 | S | `FakeLocalStore` that cannot erase | Confirm the erasure | Entries show "no record"; TX-09 |

## Storage

[Persistence](../services/persistence.md). Files are prepared by hand in a new directory.

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-STO-01 | U | Each row of the [reading table](../services/persistence.md#reading), for each document | `read_document` | Data, report and `is_at_risk` of the row |
| TC-STO-02 | U | The files as they are after each step of [writing](../services/persistence.md#writing), whole and half written | A new `LocalStore` reads | The old or the new data, never the defaults |
| TC-STO-03 | U | Damaged main file, good backup | Read, write once, damage the main file, read | The data of the first backup: it was not replaced by the damaged file |
| TC-STO-04 | U | A document cut at every length from 0 to its size minus 1 | Read | Never accepted |
| TC-STO-05 | U | A directory that does not exist | Two writes of `settings` | Both false; `failed` once with `storage_write`; `Settings` keeps the values in memory |
| TC-STO-06 | U | Version 2 of `records` | Read, submit a record, erase, submit again | Files identical until the erasure; afterwards writing works |
| TC-STO-07 | U | The values 6, 6.0, 6.5, infinity, "6", null | `is_integer` | True for the first two only |
| TC-STO-08 | U | A valid JSON file of 65,537 bytes; one of 65,536 | Read | Damaged; accepted |
| TC-STO-09 | U | A `diagnostics` document that cannot be written | Record an error | The call returns; at most one report; no notice becomes pending |
| TC-STO-10 | U | One sample file of every earlier version, once there is one | Load | The values stated for the migration |

## Settings

[Settings](../architecture/data-models.md#settings), [SC-09](../design/screens.md#sc-09-settings)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-SET-01 | S | One active language; the mock answers *privacy entry* true, then false | Open *Settings* from the library | Music, effects, screen effects, privacy options, policy, credits, erase; no language. In the second run without privacy options |
| TC-SET-02 | S | Real services | Change each setting by one step; then start again on the same directory | The bus or the effect layer has the new value in the same frame; no save button; the value is in force after the start |
| TC-SET-03 | U | A document in which one field at a time has a wrong type, is out of range or is missing | Load | Only that field takes its default; nothing is written |
| TC-SET-04 | U | Loaded settings | Assign the same value; assign an invalid value | No write and no signal; the second also gives an assertion |
| TC-SET-05 | S | The real `credits.txt`, plugin list and register | Open *Credits*; count the sections added in each frame; wait for the last; open again and close after 2 frames | At most one new section in each frame; app title, version and publisher first; the text contains every `notice` of the register, every name of `addons/VERSIONS.md` that is in the package, `Engine.get_license_text()` and every name of `Engine.get_copyright_info()`; closing early gives no error |

## Audio

[Audio](../services/audio.md)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-AUD-01 | U | `AudioService` with real `Settings` on a fake store | Set each level 0 to 10 of music, then of effects | 0 mutes the bus; the others give `(level / 10)²`; the other bus does not change |
| TC-AUD-02 | S | Scripted session through every row of *Which music plays when* | Follow it | The track of each row; after a pause the game track is not earlier than before, after *Restart* it is at 0 |
| TC-AUD-03 | S | A game with 7 cues is open | 8 requests of one cue in a frame; later 7 different ones | 1 voice; 6 voices |
| TC-AUD-04 | S | A long cue of the game sounds | Pause; exit; end of the run | No `GameVoice` plays afterwards |
| TC-AUD-05 | S | *Library* and *Playing* | Loss of the foreground; `set_music` and a cue meanwhile; return | `Master` muted and no player active; then the last wanted track and no old cue |
| TC-AUD-06 | S | Fake call source | Call begins, a cue is requested, call ends; also with loss of the foreground before and after it | Muted within 60 frames; no late cue; sound again only when neither applies |
| TC-AUD-07 | S | An ad is open and reports no loss of the foreground | Read all players from the opening to the closing; close it | None active; afterwards the state of *Result* |
| TC-AUD-08 | C | All definitions and the list of console cues | Read the sound files | Each cue has a file within the [limits](../services/audio.md#files); both music files loop |
| TC-AUD-09 | S | `FakeAudioService` | One action for each row of the [console's cues](../design/interactions.md#cues-of-the-console) | Exactly the cue of the row, once |
| TC-AUD-10 | S | *Settings* open, real `AudioService` | Raise the effects level by one step | When `ui_step` is requested, the bus already has the new volume |

## Advertising

[Advertising](../services/advertising.md)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-ADS-01 | U | None | `AdPolicy.decide` with each row of the [decision values](#decision-values), twice | The decision of the row, both times |
| TC-ADS-02 | S | `AdsService` alone with the mock, in each state | Each event of the event table, also those that the state ignores | The effect of the table |
| TC-ADS-03 | U | 1,000 sequences of random events with fixed seeds | Run | No `load_ad` without permission; one `ad_finished` for each true `show_ad`, never inside the call; all distances kept; at least one finished run between two ads |
| TC-ADS-04 | U | Each consent status, with the update succeeding and failing | `begin`; 10 finished runs, 60 s apart | `load_ad` is in `calls` only for `NOT_REQUIRED` and `OBTAINED` |
| TC-ADS-05 | S | Status `UNKNOWN`, update fails | Open, finish and replay a game 10 times, go to *Settings* and back | Everything works; no message; `calls` contains neither `initialize` nor `load_ad` |
| TC-ADS-06 | S | An ad is allowed; each outcome of `show_ad` and `close_ad` in the [mock table](../services/advertising.md#mockadprovider) | Finish a run | Card for 60 frames; then the ad; *Result* with the right score after the closing or at most 60 frames after a request that opened nothing |
| TC-ADS-07 | S | No ad loaded; in further runs each other denial | Finish a run | *Result* in the frame of **conclude**, without the card |
| TC-ADS-08 | S | An ad is allowed at every moment except that no run is finished in this case | Start of the app, *Ready*, *Playing*, *Paused*, *Countdown*, *Settings*, restart, exit, failure, Back in the library, loss and return of the foreground in each state | `run_finished` and `show_ad` are never called |
| TC-ADS-09 | S | *Result* after an ad; then the wait is over again on the clock | *Play again*; in a second run *Library* | No further `show_ad` until another run has finished |
| TC-ADS-10 | S | "Game over" is visible | Lose the foreground; return | *Result*; `show_ad` was not called |
| TC-ADS-11 | S | An ad is open and its closing is never reported | Lose the foreground, return, wait 60 frames | *Result*. No further ad in this process |
| TC-ADS-12 | S | An ad is open, the app has no foreground | The provider reports the closing; return | *Result* is already there |
| TC-ADS-13 | S | `show_ad` gave no answer; *Result* is visible | `ad_opened`, then `ad_closed` arrive | *Result* unchanged; no engine error |
| TC-ADS-14 | U | `load_ad` never answers | 30 finished runs, 10 s apart | A new attempt at most every 60 s, only inside `run_finished` |
| TC-ADS-15 | U | An ad loaded at time 0 | Decide at 54 min 59 s, at 55 min, and with the clock set back by 1 s | Ready; not ready; not ready |
| TC-ADS-16 | S | Status `REQUIRED`; the form is loaded while a game is open | Play, finish, return to the library; close the form without an answer; play and return again | It opens only over the library; it does not open a second time |
| TC-ADS-17 | S | The privacy form succeeds; in a second run it fails | *Settings*, *Privacy options* | The earlier ad is released before the next load; the second run shows ES-09 |
| TC-ADS-18 | U | The four combinations of debug build and `live_ads` | The function that selects the ad unit | The live one only for *not debug* with `live_ads`; if it is empty, no provider is contacted |
| TC-ADS-19 | U, S | Ads permitted, an ad loaded, 180 s passed | Finished runs with a time of play | Three minutes of play in the runs since the last ad, or since the start, count as enough runs: one run of 3 min allows an ad, 2 min 59.999 s does not; the time starts again after an ad. The session passes the PLAYING time of each run |

### Decision values

| Permitted | Finished runs | Ad shown before | ms since | Ready | Decision |
| --- | --- | --- | --- | --- | --- |
| no | 0 | no | 0 | no | `NO_PERMISSION` |
| no | 9 | no | 999,999 | yes | `NO_PERMISSION` |
| yes | 0 | no | 0 | no | `TOO_FEW_RUNS` |
| yes | 2 | no | 180,000 | yes | `TOO_FEW_RUNS` |
| yes | 3 | no | 179,999 | yes | `TOO_SOON` |
| yes | 3 | no | 180,000 | no | `NOT_READY` |
| yes | 3 | no | 180,000 | yes | `ALLOW` |
| yes | 1 | yes | 180,000 | yes | `TOO_FEW_RUNS` |
| yes | 2 | yes | 179,999 | no | `TOO_SOON` |
| yes | 2 | yes | 180,000 | no | `NOT_READY` |
| yes | 2 | yes | 180,000 | yes | `ALLOW` |

## Application lifecycle, errors and diagnostics

[Interruptions](../product/user-flows.md#interruptions), [errors](../architecture/game-lifecycle.md#errors), [diagnostics](../services/diagnostics.md)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-LIF-01 | S | Fake services | Send *focus out* twice, then *focus in* twice, to `App` | One call of each kind to session, audio and diagnostics |
| TC-LIF-02 | S | Each state of the app | *Focus out*, *focus in*, wait 600 frames | The state of the column *On return*. After *Playing* or *Countdown* it is still *Paused* |
| TC-LIF-03 | S | Records and settings on disk; a run was in progress when `App` was freed | Start again on the same directory | Library with records and settings; no message |
| TC-ERR-01 | S | Each condition ES-01 to ES-09 and TX-09 | Cause it | The text of its key and nothing else, except the address in ES-08; nothing for ES-03 and ES-07; at least one button in every dialog; the recorded code of the error table, at most once |
| TC-ERR-02 | S | Storage of `records` fails during *Playing*; in a second run at the start | Finish the run; fail again; open every screen | The app works with values in memory; ES-06 appears once, not before *Result* or the library accepts input |
| TC-DIA-01 | S | New directory | Two finished runs with one *Play again*, one restart, one exit, one failure, one ad; start again | Every counter has the expected value |
| TC-DIA-02 | S | A game that fails before `start` | Open it | No run is counted, one error is |
| TC-DIA-03 | U | Fake clock | 3 s in front, 10 s behind, 2 s in front, save | 5 s |
| TC-DIA-04 | U | None | 1,000 different errors; then one error 1,000 times | 20 entries and a total of 1,000; one more entry and one write |
| TC-DIA-05 | U | 32 games, 32 codes, 20 messages of 200 control characters, all counters at their maximum | Save | Less than 40 KiB |
| TC-DIA-06 | U | Each field with a wrong type | Load | Only that field is lost |
| TC-DIA-07 | U | A run is open | `erase_all`, then finish the run | Files deleted; the next save contains only what followed |

## Languages and texts

[Texts](../architecture/project-structure.md#texts)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-LOC-01 | U | `texts.csv` and all scripts, scenes and definitions | Compare the keys | No duplicate, no empty value in an active language, no key used that is missing; every character exists in the font |
| TC-LOC-02 | S | Active languages `es`; then `es` and the test language | Start with the device languages `es_MX`, `en_US`, that of the test language, and empty | `es` always; in the second run the test language for its own |
| TC-LOC-03 | S | As TC-LOC-02, second run | Open *Settings*; choose each language and *Automatic* | The selector exists only with two languages; all visible texts change at once |
| TC-LOC-04 | S | [Test language](../architecture/project-structure.md#languages) active | Open every screen, dialog and game | Every visible text has the marks, except the listed exceptions |
| TC-LOC-05 | U | Every active language | Measure titles, genres, goals, controls, status and detail labels, dialog messages | At most 13, 16, 90, 90, 12, 22 and 120 characters |

## Input, layout and appearance

[Input](../architecture/contracts.md#validation-of-input), [screens](../design/screens.md#validation), [visual system](../design/visual-system.md)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-INP-01 | U | A new `GameTouch` for each row of the [input table](../architecture/contracts.md#validation-of-input) | The events of *Case* | *Expected* of the row |
| TC-INP-02 | S | A list that scrolls | Press an entry, move 23 u, lift; then with 24 u | The entry acts; the list scrolls and nothing acts |
| TC-INP-03 | S | *Settings*, music level 0 | Ten taps on *next* within 60 frames | Level 10; the look of the button changed at most 3 times |
| TC-LAY-01 | S | Every screen and dialog, at 720 × 1120, 720 × 1280, 720 × 1680 and 960 × 1280 u, in each active language | Compare rectangles and text sizes | Nothing cut, overlapping or outside the safe area; every control can be reached |
| TC-LAY-02 | S | As TC-LAY-01 | Measure controls and texts | Controls at least 112 × 112 u and 16 u apart; no text below 32 u |
| TC-LAY-03 | S | A top margin of 100 u and a bottom margin of 60 u | Compare with zero margins | Controls move, backgrounds do not |
| TC-LAY-04 | U | The four sizes, with and without margins; a safe area of size zero | `column_rect` and the margin function | The values of the [formula](../architecture/scene-architecture.md#safecolumn); zero margins |
| TC-LAY-05 | U | The four sizes | Convert the corners and the centre of the playfield | Always 672 × 960 u inside the game |
| TC-VIS-01 | U | The colours of the theme | Calculate every pair of the [contrast tables](../design/visual-system.md#foregrounds-and-contrast) in the worst case | The values of the tables; text at least 4.5, graphics at least 3 |
| TC-VIS-02 | U | Windows 480, 720, 1080 and 1440 px wide | Calculate `period_px` and `dark_px` | 3 and 1; 4 and 1; 6 and 2; 8 and 2 |
| TC-VIS-03 | S | *Settings* | Choose *Full*, *Reduced*, *Off* | `EffectLayer` visible with the values of its column; the same; not visible |
| TC-VIS-04 | S | *Reduced*, then *Off* | Open every screen; pause and resume; finish with an ad | No tween of the shell exists; countdown, card and guard last as long as with *Full* |

## Common game rules

[Common rules](../games/common-rules.md), [replays](strategy.md#replays)

| ID | Level | Precondition | Action | Expected |
| --- | --- | --- | --- | --- |
| TC-RUL-01 | U | Each game, each entry of its `replays.json` | Run it on the rules | Stored score and hash |
| TC-RUL-02 | S | The same in the scene | Run with 1, 2 and 8 ticks for each frame, and with pauses at 3 places | The same score and hash |
| TC-RUL-03 | S | A running game, without `--fixed-fps` | Block one frame for 500 ms | The next frame runs exactly 8 ticks |
| TC-RUL-04 | U | Each game with a score of 9,999,990 | Earn 50 points or more | 9,999,999; the run continues |
| TC-RUL-05 | U | Each row of each difficulty table | Read it at level 0, one before the limit, at the limit, 1,000 later | The values of the specification |
| TC-RUL-06 | U | None | Convert 0, 1, 16, 17, 500 and 1,000 ms | 0, 1, 1, 2, 30 and 60 ticks |
| TC-RUL-07 | U | `SeedSource` | 1,000 seeds | All from 0 to 4,294,967,295; no two in sequence are equal |

## Source checks

All are level C in `tests/checks/`. The precondition is the complete project, without `addons/` unless stated; the action is the search.

| ID | Action | Expected |
| --- | --- | --- |
| TC-CHK-01 | Search each folder for class names and paths of others | Only the [allowed dependencies](../architecture/project-structure.md#responsibilities-and-allowed-dependencies): no game names a service, a record or an ad |
| TC-CHK-02 | Compare files, folders and classes with the [naming rules](../architecture/project-structure.md#names) | No deviation; ID, folder and scene of each game agree |
| TC-CHK-03 | Read `project.godot` | No Autoload except one the ad plugin may need; the values stated in [configuration](../android/configuration.md#common-values) and [common rules](../games/common-rules.md#pause-slow-frames-and-other-rates) |
| TC-CHK-04 | Search for writes to `paused`, `SceneTree.quit`, `create_timer`, `SceneTree.create_tween`, `queue_free()` on a screen itself, and `await` in `shell.gd` and `game_session.gd` | Only `game_session.gd` writes `paused`; the rest is absent |
| TC-CHK-05 | Search for `AppServices` and for the property `App.services` | Only `App`, `Shell` and `GameSession` name the first outside its own file; only `tests/` sets the second |
| TC-CHK-06 | Search for `load_threaded_`, for `preload` and `load` under `games/`, and read the dependencies of each definition | Only `game_loader.gd`; only `.gd` files; no `.tscn` |
| TC-CHK-07 | Follow the dependencies of each game scene | Every file exists |
| TC-CHK-08 | Search for `ConfigFile`, `str_to_var`, `get_var` and `ResourceLoader` on `user://` | Absent |
| TC-CHK-09 | Search for the names of the ad plugin | Only `services/ads/ad_mob_provider.gd` |
| TC-CHK-10 | Search for the [network classes](../services/diagnostics.md#privacy), and for a public method of `Diagnostics` that returns a stored value | Absent |
| TC-CHK-11 | Search for `AudioServer` and `AudioStreamPlayer` | Only `services/audio/` |
| TC-CHK-12 | Search rules and tuning scripts for the [forbidden types and calls](../games/common-rules.md#validation) | Absent; `randi_range` is the only random call |
| TC-CHK-13 | Search shaders and scenes for `TIME`, `hint_screen_texture`, `SubViewport`, `BackBufferCopy`, and for colour values outside `shared/theme/` | Absent |
| TC-CHK-14 | Search for `_input`, `_unhandled_input`, `_shortcut_input`, `Input` outside `tests/`, `InputMap`, and `focus_mode` other than *None* | Absent, except `_input` in `game_session.gd`, which only reads events for the [idle pause](../architecture/game-lifecycle.md#keeping-the-screen-on) |
| TC-CHK-15 | Read `export_presets.cfg` | The values of both [tables](../android/configuration.md#environments); `live_ads` only in `store`; `version/code` equal in all; `version/name` empty; no password or key path |
| TC-CHK-16 | Read `services/ads/ad_units.gd` | The test unit is Google's; the [consent test values](../services/advertising.md#consent-test-values) are off and empty |
| TC-CHK-17 | Load every script of the project's own folders | No engine error; `can_instantiate()` is true, or `is_abstract()` is. The import does not report such faults ([evidence](../development/workflow.md#evidence)) |
| TC-CHK-18 | Outside GUT, step 1b of the [checks](../development/workflow.md#checks): calculate the hash of each third-party folder in `addons/` | Equal to `addons/VERSIONS.md` |
| TC-CHK-19 | Outside GUT, [step 6 of the checks](../development/workflow.md#checks): list the files of the exported project data | No `tests/`, `addons/gut/`, `addons/app_export/`, `docs/`, `ci/` or `source_assets/`; `shell/credits/credits.txt`; the definition and the scene of every line of `GameList` |
| TC-CHK-20 | Compare `source_assets/register.csv` with every image, font, sound and music file outside `addons/` and `tests/`, except originals in `source_assets/` that are not store graphics | One line for each file and one file for each line; every rule of the [columns](../product/store-and-ip.md#asset-register) holds; `credits.txt` has every `notice` |

## Device

**All are manual (M-D).** Common precondition: the reference device, prepared as in [performance](strategy.md#performance) for DV-03 to DV-05 and DV-21. The build is `release_check`, except `device_tests` for DV-01 to DV-03 `dev` for DV-16 and DV-24, and `store` for DV-23. All show test ads or none.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| DV-01 | Test app | *Tests*: replays | The same score and hash as on Linux |
| DV-02 | Test app | *Tests*: loader cases, contract tests, leak check | All pass |
| DV-03 | Test app | *Timings* | The limits of [timed actions](strategy.md#timed-actions) |
| DV-04 | *Full* effects, each of the five games | Play for 3 minutes and read the [frames](strategy.md#performance), at both settings of *Motion smoothness* | At least 95 % in buckets up to 17 ms |
| DV-05 | App closed | Start it 10 times with the command of the strategy | Median below 2,000 ms, none of 5,000 ms or more |
| DV-06 | Each screen and game state | Back once by gesture, once by button; in play also by a swipe from each side edge | The [outcome of the user flows](../product/user-flows.md#android-back). The number of gestures that Android needs is noted |
| DV-07 | Library | Back; open the app again; tap a game | The home screen without a dialog or ad; the same library, not a cold start; the game opens |
| DV-08 | *Playing*, then *Countdown* | Home; screen lock; full-screen call. Return after each | Silent at once; *Paused* on return, and still after 10 s |
| DV-09 | *Playing*, then *Library*, with sound | A call as a banner: let it ring, answer, end it. Repeat, and return to the app during the call. In play also open the notification shade | While it rings: silent within 1 s, and the game is not paused. If the call screen covers the app after answering: *Paused* on return. In the app during the call: silent. Sound after the end |
| DV-10 | Each screen | One minute in another app; return | The same screen, or *Paused* after play |
| DV-11 | A new record in *Result*; in a second run, a run in progress | End the process from Android's app settings; start | Library with the new record and the settings; no message |
| DV-12 | App just installed, no consent form due | Start | The library without permission dialog, account or tutorial |
| DV-13 | Screen timeout of 15 s | Leave each screen untouched for 30 s | The screen stays on in *Playing* and *Countdown* only |
| DV-14 | App just installed, airplane mode | A session with every game, *Settings* and erasing records | No blocked step and no network message; only the policy page and *Privacy options* have no content |
| DV-15 | An ad is due | Finish a run; in the ad press Back, press Home and return, close it. Then end and start the app three times, each time until an ad has loaded | The ad follows the card; no sound of the app until it is closed; then *Result* with the right score. If the ad is gone after the return, *Result* follows at once. No crash in any start |
| DV-16 | [Consent test values](../services/advertising.md#consent-test-values) for EEA, then outside; storage cleared before each | Start; answer the form with yes, with no, and close it; open *Privacy options* | The form only over the library, and only for EEA; the app works in every case; *Privacy options* opens the form again; no ad request before an answer; the log shows the [request configuration](../services/advertising.md#applying-the-request-configuration) read back from the SDK, with `TEEN` and `G`, before the first ad request |
| DV-17 | Browser present; then disabled | *Settings*, *Privacy policy* | The page opens; then the address is shown as text |
| DV-18 | Gesture and three-button navigation | Look at each screen, also after an ad | Nothing under the cutout, a bar or a rounded corner; the bars are hidden again |
| DV-19 | All DV cases were done | `adb logcat -b crash -d` | No crash of the app, and no "not responding" window was seen |
| DV-20 | *Library*, *Paused*, and *Playing* where the quick settings allow it | Change font size, display size, dark mode and language of Android; return | The same screen or a normal start at the library; records intact |
| DV-21 | The game with the lowest share in DV-04, effects *Off* | Repeat DV-04 | The share with *Full* is at most 2 percentage points lower (H); otherwise the [fallback steps](../design/visual-system.md#performance-budget-and-fallback) |
| DV-22 | A quiet room, levels 1, 6 and 10 | Hear every cue and both tracks; tap quickly in Reflex Grid | No distortion, click or gap in the loop; the delay after a touch does not disturb |
| DV-23 | `store` from the internal track of Google Play; the phone is [registered in AdMob](../android/release-process.md#accounts-once) as a test device for at least 24 hours | Finish runs until an ad is due | An ad marked as a test, requested from the **live** unit (AdMob's ad inspector or the log shows it). If the ad carries no test mark, close it without a tap and stop |
| DV-24 | An [emulator with Android 7.0](../android/release-process.md#android-7) (API 24) with Google services, cold start | Install, start, play each game for one minute, change a setting, press Back in each screen, end the process and start again; read the crash log | No crash; everything drawn; record and setting kept. Ads may be missing. Speed is not judged |

## Review

**All are manual (M-R)**, by a person or by Claude, except that RV-07 needs a person who does not know the project. *Artifact* means the signed package that will be uploaded; cases that read it are repeated for each release.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| RV-01 | Artifact | Read the manifest as in [configuration](../android/configuration.md#validation) | Minimum 24, target 36, game, portrait, no backup, right application ID, not debuggable |
| RV-02 | Artifact | List its permissions | Exactly the [allowed](../android/permissions.md#allowed) ones |
| RV-03 | Artifact | List its files | No `tests/`, `addons/gut/` or `addons/app_export/`; all five definitions |
| RV-04 | Artifact | Read the size of the download | 80 MB or less (H), always below 200 MB |
| RV-05 | A computer with a display, real or virtual | Draw the [effect card](../design/visual-system.md#measuring-the-budget) at four sizes and both levels | Its limits |
| RV-06 | Pictures of every screen and of each game at its highest difficulty, in colour and in grey, with *Full* | Measure the contrast of controls, targets, dangers and player; tell the categories apart in the grey ones | At least 3:1; every category is recognized without colour |
| RV-07 | All images, fonts, sounds and texts | Complete the [originality checklist](../design/visual-system.md#originality-checklist) and compare with the [asset register](../product/store-and-ip.md#asset-register); include the store graphics | Every answer is yes; every asset has a line with source and licence |
| RV-08 | A recording of each game at its highest difficulty and of all transitions, with each effects level | Examine it frame by frame at the places named in *Flashing* of each specification | No place flashes more than 3 times in a second, or its area is within the limit stated there |
| RV-09 | Specifications and app | Perform every action with one finger | None needs a second finger, a tilt or a long press |
| RV-10 | The cues of the console and of the five games | Play without sound | Each cue has its visible partner at the same moment |
| RV-11 | The five games | Compare every touch area with 48 dp on the narrowest phone | At least 48 dp, or the specification of the game gives the reason |
| RV-12 | A trial game made with [adding a game](../architecture/project-structure.md#adding-a-game) | Read the list of changed files | Only those of steps 2 to 6; all automatic tests pass, and TC-LIB-02 shows six entries |
| RV-13 | The provider selection in `App`, `ad_units.gd` and the presets | Read them | No debug, test, `release_check` or `closed_test` build can use the live unit |
| RV-14 | `AdMobProvider` | Read the order of its calls | The [request configuration](../product/privacy-and-compliance.md#request-configuration) is set before the first `load_ad`; if it cannot be set, no ad is loaded |
| RV-15 | The three documents after a full session | Compare each field with the [data inventory](../product/privacy-and-compliance.md#data-inventory) | No other field and no other file, besides those of the engine |
| RV-16 | All messages and game texts in each active language | A native speaker reads them on the device | Correct and short; goal and controls together at most 2 sentences; errors contain no path, code or internal name |
| RV-17 | `MiniGame`, `GameContext` and their signals | Read the contract | No access to records, ads or a service |
| RV-18 | App published for 28 days | Read Android vitals | Below 1.09 % crashes and 0.47 % ANRs, if there are enough data |
| RV-19 | Artifact, if it is a bundle | Run the [examination](../android/release-process.md#b-bundle): validity, 16 KB pages, signature, fingerprint, name and code | Valid; `PAGE_ALIGNMENT_16K`; signed with the upload key; name and code equal the tag, and the code was never uploaded |
| RV-20 | The entry of the app in the Play Console | Compare every declaration and the countries with the [list](../android/release-process.md#c-store-declarations), and texts and images with the [listing rules](../product/store-and-ip.md#listing) | Equal; every rule met; the pictures show the uploaded version; the policy opens without a login; Brazil and the United States are not selected |

## What cannot be tested automatically

| Subject | Reason | Cases |
| --- | --- | --- |
| Real Android events: Back, calls, process death, screen timeout, permission dialogs | Only Android produces them; the tests on a computer send the engine's notifications | DV-06 to DV-13, DV-20 |
| Whether the screen is really kept on | Without a display the engine accepts the call and does nothing. TC-SES-17 tests only the decision | DV-13 |
| Speed and smoothness | Need the real processor and screen | DV-03 to DV-05, DV-21 |
| The real ad and consent screens | Belong to Google's SDK | DV-15, DV-16 |
| Look, sound, contrast of pictures, flashing | Nothing is drawn or heard without a display | RV-05, RV-06, RV-08, RV-10, DV-18, DV-22 |
| Originality, wording | Need judgement | RV-07, RV-16 |
| Contents of the finished package | Needs an export to Android. For `release_check` [a workflow](../development/workflow.md#package) does RV-01 to RV-03; for a bundle the owner's computer does it (RV-19). TC-CHK-19 covers the project data at every push | RV-01 to RV-04, RV-19 |

## Regression set

| Set | Contains | When |
| --- | --- | --- |
| **Automatic** | FW, CT, the scenarios of the five games, every TC | Every push. There is no reduced set |
| **Release** | *Automatic*, DV-01 to DV-22, RV-01 to RV-04, RV-13 to RV-15; RV-19 and RV-20 for an upload; DV-23 for `store` | Every release |
| **Content** | RV-05 to RV-11, RV-16, RV-17 | First release; afterwards when an image, sound, text, game, contract or effect changes |
| **Engine and platform** | DV-24 | First closed test; a change of engine, plugin, ad SDK or minimum SDK |
| **Once** | RV-12 before the first release; RV-18 after 28 days, and then from time to time | As stated |

The rules for corrected faults and for new versions of the engine are in the [strategy](strategy.md#regression).

## Evidence

**Tried on 2026-12-23** in a disposable project outside this repository, Godot 4.7.2 for Linux with `--headless` and GUT 9.7.1:

- GUT starts, runs and reports simple tests on 4.7.2. FW-01 to FW-09 remain to be done.
- A test that calls `SceneTree.quit()` ends the whole run at that point: **exit code 0**, no JUnit file, and the failing tests after it were not run. The [strategy](strategy.md#running-the-tests) therefore requires the file.
- `DisplayServer.screen_set_keep_on(true)` causes no error, and `screen_is_kept_on()` stays false.
