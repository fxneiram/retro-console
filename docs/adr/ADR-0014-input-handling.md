# ADR-0014: Touch through the interface of the engine, without an input manager

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #17
- **Requirements:** NFR-ACC-007, FR-NAV-005, FR-GAME-003, FR-GAME-009, NFR-COMPAT-003

## Context

The shell uses taps and one kind of scroll. Each game uses one of three gestures and passes them to its rules as integers ([common rules](../games/common-rules.md#rules-and-view)). The [gestures](../design/interactions.md#gestures) are fixed. Keyboard, gamepad and sensors are out of scope.

## Problem

By which route does a touch reach a button or a game, who blocks it during a pause or a change of screen, and does this need a component of its own?

## Verified facts (2026-12-22, Godot 4.7.2 source)

- An event goes first to `_input`, then to the interface (`_gui_input`), then to `_unhandled_input`. Each step runs only if no earlier one handled the event. ([viewport.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/main/viewport.cpp))
- A touch belongs to the control under the finger at the press. That control receives its movement and its end, also outside its area, with positions in its own coordinates. A control that may not process receives nothing. (Same file)
- For the **first** finger the engine also creates mouse events, and sends them before the touch. Buttons understand both forms and act once; other fingers reach them as touches only. ([input.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/input/input.cpp), [base_button.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/gui/base_button.cpp))
- `ScrollContainer` listens to the mouse form only and starts when the movement is **greater** than `scroll_deadzone`. ([scroll_container.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/gui/scroll_container.cpp))
- When Android cancels a gesture, every touch ends with `canceled` = true. ([android_input_handler.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/android_input_handler.cpp))
- By default, buffered events are delivered once per frame, not before each physics tick. ([ProjectSettings](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/ProjectSettings.xml), `agile_event_flushing`)

## Options considered

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. `_gui_input` for everything touched** | Local coordinates at any scale; order, covering, pause and disabled screens are handled by the engine; no code for the shell | Every decoration must be set to ignore touches |
| B. `_unhandled_input` in games | Not disturbed by other controls | Positions of the window, to be converted by each game; touches outside the playfield arrive too |
| C. `InputMap` actions | Good for keys and gamepads | An action has no position; touches would have to be translated into actions first. Nothing in the MVP uses a key |
| D. `TouchScreenButton` | Made for touch | Not a `Control`: no layout, theme or common blocking |
| E. An `InputManager` service that recognizes gestures and sends signals | One place | Global state that outlives pauses and scenes, which is the usual cause of stuck touches; it would have to know which screen is active, as the engine already does |

For the gestures of the games:

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **F. One small object, `GameTouch`, created by each game instance** | Same thresholds and same encoding everywhere; tested once without a scene; disappears with the run | One more type in `contract/` |
| G. Each game recognizes its own gestures | No shared type | Five copies of the difficult cases: second finger, cancel, pause |

## Decision

1. **No input manager, no Autoload, no `InputMap` action.**
2. Shell and session use the engine's controls. A game reads touches only in `_gui_input` of its root.
3. Games pass every event to their own `GameTouch` (F), which returns encoded actions once per tick.
4. Blocking uses three means of the engine and no flag of our own beyond `Screen.accepts_input`: `mouse_behavior_recursive` for a screen, `ModalBlocker` for what lies below a modal, and the paused tree for the game.
5. Nothing in the app uses `_input`, `_unhandled_input`, `_shortcut_input` or the `Input` singleton.
6. No control takes the keyboard focus. Back does not pass through this route; `App` receives it as a [notification](../architecture/game-lifecycle.md#back).
7. Several fingers: only *press* games accept each of them; a swipe, a drag and a held press follow the first finger.

The rules, types and numbers are in [input](../architecture/contracts.md#input).

## Rationale

The engine already knows which control is on top, which one may process and which one a finger belongs to. A manager would repeat that knowledge and could disagree with it. What the engine does not offer is the recognition of a swipe and the forgetting of a held touch, and that is exactly what `GameTouch` contains.

Accepting each finger in *press* games corrects the first version of the interactions document. A person who taps with two thumbs often lowers the second before lifting the first. Ignoring that tap would look like a fault, most of all in a game of reaction. Every action still needs only one finger.

## Consequences

- Coordinates need no conversion, neither for the scale of the playfield nor for the [screen effects](ADR-0013-screen-effects-and-renderer.md), which do not move the image.
- `scroll_deadzone` is 23, so that a movement of 24 u scrolls.
- Controls inside a list must let touches pass to the list, or it does not scroll.
- After a touch, a button stays in the state *hover*; its look must equal *normal*.
- A second finger can press the pause button while the first one plays.

## Risks

- A forgotten decoration that stops touches makes part of a playfield dead. CT-19 finds it.
- The behaviour was observed on Linux with simulated touches. The first device test shows whether Android's order of events differs.
- With two gestures in one game this design would need an extension. No planned game needs it.

## Validation requirements

- FW-04 and FW-09 of [ADR-0011](ADR-0011-test-framework.md#validation-requirements), contract tests CT-11, CT-12, CT-19 and CT-20, and the unit cases in [input](../architecture/contracts.md#validation-of-input).
- Automated search for the names in point 5, in `focus_mode` and in `InputMap`.

## Evidence

**Observed, 2026-12-22**, with the official 4.7.2 Linux build in a disposable project outside this repository, with simulated touches, on a virtual display and with `--headless`:

- One tap under a full-screen `ColorRect` that ignores touches gave one `pressed`. A cancelled touch and a finger that left the button gave none.
- With one finger held on the playfield, a tap of a second one on another button gave one `pressed`.
- A playfield scaled to 0.9 received exact local positions, and received the movement after the finger had left it.
- A press during the pause did not reach the game, but the **movement and the end of that finger did** after the pause. A new game instance under a held finger also received its movement. `GameTouch` must therefore ignore fingers whose press it has not seen.
- Two fingers on two buttons, where the first `pressed` disabled the screen: the second gave none.
- A finger lifted over a button that had appeared below it gave none.
- In a list, a button with the default mouse filter prevented scrolling; with *Pass*, dead zones of 24 and 23 started to scroll at 25 u and 24 u.
- A trial of `GameTouch` gave the results listed as unit cases.
- With `--headless` the window measures 64 × 64 pixels. Simulated touches missed every control until the test had set the size of the window.

**Not observed:** any Android device.
