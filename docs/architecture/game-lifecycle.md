# Game lifecycle

- **Issue:** #13. Cleanup, Android notifications and error categories are added by #16.
- **Decision:** [ADR-0005](../adr/ADR-0005-game-contract.md)
- **Depends on:** [user flows](../product/user-flows.md), [scene architecture](scene-architecture.md), [contracts](contracts.md)

This document defines how `GameSession` controls one open game. A **run** is one attempt and one game instance; a **session** is the time a game stays open.

## Session states

| State | User flow state | Game instance | Tree paused | Visible |
| --- | --- | --- | --- | --- |
| READY | Ready | Prepared, not started | Yes | `ReadyScreen` |
| PLAYING | Playing | Running | **No** | `PlayView` |
| COUNTDOWN | Countdown | Frozen, or prepared | Yes | `PlayView` with `CountdownView` |
| PAUSED | Paused | Frozen, or prepared | Yes | `PauseScreen` |
| ENDING | None; lasts less than one frame | Reported its end | Yes | Unchanged |
| RESULT | Result | None | Yes | `ResultScreen` |
| AD | Ad | None | Yes | `ResultScreen`, under the ad |
| CLOSED | Library | None | No | Being freed |

"Prepared" in COUNTDOWN or PAUSED occurs only when a new run follows an ad: the countdown comes before `start`. The session remembers this in `run_started: bool`. All its fields are listed in [data models](data-models.md#fields-of-gamesession).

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
    ENDING --> RESULT: valid result
    ENDING --> CLOSED: failure
    RESULT --> PLAYING: play again, no ad
    RESULT --> AD: ad opens
    RESULT --> CLOSED: library, no ad
    AD --> COUNTDOWN: closed, play again
    AD --> PLAYING: failed to open, play again
    AD --> CLOSED: closed or failed, library
    CLOSED --> [*]
```

Preparing a run can fail wherever a new instance is created, which leads through ENDING to CLOSED.

## Actions

The state table refers to these. Each runs without waiting. If a **latch** happens during an action, its remaining steps are skipped, because the state is then ENDING.

| Action | Steps |
| --- | --- |
| **prepare** | 1. Remove and free the previous instance, if any. 2. Set `run_started` to false and the HUD to score 0 and empty status. 3. Instantiate the scene. 4. If the root is not a `MiniGame`, free it and **latch** a failure with code `contract`. 5. Connect its signals. 6. Create a `GameContext` with a new seed and call `setup`. 7. Add it to `Playfield`. |
| **go** | 1. Free the session screen and show `PlayView` alone. 2. If `run_started`, update the context and call `on_resume`; otherwise set `run_started` and call `start`. 3. If no end was reported meanwhile, unpause the tree and enter PLAYING. |
| **freeze** | 1. Pause the tree. 2. If `run_started` and the state was PLAYING, call `on_pause`. |
| **discard** | Remove and free the instance. Nothing is reported to `Records`. |
| **latch** | 1. Enter ENDING. 2. Pause the tree. 3. Keep the result or error. 4. Schedule **conclude** with a deferred call. |
| **conclude** | 1. Free the instance. 2. With a valid result: submit its score to `Records`, record the run in `Diagnostics`, show `ResultScreen`, enter RESULT. 3. Otherwise: enter CLOSED and emit `failed(error, before_first_run)`. |
| **leave(target)** | 1. If `AdsService` agrees to show an ad now, store the target, enter AD. 2. Otherwise do **arrive(target)** in the same frame. |
| **arrive(target)** | *Library*: enter CLOSED, emit `closed`. *Play again*: **prepare**, then **go**; after an ad that was shown, **prepare**, then COUNTDOWN instead of **go**. |

- `before_first_run` is true until **go** runs for the first time in the session. It selects between ES-04 and ES-05.
- Entering CLOSED sets `SceneTree.paused` to false, so that nothing outside a session depends on it.
- When the session enters the tree it pauses the tree, does **prepare** and shows `ReadyScreen`, all in the same frame.
- Entering COUNTDOWN also frees the session screen and shows `PlayView`.
- Removing a prepared instance before it starts is normal and has no special case.

## State and event table

**ignore** = nothing happens; it can occur in normal use. **illegal** = the source should not be able to produce it: it is ignored, recorded as a contract error in `Diagnostics`, and stops a debug build with an assertion. **n/a** = the source does not exist in this state.

| Event | READY | PLAYING | COUNTDOWN | PAUSED | ENDING | RESULT | AD | CLOSED |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Play pressed | **go** → PLAYING | n/a | n/a | n/a | ignore | n/a | n/a | ignore |
| Pause button | n/a | **freeze** → PAUSED | cancel → PAUSED | n/a | ignore | n/a | n/a | ignore |
| Back | as Library pressed | **freeze** → PAUSED | cancel → PAUSED | as Resume pressed | ignore | as Library pressed | ignore | ignore |
| Resume pressed | n/a | n/a | n/a | → COUNTDOWN | ignore | n/a | n/a | ignore |
| Restart pressed | n/a | n/a | n/a | **prepare**, **go** → PLAYING | ignore | n/a | n/a | ignore |
| Library pressed | **discard** → CLOSED | n/a | n/a | **discard** → CLOSED | ignore | **leave**(Library) | n/a | ignore |
| Play again pressed | n/a | n/a | n/a | n/a | n/a | **leave**(Play again) | n/a | ignore |
| Settings pressed | n/a | n/a | n/a | emit `settings_requested`; stay | ignore | n/a | n/a | ignore |
| Countdown elapsed | n/a | illegal | **go** → PLAYING | illegal | ignore | illegal | illegal | ignore |
| Foreground lost | flag only | **freeze** → PAUSED | cancel → PAUSED | flag only | flag only | flag only | flag; stop the return timer | ignore |
| Foreground gained | flag only | flag only | flag only | flag only | flag only | flag only | see *Leaving an ad* | ignore |
| Game `finished`, valid | illegal | **latch** | illegal | illegal | illegal | n/a | n/a | n/a |
| Game `finished`, invalid | illegal | **latch** as failure | illegal | illegal | illegal | n/a | n/a | n/a |
| Game `failed` | **latch** | **latch** | cancel, **latch** | **latch** | illegal | n/a | n/a | n/a |
| Game `score_changed` | illegal | update HUD | illegal | illegal | ignore | n/a | n/a | n/a |
| Game `status_changed` | update HUD | update HUD | illegal | illegal | ignore | n/a | n/a | n/a |
| Game `sound_requested` | illegal | forward to `AudioService` | illegal | illegal | ignore | n/a | n/a | n/a |
| Ad closed or failed | ignore | ignore | ignore | ignore | ignore | ignore | see *Leaving an ad* | ignore |

Notes:

1. *Flag only* means that the session stores whether the app has the foreground. The flag starts as true.
2. Entering PLAYING or COUNTDOWN without the foreground leads to PAUSED instead. Only an ad can cause this, and *Leaving an ad* prevents it, so this is a safety rule.
3. Signals emitted inside `start` or `on_resume` count as PLAYING. During **prepare**, in whatever state it runs, `status_changed` updates the HUD, `failed` causes a **latch**, and any other signal is illegal. No signal except `failed` may be emitted inside `on_pause`.
4. Screen signals carry no state check of their own. `Screen.accepts_input` already limits them (scene architecture), and it provides the 0.5 s guard of *Result*.
5. In **ENDING** a pause, Back or loss of the foreground has no effect: a finished run cannot be paused.
6. Late ad events are ignored outside AD. An ad that opens late takes the foreground, and that pauses the run.
7. With *Settings* open the session is in PAUSED, or not present at all. On `settings_closed()` it restores the input of `PauseScreen`.

### Leaving an ad

The session leaves AD when the ad is over **and** the app has the foreground.

| Situation | Result |
| --- | --- |
| Reported closed, foreground present | **arrive** as after a shown ad |
| Reported closed, foreground absent | Stay; **arrive** as soon as the foreground is gained |
| Failed to open, foreground present | **arrive** as if no ad had been chosen, so *Play again* has no countdown |
| Failed to open, foreground absent | As reported closed, foreground absent |
| Foreground gained, nothing reported yet | Start a 1 s (H) timer; when it ends, **arrive** as after a shown ad |

`AdsService` reports *failed to open* by itself if the ad has not opened within 1 s (H) (FR-ADS-003, #22). The session therefore cannot stay in AD while the app is in the foreground.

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
| **Cleanup** | The instance leaves the tree at any moment after `setup` | Nothing for nodes, timers and tweens it owns; release anything else in `_exit_tree` (#16) | No node, timer, tween or sound of the game remains |

### Time

A run measures time only by adding the `delta` of its process callbacks. It never reads the system clock, so pausing needs no correction. #26 fixes the time step.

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

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Every cell of the table, with a fake game and a fake `AdsService` | Scene | FR-GAME-002 to FR-GAME-007, FR-LIFE-001 |
| `finished` and then `failed` in the same frame gives one result | Scene | FR-GAME-006, FR-REC-002 |
| `finished` emitted from an `area_entered` callback causes no engine error | Scene | FR-GAME-010 |
| Restart, exit and failure never call `Records` | Unit | FR-REC-002 |
| The five situations of *Leaving an ad* | Scene | FR-ADS-003, FR-LIFE-001 |
| After CLOSED the tree is not paused | Scene | FR-NAV-001 |
