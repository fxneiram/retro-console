# Interactions, motion and feedback

- **Issue:** #9
- **Depends on:** [screens](screens.md), [visual system](visual-system.md), [scene architecture](../architecture/scene-architecture.md), [game lifecycle](../architecture/game-lifecycle.md)
- **Requirements:** FR-AUD-004, NFR-ACC-005, NFR-ACC-006, NFR-ACC-007, FR-GAME-005
- **Used by:** #17 (how touches arrive), #19 (how cues sound), #27 to #31 (games)

This document fixes the gestures, the motion and the sound cues of the shell, and the limits for the games. Sizes are in units (u) of the [reference resolution](screens.md#reference-and-stretch-settings). **(H)** marks a project hypothesis: no value has been tried on the reference device.

## Principles

1. **One finger, short contact.** There is no long press, double tap, pinch, tilt or vibration.
2. **The answer comes first, the motion second.** The state changes in the frame of the touch. Motion decorates a state that is already valid; it never delays input, navigation or a result.
3. **Leaving is always immediate.** Only the arrival of a screen may move.
4. **Every sound has a visible partner,** and nothing is only audible.

## Gestures

### Shell

| Gesture | Recognized when | Cancelled when |
| --- | --- | --- |
| **Tap** on a control | The finger goes down and up inside the same control. The action happens on **release**. No time limit | The finger is lifted outside the control; scrolling starts; the screen stops accepting input |
| **Scroll** of a list | The finger moves **24 u** or more vertically inside a list whose content is longer than its area | |
| **Back** | Android's gesture or button | [Back table](../architecture/game-lifecycle.md#back) |

- Buttons use the engine's normal mode, *action on release*. The pressed look appears in the first frame after the touch.
- The engine setting for the 24 u is in [input](../architecture/contracts.md#rules-for-nodes). A tap with a small slip therefore stays a tap.
- Lists slow down with the engine's own scrolling. There are no pages and no swipe between screens.
- A selector changes one step for each tap. Holding does not repeat: the longest way is 10 steps.
- Taps are not limited in rate. A second tap has no effect after navigation, because the old screen [accepts no input](../architecture/scene-architecture.md#common-rules-for-screens).
- *Result* ignores touches for its first 0.5 s (H).

### Games

A game chooses from these four and states the choice in its specification. Thresholds are the same in every game and are compared with whole units.

| Gesture | Recognized when | Gives | Cancelled when |
| --- | --- | --- | --- |
| **Press** | The finger goes **down** in the playfield. No wait for the release | One position | Never |
| **Swipe** | The finger is still down, has moved **48 u** or more from its start along one axis, and that distance is at least **1.5 times** the other axis (`2 × major ≥ 3 × minor`) | One of four directions, **once** for each touch | The finger is lifted earlier: nothing happens |
| **Drag** | From the first movement, threshold **0 u** | The movement since the last tick, in whole units | The finger is lifted or the touch is cancelled |
| **Release** | The finger that made a press or drag is lifted | The end of that touch | |

- A press answers sooner than a tap, which matters in games of reaction. It is safe because nothing scrolls there.
- A swipe that stays between the axes waits until one is clearly longer. It has no time limit, so slow fingers are not punished.
- A game uses *press* **or** *swipe* for its main action, not both: every swipe begins with a press.
- **Fingers:** in a game that uses only *press*, each finger counts, because two thumbs often overlap. A swipe, a drag and a press with *release* follow the first finger; others are ignored until all are lifted.
- A touch cancelled by Android gives no new action. If the game uses *release*, it receives it, because the touch has ended.
- Recognition, encoding and the forgetting of touches are in one shared class, [`GameTouch`](../architecture/contracts.md#gametouch).
- A touch held during a pause is forgotten (CT-11).

**Edges.** An inward swipe from the left or right edge is Android's Back gesture. In play it pauses the game, which loses nothing. The app does not ask Android to exclude these areas. No game may **require** a swipe or drag to begin within **56 u** (H) of the sides of the playfield; presses are allowed there.

## Motion

### When motion is allowed

| *Screen effects* | Shell | Games |
| --- | --- | --- |
| **Full** | All of the table below | Decoration within the [limits](#limits-for-games) |
| **Reduced**, **Off** | None: every change is a cut. Time that has a purpose stays: countdown, card, guard, loading delay | Only motion that belongs to the rules |

*Reduced motion* is `Settings.reduced_motion()`. The owner of a screen reads it when it creates the screen and sets `Screen.animated`; the session does the same for its views. A game reads `GameContext.reduced_motion`. A change applies to the next screen or, in a game, at the next resume. Android's own setting to remove animations cannot be read through the engine ([fact](../product/requirements.md#verified-platform-facts-2026-12-22)).

### Transitions

*Interruption* says what happens if the state changes while the motion runs. Because the motion belongs to the new screen, it always ends with it.

| ID | Change | Duration | Easing | Interruption | Reduced motion |
| --- | --- | --- | --- | --- | --- |
| MO-01 | A screen arrives: *Library*, *Ready*, *Pause*, *Result*, *Settings*, *Credits* | 120 ms (H) | Linear, opacity 0 to 1 of the content; `Background` does not change | Input is accepted from the [usual moment](../architecture/scene-architecture.md#common-rules-for-screens), before the motion ends. A tap or Back leaves at once | Cut |
| MO-02 | A dialog arrives | 120 ms (H) | Linear, opacity of the panel; the dimming is a cut | As MO-01 | Cut |
| MO-03 | Any screen, cover or dialog leaves; the one below is uncovered | 0 | Cut | None | Same |
| MO-04 | Splash to *Library* | 0 | Cut | None | Same |
| MO-05 | *Loading* appears | After 300 ms (H), then a cut | None | Finished, failed or cancelled: removed at once, without a minimum time | Same |
| MO-06 | Loading mark: three squares, of which one is filled, moving to the next | 400 ms for each step, repeated | Steps | As MO-05 | All three filled, still |
| MO-07 | Countdown, each number | 1,000 ms (H). The number arrives at 120 % and reaches 100 % in 200 ms | Quadratic, ease out | Pause, Back or loss of the foreground: removed at once; the next countdown starts again at 2 | No change of size |
| MO-08 | Start of a run, end of the countdown | 0 | Cut | None | Same |
| MO-09 | "Game over" card (SC-12) | 1,000 ms (H) | Cut in, cut out | Loss of the foreground: *Result* | Same |
| MO-10 | New record: the symbol rises 16 u to its place, once | 300 ms | Quadratic, ease out | Removed with *Result* | At its place from the start |
| MO-11 | Pressed look of a control | From touch to release. For the two buttons of a selector, which can be tapped quickly, at least 350 ms; a new touch prolongs it | Cut | Finger leaves the control: normal look | Same |
| MO-12 | Value of a selector, score, status | 0 | Cut. Numbers never count up | None | Same |
| MO-13 | Return from the background, an ad or a form | 0 | Cut; the screen is as it was | None | Same |

- **None of these can be skipped, and none needs to be:** the only waits are the countdown, the card and the guard of *Result*, and each has a purpose stated in [user flows](../product/user-flows.md) or [advertising](../services/advertising.md#where-an-ad-may-appear).
- Tweens are created by the screen itself, so freeing it ends them ([cleanup](../architecture/game-lifecycle.md#cleanup)).
- *Ready* and the timings of NFR-PERF-003 count from the first frame of the screen, which already carries its content at low opacity; the 120 ms are not part of the limit.
- In a test, the final state is correct whether the motion has ended or not.

**Alternatives rejected.** Slides suggest a map of screens and a swipe that do not exist. An imitation of a tube switching on, with a bright line, is a large flash at every change of screen. A fade between two screens would need both in memory, against [ADR-0004](../adr/ADR-0004-scene-architecture.md).

### Limits for games

| Element | Limit |
| --- | --- |
| Feedback of a hit, a match or a mistake | A change of shape, symbol or outline that appears in one frame and disappears over **12 ticks** (200 ms) or more |
| The same place on the screen | At most one new feedback in **20 ticks** (333 ms). An earlier one is prolonged, not restarted. This gives at most 3 changes in a second |
| Something that blinks, such as a warning | At most **2** times a second: 15 ticks on, 15 ticks off |
| Large area, above 25 % of the playfield | No change of brightness as feedback, in any setting |
| Screen shake | At most 8 u and 12 ticks, once, and only at the end of a run |
| Particles | At most 24 squares of 8 u (H), gone within 30 ticks |
| End animation | At most 30 ticks ([common rules](../games/common-rules.md#end-of-a-run)). With reduced motion it is a still picture for the same number of ticks, so the run has the same length |

Shake, particles, moving backgrounds and pulses are **decoration** and disappear with reduced motion. The movement of the player, targets and obstacles is part of the rules and never changes.

These limits serve NFR-ACC-005: nothing flashes more than three times in any second. The 350 ms of MO-11 have the same purpose. The [screen effects](visual-system.md#screen-effects) are static. Each game specification shows the worst case at its highest difficulty.

## Sound cues

A cue is the request for a sound effect. Format, volume and how many sound at once are in [audio](../services/audio.md).

### Cues of the console

| ID | Trigger | Visible partner | Requested by |
| --- | --- | --- | --- |
| `ui_press` | A control was tapped and no more specific cue of this table applies | Pressed look and the change that follows | `Shell` or `GameSession`, on the signal of their screen |
| `ui_step` | A selector changed its value. It sounds at the **new** effects level, and so serves as a sample | New value | `Shell`, on `Settings.changed` while *Settings* is open |
| `ui_back` | A cover or dialog is closed or cancelled, or the library is reached from a session, by control or by Back | The screen below | `Shell` |
| `ui_error` | An error message or notice opens (ES-04 to ES-06, ES-08, ES-09, TX-09) | The dialog | `Shell` |
| `run_start` | *Playing* is entered: *Play*, *Restart*, *Play again*, end of the countdown | The moving game | `GameSession` |
| `run_pause` | *Paused* is entered by the pause control or Back. Not by loss of the foreground, when the app is silent | Pause screen | `GameSession` |
| `count_step` | Each number of the countdown appears | The number | `GameSession` |
| `run_over` | A run ended with a valid result, before the card or the result | Card or *Result* | `GameSession` |
| `new_record` | *Result* appears with a new record, 400 ms after `run_over` at the earliest | "New best!" and its symbol | `GameSession` |

Rules:

1. One user action gives **one** cue: the most specific. *Play* gives `run_start`, not also `ui_press`.
2. Touches that have no effect are silent: outside a control, on a disabled control, during the guard.
3. A failed run gives `ui_error` with its dialog and no `run_over`. A discarded run gives `ui_back`.
4. If *Result* is left before the 400 ms have passed, `new_record` is not played.
5. An ad follows `run_over` after the card of 1 s. A cue is therefore at most 900 ms long; `ui_` cues are at most 150 ms (H).
6. Loading, consent and *no ad* have no sound.

### Cues of the games

A game declares its cues in [`sound_cues`](../architecture/data-models.md#gamedefinition-resource) and requests them with `sound_requested`. Names belong to the game. Where the meaning is the same, all games use the same name, so that the console feels like one:

| Name | Meaning | Visible partner |
| --- | --- | --- |
| `good` | The main action succeeded: hit, match, merge | Feedback with the shape of *Good* |
| `bad` | A mistake that does not end the run | Feedback with the shape of *Danger* |
| `level_up` | Difficulty or board rose | Status or board changes |
| `warning` | Something dangerous will appear | The warning mark |

- A game adds others, such as `jump` or `flip`, in its specification, with trigger and visible partner.
- A game requests **no** cue for the end of a run; the console does.
- At most one request of the same cue in a tick, and at most 300 ms of sound for a cue that can occur more than once a second (H).

Music is not a cue. Which music plays in which state is in [audio](../services/audio.md#which-music-plays-when).

## Loading, error and empty states

| State | What appears | Motion | Sound |
| --- | --- | --- | --- |
| Opening a game, up to 300 ms | Nothing new. The entry keeps its pressed look; touches are blocked; Back cancels | None | `ui_press` at the tap |
| Opening a game, longer | Loading panel with name and mark | MO-05, MO-06 | None |
| Game cannot be opened or stopped (ES-04, ES-05) | Library, then the dialog | MO-01, MO-02 | `ui_error` |
| Library without games (ES-02) | Message in place of the list; *Settings* works | MO-01 | None |
| One broken entry (ES-03), no ad (ES-07) | Nothing | None | None |
| No record yet (ES-01) | Text | None | None |
| Storage (ES-06, TX-09) | Dialog, only when [allowed](../product/user-flows.md#error-and-empty-states) | MO-02 | `ui_error` |
| No browser (ES-08), no privacy form (ES-09) | Dialog | MO-02 | `ui_error` |

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| In a list that scrolls: a slip of 23 u still activates the entry; 24 u scrolls and activates nothing | Scene | NFR-ACC-007 |
| Swipe: 47 u gives nothing, 48 u one direction; 48 by 32 u is accepted, 48 by 33 u is not; a second direction in the same touch is ignored | Unit, `GameTouch.swipe_direction` | NFR-ACC-007 |
| A tap in the first frame that accepts input, during MO-01, works; no error follows | Scene | FR-LIB-003 |
| Ten taps in one second on a selector button: ten steps, and at most 3 changes of its look | Scene | NFR-ACC-005 |
| With *Reduced* and *Off* no shell tween is created, and countdown, card and guard keep their time | Scene | NFR-ACC-006 |
| Each row of the console's cues: the recorded requests of a fake `AudioService` for a scripted session, one cue for each action | Scene | FR-AUD-004 |
| Every cue has a visible partner, also in the game specifications | Review | FR-AUD-004 |
| For each game at its highest difficulty: at most 3 changes in a second at one place | Review, with a recording examined frame by frame | NFR-ACC-005 |
| Edge swipe during play pauses; games remain playable without starting within 56 u of the sides | Device, DV-06 | FR-NAV-003 |

## Evidence and assumptions

**Verified, 2026-12-22,** in stored copies: `scroll_deadzone` is 0 by default and raises the distance before a touch scrolls ([ScrollContainer, 4.7](https://docs.godotengine.org/en/4.7/classes/class_scrollcontainer.html)). Android's Back gesture is an inward swipe from the left or right edge, and games should exclude areas from it only when necessary ([gesture navigation](https://developer.android.com/develop/ui/views/touch-and-input/gestures/gesturenav)). That page gives no width for the zone, so the 56 u are our estimate.

**Assumptions**

| Assumption | Checked by |
| --- | --- |
| The engine cancels the press of a button when its list starts to scroll | First row of *Validation*. Otherwise the list compares the distance itself |
| The deadzone is measured in units and not in pixels of the display | Same test, and DV-06 |
| 48 u is 21 to 27 dp on phones from 320 to 411 dp wide: large enough to be intended, small enough to be quick | Trial on the reference device |
