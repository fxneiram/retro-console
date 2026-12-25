# User flows and application lifecycle

- **Issue:** #5
- **Status:** baseline for #6, #12, #13, #16, #22 and #37
- **Requirements:** [catalogue](requirements.md). **Personas:** [vision](vision.md#persona-assumptions).

This document says what the user experiences and where each path ends. It does not define scenes, classes or signals. **(H)** marks a project hypothesis.

## Application states

At any moment the app is in exactly one of these states. *Settings*, *Credits*, *Erase confirmation* and *Notice* are drawn over the state that opened them, which stays unchanged underneath.

| State | Meaning | Run in progress |
| --- | --- | --- |
| **Starting** | From process start to the library's first frame | No |
| **Library** | List of games, or its empty state | No |
| **Loading** | A chosen game is being opened | No |
| **Ready** | Goal, controls and record are shown; waits for *Play* | No |
| **Playing** | Active play | Yes |
| **Paused** | Pause screen | Yes, frozen |
| **Countdown** | 2 s (H) before play resumes | Yes, frozen |
| **Result** | Score and record of a finished run | No |
| **Run over** | A card says "Game over" for 1 s (H). Exists only if an ad follows | No |
| **Ad** | An interstitial covers the app | No |
| **Settings** | Opened from Library or Paused | As underneath |
| **Credits** | Opened from Settings | As underneath |
| **Erase confirmation** | Opened from Settings | As underneath |
| **Error message** | A game could not be opened or failed | No |
| **Notice** | A message that does not change the state (ES-06, ES-08, ES-09) | As underneath |

External surfaces: the consent form, the web browser and Android itself. While one covers the app, the app keeps its state.

```mermaid
stateDiagram-v2
    [*] --> Starting
    Starting --> Library
    Library --> Loading: choose a game
    Loading --> Ready: loaded
    Loading --> Library: Back
    Loading --> ErrorMessage: load failed
    Ready --> Playing: Play
    Ready --> Library: Library or Back
    Ready --> ErrorMessage: game error
    Playing --> Paused: pause, Back or foreground lost
    Playing --> Result: run ends, no ad
    Playing --> RunOver: run ends, ad allowed
    RunOver --> Ad: 1 s elapsed
    RunOver --> Result: ad not possible, or foreground lost
    Ad --> Result: closed or failed
    Playing --> ErrorMessage: game error
    Paused --> Countdown: Resume or Back
    Paused --> Playing: Restart, new run
    Paused --> Library: Exit
    Paused --> ErrorMessage: game error
    Countdown --> Playing: 2 s elapsed
    Countdown --> Paused: pause, Back or foreground lost
    Countdown --> ErrorMessage: game error
    Result --> Playing: Play again
    Result --> Library: Library or Back
    ErrorMessage --> Library: OK or Back
    Library --> [*]: Back leaves the app
```

*Settings*, *Credits*, *Erase confirmation* and *Notice* are omitted from the diagram; see UF-08, UF-09 and *Error and empty states*.

## Rules for every flow

1. **One transition at a time.** From the moment a transition is accepted until its target state is visible, further taps and Back presses are ignored. *Loading* is the exception: Back cancels it. (FR-NAV-005)
2. **First event wins.** If two events arrive in the same frame, the first one processed decides, and the second is evaluated in the new state. A run that has ended can therefore not be paused.
3. **Result guard.** *Result* ignores taps and Back for its first 0.5 s (H), so that a tap or a Back meant for the game cannot skip it.
4. **The record is saved before *Run over*, *Ad* or *Result* appears.** Closing the app there loses nothing. (FR-REC-001)
5. **No dead ends.** Every failure ends in *Library*, or in the state the user was already in. (FR-GAME-010, FR-ERR-001)
6. **Transitions never wait for the network.** (FR-ADS-003, NFR-OFF-001)

## Flows

### UF-01 First launch

FR-LIFE-004, FR-LIB-001, FR-LOC-002, FR-ADS-005, NFR-OFF-001, NFR-PERF-002

1. The user opens the app. *Starting* shows the static splash screen.
2. The app takes the device's language if it is [active](../architecture/project-structure.md#languages), otherwise Spanish. In the MVP the result is always Spanish.
3. *Library* appears with five games, each showing "No record yet".
4. In the background, the app asks the consent provider whether a form is needed. If so, the form follows the timing rule below.

**End state:** *Library*, usable. **On failure:** if the consent check fails or there is no network, nothing is shown and everything else works. Ads are requested only if the answer of an earlier start permits them ([ADR-0002](../adr/ADR-0002-ad-provider.md#decision)); otherwise the check is [repeated](../services/advertising.md#states) after later runs.

**Consent form timing.** The check may finish after the user has already opened a game. The form opens only while *Library* is the visible state with no transition in progress. Otherwise it waits for the next time the user is in *Library*. It never appears over *Ready*, *Playing*, *Paused*, *Countdown*, *Run over* or *Result*.

### UF-02 Later launch

FR-LIFE-003, FR-LIB-002, FR-SET-003, FR-SET-004, FR-ERR-002

As UF-01, with the stored records and settings. A cold start always ends in *Library*, never inside a game.

**End state:** *Library*. **On failure:** unreadable data takes default values. The user sees "Progress may not be saved" once per process, only if storage does not work or stored settings or records could not be recovered; a repaired single value or a recovered file is not announced ([details](../services/persistence.md#reading)).

### UF-03 Open and start a game

FR-LIB-003, FR-GAME-002, FR-NAV-005, FR-LIB-005, FR-GAME-010, NFR-PERF-003

1. In *Library* the user taps a game. *Loading* starts; its indicator appears only after 300 ms (H).
2. *Ready* shows the goal, the controls and the current record. Nothing moves.
3. The user taps *Play*. *Playing* starts at once, without a countdown.

**End state:** *Playing*. **Alternative:** Back or the *Library* control in *Ready* returns to *Library* without an ad. Back in *Loading* cancels it and returns to *Library*. **On failure:** *Error message*, then *Library*; the other games still work.

### UF-04 Pause and resume

FR-GAME-003, FR-GAME-004, FR-GAME-005, FR-NAV-003

1. During *Playing* the user taps the pause control or presses Back. *Paused* appears with the run frozen.
2. The user chooses:
   - **Resume**, or Back: *Countdown*, then *Playing* from the same point.
   - **Restart**: the run is discarded and a new run starts in *Playing* directly.
   - **Settings**: UF-08.
   - **Exit**: the run is discarded and *Library* appears.
3. The pause screen states that Restart and Exit discard the score. There is no second question and no ad.

**End state:** *Playing* or *Library*. **On failure:** a game that reports an error goes to *Error message*, then *Library*. The record does not change.

### UF-05 Finish a run

FR-GAME-006, FR-REC-001, FR-REC-002, FR-REC-003, FR-DIAG-001, FR-ADS-002, FR-ADS-003, FR-ADS-004

1. The game ends the run and reports the result.
2. The app compares it with the record and saves a new record.
3. The [ad policy](../services/advertising.md#policy) decides. If it allows an ad and one is ready, *Run over* appears for 1 s and *Ad* follows; otherwise step 4 follows in the same frame.
4. *Result* shows the score, the record, whether it is new, and the actions *Play again* and *Library*.

**End state:** *Result*. **On failure:** an ad that does not open within 1 s (H) is abandoned and *Result* appears. If it opens later, it covers *Result*, or takes the foreground from a new run, which the *Interruptions* rules pause. If saving fails, the result and the record held in memory are still shown, with the storage message of UF-02. If the reported result is invalid, the case is a game error: *Error message*, then *Library*.

### UF-06 Play again

FR-GAME-007, FR-ADS-002

1. In *Result* the user taps *Play again*.
2. A new run starts in *Playing* at once, without *Ready*, a countdown or an ad.

**End state:** *Playing*. **On failure:** if the new run cannot be prepared, *Error message*, then *Library*.

### UF-07 Return to the library after a result

FR-NAV-001, FR-ADS-002, FR-LIB-002, FR-LIB-004

1. In *Result* the user taps *Library* or presses Back. Both do the same.
2. *Library* shows the game just played highlighted and its updated record. No ad appears.

**End state:** *Library*. **On failure:** none.

### UF-08 Change settings

FR-SET-001, FR-SET-002, FR-SET-003, FR-LOC-003, FR-AUD-001, NFR-ACC-006, FR-PRIV-001, FR-PRIV-002

1. The user opens *Settings* from *Library* or *Paused*.
2. Each change applies and is saved at once.
3. *Credits* opens over *Settings* and returns to it.
4. *Privacy policy* opens the browser. *Privacy options*, when present, opens the provider's form.
5. Closing *Settings* returns to the state that opened it. A paused game stays paused.

**End state:** the state that opened *Settings*. **On failure:** a value that cannot be saved still applies until the process ends, with the storage message of UF-02. Without a browser, the policy address is shown as text. If the privacy form cannot open, a short message offers to close it and the previous choice stays in force.

### UF-09 Erase records

FR-REC-005

1. In *Settings* the user taps *Erase records*. *Erase confirmation* says that it cannot be undone.
2. Confirming erases all records and diagnostics and keeps the settings. Cancel or Back changes nothing.

If *Settings* was opened from *Paused*, the run continues unaffected. When it ends, it is compared with the empty record.

**End state:** *Settings*. **On failure:** if storage cannot be written, records are erased in memory and the message says that they may reappear after a restart.

### UF-10 Leave the app

FR-NAV-004, FR-ADS-002

Back in *Library* leaves the app without a dialog or an ad. The app moves to the background and the process stays alive ([decision](../architecture/game-lifecycle.md#leaving-the-app)). Whether Android keeps the process or not, the next launch shows *Library*.

**End state:** outside the app. **On failure:** none; there is nothing left to save.

### UF-11 Play without a network

NFR-OFF-001, FR-ADS-003, FR-ADS-005

UF-01 to UF-10 work unchanged, with no network message. Only consent, ads and the policy page need a connection. A lost connection during use has no visible effect.

**End state:** that of the flow in use. **On failure:** that of the flow in use.

## Android Back

Each state has exactly one outcome (FR-NAV-002). The gesture and the button are the same event.

| State | Back does | Ad possible |
| --- | --- | --- |
| Starting | Nothing | No |
| Library, with or without games | Leaves the app | No |
| Loading | Cancels and returns to *Library* | No |
| Ready | *Library* | No |
| Playing | *Paused* | No |
| Paused | Resumes, through *Countdown* | No |
| Countdown | *Paused* | No |
| Run over | Nothing | The ad follows by itself |
| Result, first 0.5 s | Nothing | No |
| Result | Same as the *Library* action | No |
| Settings | Closes it | No |
| Credits | *Settings* | No |
| Erase confirmation | Cancels | No |
| Error message | *Library* | No |
| Notice | Closes it | No |
| During any other transition | Nothing | No |
| Ad, consent form, browser | Handled by that surface, not by the app | Not applicable |

**Why Back resumes in *Paused*.** Exit discards the score without asking (FR-GAME-004). If Back meant exit, two quick Back gestures during play would destroy a run. With this rule they cost at most a 2 s countdown. Exit stays one visible tap away.

## Interruptions

FR-LIFE-001, FR-LIFE-002, FR-LIFE-003, FR-LIFE-005, FR-AUD-002, FR-ADS-001

"Foreground lost" means that Android has paused the app's activity: Home, recent apps, screen lock, a full-screen call, or another app or system dialog on top.

| State when the foreground is lost | On return, if the process lives | If Android ended the process |
| --- | --- | --- |
| Starting | Start-up continues | Cold start, UF-02 |
| Library, Settings, Credits, Erase confirmation, Error message, Notice | Same state | Cold start; saved settings are kept |
| Loading | Loading continues, then *Ready* | Cold start |
| Ready | Same state | Cold start |
| Playing or Countdown | *Paused*. Never resumes by itself | Cold start; the run is lost without a message |
| Paused | Same state | Cold start; the run is lost without a message |
| Result | Same state | Cold start; the record was already saved |
| Run over | *Result*, without an ad | Cold start; the record was already saved |
| Ad | The ad is still there, or *Result* | Cold start; the record was already saved |

Rules:

1. The pause is applied when the foreground is lost, not on return, so no simulation or sound continues behind another app (FR-LIFE-001, FR-AUD-002).
2. A transition already accepted finishes. If it ends in *Playing* or *Countdown* without the foreground, the state becomes *Paused*.
3. Returning to the app never shows an ad (FR-ADS-002).
4. If the app regains the foreground after an ad and the provider has not reported that it closed within 1 s (H), *Result* appears. The ad runs in its own activity and takes the foreground from the app ([observed](../android/compatibility-experiment.md#interstitial)).
5. **Calls.** A full-screen call takes the foreground and pauses the game. A call shown only as a banner does not pause the activity, so the game continues until the user opens the call or pauses. The app [mutes itself](../services/audio.md#calls) meanwhile.
6. **Notification shade.** Opening it does not pause the activity, and Godot forwards no event for it. The game continues; the player can pause first.
7. **Screen timeout.** The screen is kept on during *Playing* and *Countdown* only (FR-LIFE-005). In other states Android may turn it off, which is the *screen lock* case.
8. **Language or time changed in Android while the app lives.** *Automatic* language is evaluated at process start and when the user selects *automatic*. A clock change has no visible effect.

## Error and empty states

FR-ERR-001, FR-ERR-002, FR-ERR-003, FR-LIB-005, FR-GAME-010

| ID | Condition | What the user sees | Way forward | End state |
| --- | --- | --- | --- | --- |
| ES-01 | A game has no record | "No record yet" | None needed | Library or Ready |
| ES-02 | No valid game exists | The library's empty state, with a short explanation | *Settings* still works; Back leaves | Library |
| ES-03 | One registry entry is invalid | Nothing; the entry is missing | None needed | Library |
| ES-04 | A game cannot be loaded | "This game could not be opened" | OK | Library |
| ES-05 | A game reports an error during a run | "The game stopped. This run was not saved" | OK | Library |
| ES-06 | Storage cannot be read or written | "Progress may not be saved", once per process | OK | Same state |
| ES-07 | No ad, no network or no consent | Nothing | None needed | Result |
| ES-08 | No browser for the privacy policy | The address as text | Close | Settings |
| ES-09 | The privacy options form cannot open | "Privacy options are not available now" | Close | Settings |

ES-06 waits for *Library*, *Ready*, *Paused*, *Settings* or *Result* after its guard, and never appears during *Playing* or *Countdown*. The wording here is indicative; the texts are in [screens](../design/screens.md#texts).

A crash of the whole process is not a flow: Android closes the app and the next launch is UF-02.

## Traceability

| Requirement group | Flows and sections |
| --- | --- |
| FR-NAV | UF-03, UF-04, UF-07, UF-10, Android Back |
| FR-LIB | UF-01, UF-02, UF-03, UF-07, ES-01 to ES-03 |
| FR-GAME | UF-03 to UF-06, ES-04, ES-05 |
| FR-REC | UF-05, UF-09 |
| FR-SET, FR-LOC, FR-PRIV | UF-01, UF-08, ES-08, ES-09 |
| FR-ADS | UF-01, UF-05, UF-06, UF-07, UF-10, Interruptions |
| FR-LIFE | UF-01, UF-02, Interruptions |
| FR-ERR, NFR-OFF | UF-11, Error and empty states |

FR-AUD, FR-DIAG and the remaining NFR groups are properties of these flows and not separate paths.

## Verified platform facts (2026-12-22)

- Godot 4.7.2 registers an AndroidX `OnBackPressedDispatcher` callback and forwards it as `NOTIFICATION_WM_GO_BACK_REQUEST`. It does not rely on `onBackPressed` or the Back key event of the activity. ([GodotActivity](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotActivity.kt))
- For apps targeting API 36, Android 16 no longer calls `onBackPressed` or sends the Back key, but AndroidX callbacks are still called. The engine's approach therefore fits the target; DV-06 confirms it on a device, because #3 did not try it. ([Android 16](https://developer.android.com/about/versions/16/behavior-changes-16), [predictive back](https://developer.android.com/guide/navigation/custom-back/predictive-back-gesture))
- By default the engine quits on Back; the project setting `application/config/quit_on_go_back` turns this off, which the table above requires. ([ProjectSettings](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/ProjectSettings.xml))
- In 4.7.2 both `NOTIFICATION_APPLICATION_FOCUS_OUT` and `NOTIFICATION_APPLICATION_PAUSED` come from the activity's `onPause`; rendering stops only at `onStop`. The engine does not forward changes of window focus alone. ([GodotGLRenderView](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotGLRenderView.java))
- The Android documentation gives an incoming call as an example of an event that pauses an activity, and says that `onPause` is too short for saving data. ([Activity lifecycle](https://developer.android.com/guide/components/activities/activity-lifecycle))
- Android may end the process of a stopped activity at any time. (Same source.)
- The engine keeps the screen on by default and offers `DisplayServer.screen_set_keep_on`. ([DisplayServer](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/DisplayServer.xml))

**Observed on the reference device in #3** ([experiment](../android/compatibility-experiment.md)): a ringing call shown as a banner leaves the activity resumed, but the call screen covers the app once the call is answered. An ad does **not** always stay on top: when the app was opened again from its icon, the ad was gone and its closing was reported. **Assumption left:** the notification shade leaves the activity resumed (DV-09).
