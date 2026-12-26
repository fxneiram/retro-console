# Game lifecycle

- **Issues:** #13; #16 for cleanup, foreground, Back, errors and the leak check
- **Decision:** [ADR-0005](../adr/ADR-0005-game-contract.md)
- **Depends on:** [user flows](../product/user-flows.md), [scene architecture](scene-architecture.md), [contracts](contracts.md)

This document defines how `GameSession` controls one open game. A **run** is one attempt and one game instance; a **session** is the time a game stays open.

## Session states

| State | User flow state | Game instance | Tree paused | Visible |
| --- | --- | --- | --- | --- |
| READY | Ready | Prepared, not started | Yes | `ReadyScreen` |
| PLAYING | Playing | Running | **No** | `PlayView` |
| COUNTDOWN | Countdown | Frozen | Yes | `PlayView` with `CountdownView` |
| PAUSED | Paused | Frozen | Yes | `PauseScreen` |
| ENDING | None; lasts less than one frame | Reported its end | Yes | Unchanged |
| RUN_OVER | Run over | None | Yes | `PlayView` with `RunOverView` |
| AD | Ad | None | Yes | As RUN_OVER, under the ad |
| RESULT | Result | None | Yes | `ResultScreen` |
| CLOSED | Library | None | No | Being freed |

The session remembers in `run_started: bool` whether the instance is only prepared or already started. All its fields are listed in [data models](data-models.md#fields-of-gamesession).

```mermaid
stateDiagram-v2
    [*] --> READY: session enters the tree
    READY --> PLAYING: play
    READY --> CLOSED: library
    PLAYING --> PAUSED: pause, Back, foreground lost
    PLAYING --> ENDING: finished or failed
    PAUSED --> COUNTDOWN: resume or Back
    PAUSED --> PLAYING: restart
    PAUSED --> CLOSED: library
    COUNTDOWN --> PLAYING: elapsed
    COUNTDOWN --> PAUSED: pause, Back, foreground lost
    READY --> ENDING: failed
    PAUSED --> ENDING: failed
    COUNTDOWN --> ENDING: failed
    ENDING --> RESULT: valid result, no ad
    ENDING --> RUN_OVER: valid result, ad allowed
    RUN_OVER --> AD: 1 s, ad requested
    RUN_OVER --> RESULT: no ad, or foreground lost
    AD --> RESULT: over
    ENDING --> CLOSED: failure
    RESULT --> PLAYING: play again
    RESULT --> CLOSED: library
    CLOSED --> [*]
```

Preparing a run can fail wherever a new instance is created, which leads through ENDING to CLOSED.

## Actions

The state table refers to these. Each runs without waiting. If a **latch** happens during an action, its remaining steps are skipped, because the state is then ENDING.

| Action | Steps |
| --- | --- |
| **prepare** | 1. Remove and free the previous instance, if any. 2. Set `run_started` to false and the HUD to score 0 and empty status. 3. Instantiate the scene. 4. If the root is not a `MiniGame`, free it and **latch** a failure with code `contract`. 5. Connect its signals. 6. Create a `GameContext` with a new seed from `SeedSource` and call `setup`. 7. Add it to `Playfield`. |
| **go** | 1. Free the session screen and show `PlayView` alone. 2. If `run_started`, update the context and call `on_resume`; otherwise set `run_started` and call `start`. 3. If no end was reported meanwhile, unpause the tree and enter PLAYING. |
| **freeze** | 1. Pause the tree. 2. If `run_started` and the state was PLAYING, call `on_pause`. |
| **discard** | Remove and free the instance. Nothing is reported to `Records`. From PAUSED, `Diagnostics.run_ended` with `EXITED`. |
| **latch** | 1. Enter ENDING. 2. Pause the tree. 3. Keep the result or error. 4. Schedule **conclude** with a deferred call. |
| **conclude** | 1. Free the instance. 2. With a valid result: submit its score to `Records` and keep the answer, call `Diagnostics.run_ended` with `FINISHED`, call `AdsService.run_finished()`. If it returns true and the app has the foreground, show `RunOverView`, enter RUN_OVER; otherwise **show result** in the same frame. 3. Otherwise: if `run_started`, call `Diagnostics.run_ended` with `FAILED`; enter CLOSED and emit `failed(error, before_first_run)`. |
| **show result** | Cancel `RunOverView`; create `ResultScreen` from the result and the `RecordView`; release both; enter RESULT. |

- *Restart* calls `Diagnostics.run_ended` with `RESTARTED` before **prepare**; *Play again* calls `Diagnostics.replay_chosen` before it. [Diagnostics](../services/diagnostics.md) defines what is counted.
- `before_first_run` is true until **go** runs for the first time in the session. It selects between ES-04 and ES-05.
- **Sound:** **go** requests the game's music, **freeze** and **latch** request silence, and **freeze**, **discard** and **conclude** call `stop_game_cues`. The cues of the session are loaded before the first **prepare** and released on entering CLOSED ([audio](../services/audio.md#which-music-plays-when)).
- Entering CLOSED sets `SceneTree.paused` to false, so that nothing outside a session depends on it.
- When the session enters the tree it pauses the tree, does **prepare** and shows `ReadyScreen`, all in the same frame.
- Entering COUNTDOWN also frees the session screen and shows `PlayView`.
- Removing a prepared instance before it starts is normal and has no special case.

## State and event table

**ignore** = nothing happens; it can occur in normal use. **illegal** = the source should not be able to produce it: it is ignored, recorded as a contract error in `Diagnostics`, and stops a debug build with an assertion. **n/a** = the source does not exist in this state.

| Event | READY | PLAYING | COUNTDOWN | PAUSED | ENDING | RUN_OVER | AD | RESULT | CLOSED |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Play pressed | **go** → PLAYING | n/a | n/a | n/a | ignore | n/a | n/a | n/a | ignore |
| Pause button | n/a | **freeze** → PAUSED | cancel → PAUSED | n/a | ignore | ignore | ignore | n/a | ignore |
| Back | as Library pressed | **freeze** → PAUSED | cancel → PAUSED | as Resume pressed | ignore | ignore | ignore | as Library pressed | ignore |
| Resume pressed | n/a | n/a | n/a | → COUNTDOWN | ignore | n/a | n/a | n/a | ignore |
| Restart pressed | n/a | n/a | n/a | **prepare**, **go** → PLAYING | ignore | n/a | n/a | n/a | ignore |
| Library pressed | **discard** → CLOSED | n/a | n/a | **discard** → CLOSED | ignore | n/a | n/a | → CLOSED | ignore |
| Play again pressed | n/a | n/a | n/a | n/a | n/a | n/a | n/a | **prepare**, **go** → PLAYING | ignore |
| Settings pressed | n/a | n/a | n/a | emit `settings_requested`; stay | ignore | n/a | n/a | n/a | ignore |
| Countdown elapsed | n/a | illegal | **go** → PLAYING | illegal | ignore | illegal | illegal | illegal | ignore |
| Foreground lost | flag only | **freeze** → PAUSED | cancel → PAUSED | flag only | flag only | flag; **show result** | flag; stop the return timer | flag only | ignore |
| Foreground gained | flag only | flag only | flag only | flag only | flag only | flag only | flag; start the return timer | flag only | ignore |
| Game `finished`, valid | illegal | **latch** | illegal | illegal | illegal | n/a | n/a | n/a | n/a |
| Game `finished`, invalid | illegal | **latch** as failure | illegal | illegal | illegal | n/a | n/a | n/a | n/a |
| Game `failed` | **latch** | **latch** | cancel, **latch** | **latch** | illegal | n/a | n/a | n/a | n/a |
| Game `score_changed` | illegal | update HUD | illegal | illegal | ignore | n/a | n/a | n/a | n/a |
| Game `status_changed` | update HUD | update HUD | illegal | illegal | ignore | n/a | n/a | n/a | n/a |
| Game `sound_requested` | illegal | `AudioService.play_game_cue` | illegal | illegal | ignore | n/a | n/a | n/a | n/a |
| `AdsService.ad_finished` | ignore | ignore | ignore | ignore | ignore | ignore | **show result** | ignore | ignore |
| Run-over card elapsed | n/a | illegal | illegal | illegal | illegal | `show_ad()`: true → AD; false → **show result** | illegal | illegal | ignore |
| Return timer elapsed | n/a | n/a | n/a | n/a | n/a | n/a | **show result** | n/a | n/a |
| Idle limit elapsed | n/a | **freeze** → PAUSED | n/a | n/a | n/a | n/a | n/a | n/a | n/a |

Notes:

1. *Flag only* means that the session stores whether the app has the foreground. The flag starts as true.
2. Entering PLAYING or COUNTDOWN without the foreground leads to PAUSED instead. No current path causes this; it is a safety rule.
3. Signals emitted inside `start` or `on_resume` count as PLAYING. During **prepare**, in whatever state it runs, `status_changed` updates the HUD, `failed` causes a **latch**, and any other signal is illegal. No signal except `failed` may be emitted inside `on_pause`.
4. Screen signals carry no state check of their own. `Screen.accepts_input` already limits them (scene architecture), and it provides the 0.5 s guard of *Result*.
5. In **ENDING** a pause, Back or loss of the foreground has no effect: a finished run cannot be paused.
6. `ad_finished` is ignored outside AD. An ad that opens late covers RESULT, or takes the foreground from a new run, and that pauses it.
7. With *Settings* open the session is in PAUSED, or not present at all. On `settings_closed()` it restores the input of `PauseScreen` and requests silence, because the library music may play over the pause while *Settings* is open.

### An ad before the result

The rules about when an ad is allowed are in [advertising](../services/advertising.md). The session knows only this:

1. The record is saved before anything else happens, so nothing is lost if Android ends the process here.
2. In AD, every way out leads to RESULT: the ad closed, did not open, or gave no sign.
3. `AdsService` emits `ad_finished` by itself if the ad has not opened within 1 s (H) (FR-ADS-003).
4. If the foreground returns and `ad_finished` has not arrived, the **return timer** of 1 s (H) starts; losing the foreground stops it. When it ends, the result appears. The session therefore cannot stay in AD while the app is in the foreground.
5. `ad_finished` may arrive without the foreground. The result is created at once and is there when the player returns.
6. Losing the foreground in RUN_OVER cancels the ad, because returning to the app never shows one (FR-ADS-002).

### When a notice is allowed

`notice_allowed_changed(true)` is emitted when READY, PAUSED or RESULT has been entered and its screen accepts input; `false` when that state is left.

## Lifecycle operations

The caller is always `GameSession`. "The game" is the `MiniGame` instance.

| Operation | Preconditions | What the game must do | Postconditions |
| --- | --- | --- | --- |
| **Initialize**: `setup(context)`, then entering the tree | New instance, outside the tree, signals connected, tree paused | Store the context; seed its generator; build the first frame in `_ready` | The first frame is visible and still; no signal except `failed` or the initial `status_changed` was emitted |
| **Start**: `start()` | Initialized, never started, tree paused | Begin the rules, timers and tweens | The run advances once the tree is unpaused; the score is 0 |
| **Pause**: `on_pause()` | Running; the tree is **already** paused | Forget held touches and drags; nothing else | The state of the run is unchanged |
| **Resume**: `on_resume()` | Frozen, the countdown is over, the tree is still paused, `context.reduced_motion` is current | Adapt decoration if the setting changed; expect a new touch | The run continues from the same state |
| **Finish**: the game emits `finished(result)` | Running | Emit once, as the last statement of that path; emit nothing afterwards | The session shows the result; the instance is freed |
| **Fail**: the game emits `failed(error)` | From `setup` until the end | As above | The library with a message; no record changes |
| **Restart** | PAUSED or RESULT | Nothing: there is no such method | The old instance is freed; a new one is initialized and started |
| **Cleanup** | The instance leaves the tree at any moment after `setup` | Nothing for nodes, timers and tweens it owns; release anything else in `_exit_tree` ([cleanup](#cleanup)) | No node, timer, tween or sound of the game remains |

### Time

A run measures time only by counting fixed ticks of `_physics_process`, 60 per second ([common rules](../games/common-rules.md#time)). It never reads the system clock, so pausing needs no correction.

## Sequence: a run, a pause and *Play again*

```mermaid
sequenceDiagram
    participant U as User
    participant S as GameSession
    participant G as MiniGame
    participant R as Records
    S->>G: instantiate, setup, add to tree
    U->>S: Play
    S->>G: start()
    Note over S,G: tree unpaused, PLAYING
    G-->>S: score_changed(10)
    U->>S: Back
    Note over S,G: tree paused first
    S->>G: on_pause()
    U->>S: Resume
    Note over S: COUNTDOWN, 2 s
    S->>G: on_resume()
    G-->>S: finished(result)
    Note over S: latch now, conclude deferred
    S->>G: remove_child, queue_free
    S->>R: submit(game_id, result.score)
    U->>S: Play again
    S->>G: new instance, setup, start()
```

## Cleanup

*Issue #16.* Cleanup needs no code in the normal case: whoever created a scene removes and frees it ([ADR-0004](../adr/ADR-0004-scene-architecture.md)), and the engine releases what the scene owns. This checklist states why each item ends and what would break it.

| Item | Ends when | Condition that makes it true |
| --- | --- | --- |
| Signals between nodes of a scene, or from a child to its owner | The emitter or the receiver is freed | None; the engine removes both directions |
| Signals of a service heard by a screen (`Records.changed`, `Settings.changed`, `AdsService`) | The screen is freed | Connect a method of the screen, never a lambda |
| `Timer` nodes | Their parent leaves the tree | They are children of the scene that uses them. `SceneTree.create_timer` is not used anywhere in the app |
| Tweens | The bound node is freed; they already halt outside the tree | Created with `create_tween()` of a node. `SceneTree.create_tween` is not used anywhere in the app |
| Suspended functions (`await`) | The instance is freed; the rest of the function never runs | No cleanup or navigation is placed after an `await`. `Shell` and `GameSession` do not use `await` |
| Sounds of a run | The run is over, by result, failure or discard | `GameSession` calls [`AudioService.stop_game_cues`](../services/audio.md#cues-of-games); the service owns all players |
| Pending load | Collected and dropped when it finishes | `GameLoader.cancel()` ([game loading](game-loading.md#behaviour)) |
| `PackedScene`, textures, resources of the game | The session drops its last reference | Games `preload` only scripts |
| `RefCounted` objects of a game | The last reference goes | No object refers back to its owner, directly or in a ring |
| Deferred **conclude** | It runs in the same frame, before the session can be freed | **latch** is the only place that schedules it |
| `SceneTree.paused`, screen kept on | Entering CLOSED | Both are reset there |
| Ad event after the session | Ignored | The connection disappears with the session |

A game therefore needs `_exit_tree` only for something outside this table. None of the five planned games is expected to need it. A game may not start threads, open files or use the network, so nothing of that kind has to be ended.

## Foreground, screen and Back

### Android notifications

`App` is the only node that handles these notifications.

| Notification | Android cause | What `App` does |
| --- | --- | --- |
| `NOTIFICATION_APPLICATION_FOCUS_OUT` | Activity `onPause` | If the app had the foreground: 1. `Shell.foreground_lost()`; 2. `AudioService.suspend()`; 3. `Diagnostics.set_foreground(false)` |
| `NOTIFICATION_APPLICATION_FOCUS_IN` | Activity `onResume` | If the app did not have the foreground: 1. `Shell.refresh_safe_area()`; 2. `AudioService.restore()`; 3. `Shell.foreground_gained()`; 4. `Diagnostics.set_foreground(true)` |
| `NOTIFICATION_WM_GO_BACK_REQUEST` | Back gesture or button | `Shell.handle_back()` |
| `NOTIFICATION_APPLICATION_PAUSED`, `..._RESUMED` | Same callbacks | Nothing. They repeat the first pair, and the order on return depends on the renderer |
| `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, `..._IN` | Same callbacks | Nothing |
| `NOTIFICATION_OS_MEMORY_WARNING` | None; iOS only | Nothing. Android reports low memory to the app only by ending it, which is a cold start |
| `NOTIFICATION_WM_CLOSE_REQUEST` | None; desktop only | Engine default |
| Picture-in-picture | Never requested by the app | Nothing |

- `App` keeps one `bool`, initially true, so that a repeated notification has no effect.
- `Shell` passes both foreground calls to the session, if there is one. Nothing else reacts, because the other screens do not change (FR-LIFE-002).
- **No data is saved here.** Data is written when it changes, so there is nothing left to write and nothing to lose if Android ends the process.
- Between `onPause` and `onStop` the engine continues to draw frames; from `onStop` until the return, no frame runs. Timers of the app measure frames, so they do not advance while it is hidden.
- The same notifications arrive on a desktop when the window loses focus, so this path can be tried during development.

### Keeping the screen on

The project setting `display/window/energy_saving/keep_screen_on` is false. `GameSession` calls `DisplayServer.screen_set_keep_on(true)` when it enters PLAYING or COUNTDOWN and `false` when it enters any other state (FR-LIFE-005). No other component calls it.

The decision is one pure static function, `GameSession.keeps_screen_on(state: State) -> bool`, so that it can be tested: without a display the engine accepts the call, does nothing, and `screen_is_kept_on()` stays false. The effect is seen on the device (DV-13).

**Idle pause.** A run of Memory Grid or Number Merge waits for the player without limit, so a phone left on a table would keep its screen on. `GameSession` therefore counts `idle_ticks` in its `_physics_process` while it is in PLAYING, and resets the count to 0 on **go** and on every touch or mouse event that its `_input` receives. `_input` only reads the event: it never marks it as handled, so the game still receives it through `_gui_input`. When the count reaches `IDLE_LIMIT_TICKS` = 7200, which is 120 s (H), the event *Idle limit elapsed* does **freeze** → PAUSED, which releases the screen. The rule applies to all five games; in the other three a run without a touch ends sooner by itself. The pause screen gives no extra message (review finding R-10 of #40).

### Back

The user-visible outcome of every state is in [user flows](../product/user-flows.md#android-back). This table says who produces it. `quit_on_go_back` is false.

| Visible state | Receives it from `Shell` | Reaction |
| --- | --- | --- |
| Starting | Nobody; `Shell` does not exist or its library does not accept input | Dropped |
| Library, also empty | `LibraryScreen` | `leave_requested` (N18) |
| Loading | `LoadingPanel` | `cancelled` (N5) |
| Ready, Playing, Countdown, Paused, Run over, Ad, Result, ending a run | `GameSession` | *Back* row of the [state table](#state-and-event-table) |
| Settings | `SettingsScreen` | `closed` (N9) |
| Credits | `CreditsScreen` | `closed` (N10) |
| Dialog with two buttons | `DialogPanel` | `cancelled` |
| Dialog with one button: errors and notices | `DialogPanel` | `confirmed` |
| Any screen whose `accepts_input` is false | Nobody | Dropped |
| Consent form, privacy form, ad, browser | Android, not the app | Handled by that surface |

### Leaving the app

**Decision:** Back in the library moves the app to the background and does not end the process.

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. `Activity.moveTaskToBack(true)`** | What Android 12 and later do by default for a launcher activity; the next opening is a warm start | One Android call, reached through the engine's `AndroidRuntime` singleton |
| B. `SceneTree.quit()` | Pure engine API | On Android the engine kills the process, so every return is a cold start |

1. On `leave_requested`, `Shell` forwards the signal and then calls `restore_input()` on the library. The library must work when the user returns, because the process is still alive.
2. `App` gets the activity from `Engine.get_singleton("AndroidRuntime")` and runs `moveTaskToBack(true)` on the Android UI thread, with the pattern of the Godot documentation (`runOnUiThread`).
3. If the engine has no such singleton, as on a desktop or in tests, `App` does nothing; the window is closed by its own button. *Changed by #36:* it called `SceneTree.quit()`, which would end a test run in the middle with exit code 0 ([observed](../testing/test-cases.md#evidence)). `quit` is not called anywhere in the app.
4. Android then sends the ordinary *foreground lost*. A second Back before that repeats step 2 without harm.

## Errors

A failure is **recoverable** when the user can continue in the same process. Every category except the last two is.

| Category | Examples | Detected by | Handled by | User sees | Recorded code |
| --- | --- | --- | --- | --- | --- |
| Game cannot be opened | Scene fails to load; wrong root; `failed` before the first run | `GameLoader`, `GameSession`, the game | `Shell`, N4 and N7: record, return to the library | ES-04 | `load_failed`, `contract`, `game_…` |
| Run cannot continue | `failed` during a run; invalid result; next instance cannot be prepared | `GameSession`, the game | **latch**, **conclude**; then `Shell`, N7 | ES-05 | `game_…`, `invalid_result`, `contract` |
| Registry | Damaged or incomplete definition | `GameRegistry` | `App` records; the entry is excluded | ES-03, or ES-02 if none remain | `registry_entry` |
| Storage | Document damaged or of a newer version; write or erase fails | `LocalStore` | `App` records; the owner of the data continues in memory; `Shell` shows the notice, N16 | ES-06, once per process, only if settings or records are [at risk](../services/persistence.md#localstore); TX-09 after *Erase records* | `storage_read`, `storage_write` |
| Stored value | Wrong type or range | `Settings`, `Records` | The same component: default value, or entry dropped | Nothing | none |
| Advertising | No ad, no network, no consent, ad does not open | `AdsService` | `AdsService`; the session continues | ES-07: nothing | none; [counted](../services/diagnostics.md#metrics) |
| External surface | No browser; privacy form does not open | `OS.shell_open` result; `AdsService` | `Shell`, N13 and N14 | ES-08, ES-09 | none |
| Programming fault that is detected | *Illegal* event; missing `setup`; invalid setting value | The component that receives it | Ignored; an assertion stops a debug build | Nothing | `illegal_event` for the state table, otherwise none |
| Programming fault that is not detected | Error inside a GDScript function | The engine: it leaves the function and prints an error | Nobody; not catchable in GDScript | Unpredictable. A run can still be left through *Pause* | none |
| Process death | Crash; Android ends the process | Android | Next start is a cold start | *Library* | none |

Rules:

1. **One recorder.** The component in *Handled by* that says "records" calls `Diagnostics.record_error` once. `GameError` objects travel upward by signal; intermediate components do not record them.
2. **No retry.** A failed operation is repeated only if the user repeats the action. Advertising has its own rule (#22).
3. **No error during an error.** `Diagnostics` never reports its own failure except through `LocalStore`, and a failure to write it does not produce another recorded error, because `LocalStore` reports each document and code once per process ([persistence](../services/persistence.md#who-hears-about-a-failure)).
4. The text shown never contains `code` or `message` (FR-ERR-001).
5. The first failure decides. Once CLOSED or ENDING is reached, later reports change nothing.

## Leak check

*NFR-PERF-004.* An automated scene test in a debug build, and once per release on the reference device with a debug APK. Release builds do not report orphan nodes or static memory.

**One cycle:** library, choose the game, *Ready*, *Play*, run for 120 frames, *Pause*, *Library*, then wait until 30 frames after the library accepts input.

**Procedure** for each game: 1. Do one cycle. 2. Read the baseline. 3. Do 19 more cycles. 4. Read again.

| Measure | Source | Pass |
| --- | --- | --- |
| Orphan nodes | `Node.get_orphan_node_ids()` | Empty at both readings |
| Nodes in the tree | `Performance.OBJECT_NODE_COUNT` | Equal |
| Objects | `Performance.OBJECT_COUNT` | At most 9 more. One object lost per cycle would give 19 |
| Resources | `Performance.OBJECT_RESOURCE_COUNT` | Equal |
| Static memory | `Performance.MEMORY_STATIC` | At most 5 MB more (H) |
| Game scene | `ResourceLoader.has_cached(scene_path)` | False at both readings |

**Other exits.** The same check runs with a fake game for each other way out, because each frees different objects: *Library* from *Ready*; *Restart* and then exit; *Library* from *Result*; *Play again* and then exit; `failed` in `setup` and during a run; Back during *Loading*. For the last one, wait until the loader has no pending path.

If the test fails, `Node.print_orphan_nodes()` and starting with `--verbose`, which lists leaked objects at exit, help to find the cause.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Every cell of the table, with a fake game and a fake `AdsService` | Scene | FR-GAME-002 to FR-GAME-007, FR-LIFE-001 |
| `finished` and then `failed` in the same frame gives one result | Scene | FR-GAME-006, FR-REC-002 |
| `finished` emitted from an `area_entered` callback causes no engine error | Scene | FR-GAME-010 |
| Restart, exit and failure never call `Records` | Unit | FR-REC-002 |
| *An ad before the result*: closed, not opened, no sign after the return, `ad_finished` without the foreground, foreground lost during the card. Each ends in RESULT with the right score | Scene | FR-ADS-002, FR-ADS-003, FR-LIFE-001 |
| A run with an ad: the record is stored before the card appears | Scene | FR-REC-001 |
| After CLOSED the tree is not paused | Scene | FR-NAV-001 |

Validation of #16:

| Check | Method | Requirement |
| --- | --- | --- |
| Leak check, all five games and all exits | Scene, Device | NFR-PERF-004 |
| `FOCUS_OUT` twice, then `FOCUS_IN` twice, sent to `App`: one call of each kind | Scene | FR-LIFE-001 |
| `FOCUS_OUT` in every state of the app gives the result of the user flows | Scene | FR-LIFE-001, FR-LIFE-002 |
| `keeps_screen_on` for every session state; the effect on the device | Unit, Device | FR-LIFE-005 |
| Idle pause: 7199 ticks without a touch stay in PLAYING, 7200 pause; a touch resets the count | Scene | FR-LIFE-005 |
| Back in every row of the *Back* table | Scene, Device | FR-NAV-002 |
| Back in the library, return: the library accepts a tap and no dialog or ad appears | Device | FR-NAV-004 |
| Each error category produces its message and at most one record | Scene | FR-ERR-001, FR-GAME-010 |
| `create_timer`, `SceneTree.create_tween` and, in `shell.gd` and `game_session.gd`, `await` do not appear | Review, automated search | NFR-PERF-004 |

## Verified facts (2026-12-22, Godot 4.7.2)

**From source and documentation**

- On `onPause` the engine sends `FOCUS_OUT`, pauses its audio driver, and then sends `PAUSED`. On return the Vulkan view sends `RESUMED` and then `FOCUS_IN`; the OpenGL view sends `FOCUS_IN` first and `RESUMED` with the next frame. Before the engine has finished its setup, both pairs are dropped. ([GodotVulkanRenderView](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotVulkanRenderView.java), [GodotGLRenderView](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotGLRenderView.java), [GodotRenderer](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/gl/GodotRenderer.java), [os_android.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/os_android.cpp))
- The render thread runs queued events before it checks whether it must stop, so `FOCUS_OUT` is delivered even when `onStop` follows at once. ([VkThread](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/vulkan/VkThread.kt))
- `NOTIFICATION_OS_MEMORY_WARNING` exists only on iOS. ([Node](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/Node.xml))
- When Android quits the engine, the process is killed. ([ProcessPhoenix](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/utils/ProcessPhoenix.java))
- Android 12 and later move a root launcher activity to the background on Back instead of finishing it, and Google recommends the same for apps that handle Back themselves. ([Android 12](https://developer.android.com/about/versions/12/behavior-changes-all)) `moveTaskToBack(true)` works for any activity of the task. ([Activity](https://developer.android.com/reference/android/app/Activity))
- `AndroidRuntime` gives GDScript the activity, and the documentation shows how to run a callable on the UI thread. ([Godot documentation](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/platform/android/javaclasswrapper_and_androidruntimeplugin.rst))
- Orphan nodes and static memory are reported only in debug builds. ([Performance](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/Performance.xml))

**Observed** in a disposable project outside this repository, on the official Linux build without a display. An instance with a looping tween, a running `Timer` and a function suspended in `await` was removed and freed 20 times.

- After the removal neither the timer nor the tween ran again, and the suspended function did not continue; no error was printed.
- Between cycle 1 and cycle 20 the counts of objects, resources and nodes were equal, and static memory grew by 480 bytes.
- A deliberately lost node appeared as one orphan. A deliberate reference ring did not, but raised the object count by one. The leak check therefore needs both measures.

**Assumptions for the device test (DV-07, DV-20), not tried in #3:** `moveTaskToBack` works from the engine as described, and the return is warm. The engine's manifest does not list `fontScale` among the changes it handles, so changing Android's font size while the app lives may recreate the activity; the accepted results are in [Android configuration](../android/configuration.md#changes-of-the-device-configuration) and DV-20 checks them.
