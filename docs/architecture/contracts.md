# Contracts between components

- **Issues:** #13; #17 for input
- **Decisions:** [ADR-0005](../adr/ADR-0005-game-contract.md), [ADR-0014](../adr/ADR-0014-input-handling.md)
- **Behaviour:** [game lifecycle](game-lifecycle.md)

Code blocks show signatures to be implemented as written. They are contract illustrations, not product code.

## Game contract

```gdscript
@abstract
class_name MiniGame
extends Control

signal score_changed(score: int)
signal status_changed(label_key: StringName, value: String)
signal sound_requested(cue: StringName)
signal finished(result: GameResult)
signal failed(error: GameError)

@abstract func setup(context: GameContext) -> void
@abstract func start() -> void

func on_pause() -> void:
	pass

func on_resume() -> void:
	pass

func debug_snapshot() -> Dictionary:   # tests only
	return {}
```

### Methods

Only `GameSession` calls them, except the last. Conditions are in [lifecycle operations](game-lifecycle.md#lifecycle-operations).

| Method | Required | Called |
| --- | --- | --- |
| `setup` | Yes | Once, before the instance enters the tree |
| `start` | Yes | At most once |
| `on_pause` | No | Once for each freeze of a started run |
| `on_resume` | No | Once for each resume after an `on_pause` |
| `debug_snapshot` | Yes, checked by CT-10 | By tests only. Returns every value that affects the rules or the score |

### Signals

| Signal | Meaning | Rules |
| --- | --- | --- |
| `score_changed` | The current total, not a difference | 0 to 9,999,999; emitted when the value changes |
| `status_changed` | One secondary value for the centre of the HUD, such as time left | `label_key` is a translation key of the game, with at most 12 characters in each language; `value` has at most 10 characters and no words. Optional. The session draws it |
| `sound_requested` | A sound effect should play now | `cue` is a name that the game's definition declares in `sound_cues` ([data models](data-models.md#gamedefinition-resource), [audio](../services/audio.md#cues-of-games)) |
| `finished` | The run ended by its rules | Once. The score equals the last `score_changed`, or 0 |
| `failed` | The run cannot continue | Once, instead of `finished` |

### Values

```gdscript
class_name GameContext
extends RefCounted

var run_seed: int          # source of all randomness of the rules
var reduced_motion: bool   # true when screen effects are "reduced" or "off"
```

The session creates it for each run. It may change `reduced_motion` only while the run is frozen. The game reads it and never writes it.

| Type | Fields used by this contract | Full definition |
| --- | --- | --- |
| `GameResult` (`RefCounted`) | `score: int`; `details: Array[ResultDetail]`, 0 to 3 entries, each with `label_key: StringName` and `value: String` | [Data models](data-models.md#gameresult-and-resultdetail-refcounted) |
| `GameError` (`RefCounted`) | `code: StringName`; `message: String`, for diagnostics only, never shown. A game's own codes begin with `game_` | [Data models](data-models.md#gameerror-refcounted) |

A result is **valid** when it is not null, the score is between 0 and 9,999,999, there are at most three details, and each is not null and has a non-empty label key and value. Anything else is a failure with code `invalid_result`.

### What a game may use

| Allowed | Not allowed | Reason |
| --- | --- | --- |
| Its own nodes, scenes and resources; shared read-only assets | Any service, `Shell`, `GameSession`, or a lookup above its own root | FR-REC-004, FR-ADS-006 |
| Ticks of `_physics_process` for the rules ([common rules](../games/common-rules.md#time)); for decoration also `Timer` nodes, `create_tween()` of its own nodes, `delta` and `Engine.get_physics_interpolation_fraction()` for drawing between steps (the only `Engine` call; added by #55) | `SceneTree.create_timer`, `SceneTree.create_tween`, the system clock | They ignore the pause or outlive the game |
| One `RandomNumberGenerator` seeded with `run_seed` for the rules, and a separate one for decoration ([common rules](../games/common-rules.md#generators)) | `randi`, `randf`, `randomize`, `Array.shuffle`, `Array.pick_random` | Not reproducible (FR-GAME-009) |
| `preload` of its own scripts; assets named in its scenes and resources | `preload` or `load` of anything else | A preloaded asset stays in memory for the whole process ([ADR-0007](../adr/ADR-0007-game-loading.md)) |
| Memory only | Threads, files, `user://`, network | Nothing to end when the run is discarded; FR-DIAG-002 |
| `_gui_input` of its root, passed to one [`GameTouch`](#gametouch) | `_input`, `_unhandled_input`, the `Input` singleton, `InputMap`, any other recognition of gestures | [Input](#input) |
| `sound_requested` | Its own audio players, `AudioServer` | Levels and pause belong to [`AudioService`](../services/audio.md) |
| Collisions calculated by its own rules ([common rules](../games/common-rules.md#numbers)) | Physics bodies, areas and queries; `SceneTree.paused`, `process_mode`, `Engine.time_scale`, project or window settings | Not exactly reproducible; owned by the session or fixed |
| Logical coordinates 672 × 960 | The display size or safe area | Equal conditions on every device |
| `tr()` and automatic translation of its own keys | Text inside code | FR-LOC-001 |

### Why a game cannot write records or show ads

The only objects a game receives are its `GameContext`, which holds two plain values, and whatever it instantiates itself. No signal of the contract mentions a record or an ad, and no signal returns a value. The list above is enforced by an automated search of the games directory for the names of the service classes and for the forbidden calls.

## Input

Decision and evidence: [ADR-0014](../adr/ADR-0014-input-handling.md). Gestures and thresholds: [interactions](../design/interactions.md#gestures).

### Path of a touch

```text
Android → engine → for the first finger also mouse events, sent before the touch
  1. _input              read only by GameSession, to reset its idle count; never handled
  2. _gui_input          topmost control under the finger that does not ignore touches
                         controls of the shell, or the root of the game
  3. _unhandled_input    not used by the app; the event is dropped
```

The control that receives the press also receives the movement and the end of that finger, wherever it goes. Positions are in the units of that control: a game sees its 672 × 960 u, whatever the scale of the playfield.

### Rules for nodes

| Node | `mouse_filter` |
| --- | --- |
| Root of a game | *Stop* |
| **Everything inside a game**, `EffectRect`, `Background`, `CountdownView`, `RunOverView`, labels, images, layout containers and roots that only place other nodes | *Ignore* |
| Buttons | *Stop* |
| Buttons and selectors **inside a list**, and the containers between them and the list | *Pass*; with *Stop* the list cannot be scrolled from them |
| `ModalBlocker`, visible only with a modal | *Stop* |

- Every control has `focus_mode` = *None*, so a keyboard connected to the phone activates nothing.
- Every `ScrollContainer` has `scroll_deadzone` = 23: the engine scrolls when the movement is greater, so 24 u scrolls.
- Project settings: `input_devices/pointing/emulate_mouse_from_touch` = true, the default, needed by lists; `emulate_touch_from_mouse` = true, so that a mouse plays the games during development and on Android devices that have one. A button still acts once.

### Blocking and held touches

| Situation | What stops new touches | A finger that is already down |
| --- | --- | --- |
| Screen that does not accept input yet, or no longer | `mouse_behavior_recursive` = *Disabled* on the `Screen` | Its release does nothing. A button acts only if it received the press **and** the release |
| Loading, dialog | `ModalBlocker` | As above |
| Cover, session screen, change of screen | What lies below is hidden or freed | Its release over the new screen does nothing |
| Pause, countdown | The tree is paused, and a paused control receives no event | `on_pause` calls `GameTouch.forget()`. The finger is ignored until it is lifted and pressed again |
| *Restart*, *Play again* | A new instance with a new `GameTouch` | Unknown to it, therefore ignored |
| Run ended, ad, home, notification shade, Android's Back gesture | As pause, or the instance is freed | Android may cancel the touch: `canceled` ends it without a tap |
| Two buttons released in the same frame | The first one disables the screen | The second does nothing (FR-NAV-005) |

There is no other lock and no timer, except the 0.5 s guard of *Result*.

### `GameTouch`

One object for each game instance, in `contract/`. It has no node and no signal, so it is tested without a scene.

```gdscript
class_name GameTouch
extends RefCounted

enum Gesture { PRESS, SWIPE, DRAG }
enum Kind { PRESS = 1, SWIPE = 2, DRAG = 3, RELEASE = 4 }
enum Direction { UP, RIGHT, DOWN, LEFT }

func _init(gesture: Gesture, report_release: bool = false) -> void
func handle(event: InputEvent) -> void        # from _gui_input; ignores mouse events
func take_actions() -> PackedInt32Array       # once per tick, before step(); empties the list
func forget() -> void                         # from on_pause

static func encode(kind: Kind, a: int, b: int) -> int
static func kind_of(action: int) -> int
static func a_of(action: int) -> int
static func b_of(action: int) -> int
static func swipe_direction(from: Vector2i, to: Vector2i) -> int   # Direction, or -1
```

**Actions.** `action = kind << 22 | a << 11 | b`, with `a` and `b` from 0 to 2047.

| Kind | `a` | `b` | Example |
| --- | --- | --- | --- |
| PRESS | x, 0 to 671 | y, 0 to 959 | (100, 200) = 4,399,304 |
| SWIPE | Direction, 0 to 3 | 0 | Left = 8,394,752 |
| DRAG | Movement in x + 1024 | Movement in y + 1024 | (−5, +12) = 14,670,860 |
| RELEASE | 0 | 0 | 16,777,216 |

The rules of a game turn a position into a cell or a movement into subunits themselves, so that this is part of the replay.

**Behaviour**

1. Positions are rounded down to whole units. That of a PRESS is limited to the playfield.
2. **PRESS without `report_release`:** each press of any finger adds one action at once. Nothing is remembered, so there is nothing to forget except actions not yet taken.
3. **All other cases follow one finger:** the one pressed while no other known finger is down. The rest are ignored, and a new touch begins only when all known fingers are lifted. A finger whose press was not seen does not exist, whatever arrives from it.
4. **SWIPE:** at every movement, the direction from the start is examined; the first valid one is added, once for each touch. `swipe_direction` is valid if the longer distance is at least 48 and `2 × longer ≥ 3 × shorter`.
5. **DRAG:** the movements of a tick are joined into one action, the difference between the rounded positions, so no fraction is lost. Without movement there is no action. Each part is limited to ±1023.
6. **`report_release`:** the end of the followed touch, also when cancelled, adds RELEASE after its last movement. It is for games in which holding matters.
7. **`forget`** drops actions not yet taken and all known fingers. If the followed touch had already been passed to the rules and `report_release` is on, it leaves exactly one RELEASE, so that the rules do not believe that a finger is still down.

**Use in a game**

```text
_gui_input(event):       touch.handle(event)
_physics_process(_):     rules.step(touch.take_actions())
on_pause():              touch.forget()
```

Several ticks in one frame: the first receives all actions, the others none. Android delivers touches once per frame, before the ticks; `agile_event_flushing` stays off.

### Validation of input

| Case for `GameTouch` (unit) | Expected |
| --- | --- |
| Encoding of the four examples, and back | The numbers above |
| `swipe_direction` from (0, 0) to (47, 0), (48, 0), (48, 32), (48, 33), (0, −48), (0, 48), (−48, 0) | −1, right, right, −1, up, down, left |
| PRESS, two fingers down | Two actions |
| SWIPE: finger 0 and 1 down, 1 moves 200, 0 moves 50 to the right and then down, 0 up, 2 down and moves, all up, 5 down and moves 60 down | Right, down |
| DRAG from (100.9, 100.9) to (101.1, 99.9) to (110.5, 99) in one tick; then to (109.9, 99) | (10, −1); then (−1, 0) |
| DRAG with release: taken, then `forget`; then movement and end of the old finger | One RELEASE; then nothing |
| Press with release, `forget` before it was taken | Nothing |
| Cancelled touch, with `report_release` | RELEASE; no PRESS, SWIPE or DRAG that had not happened |

The behaviour of nodes is covered by FW-04, FW-09, CT-11, CT-12, CT-19, CT-20 and the scene tests of [navigation](scene-architecture.md#validation).

## Session contract with `Shell`

The signals and methods of `GameSession` are in [scene architecture](scene-architecture.md#gamesession). `GameSession` guarantees that it emits exactly one of `closed` and `failed`, once, and nothing after it.

## What `GameSession` needs from the services

The full signatures are in the linked documents. These are the minimum semantics that the lifecycle relies on.

| Service | Needed | Issue |
| --- | --- | --- |
| `Records` | `submit(game_id, score) -> RecordView`; `best(game_id) -> int` ([data models](data-models.md#records)) | #14, #20 |
| `AdsService` | `run_finished() -> bool`, `show_ad() -> bool`, signal `ad_finished()` ([advertising](../services/advertising.md#adsservice)) | #22 |
| `AudioService` | `play_cue`, `set_music`, `open_game`, `play_game_cue`, `stop_game_cues`, `close_game` ([audio](../services/audio.md#interface)) | #19 |
| `Diagnostics` | `run_ended(game_id, outcome)`, `replay_chosen(game_id)`, `record_error(code, message)` ([diagnostics](../services/diagnostics.md#interface)) | #23 |
| `Settings` | `reduced_motion() -> bool` ([data models](data-models.md#settings)) | #14 |
| `SeedSource` | `next_seed() -> int`, once for each run; replaceable in tests ([common rules](../games/common-rules.md#source-of-seeds)) | #26 |

## Contract tests

One suite receives each `GameDefinition` as a parameter and runs all tests without exceptions (FR-GAME-008). The instance is added to a `PAUSABLE` parent of 672 × 960, and an engine error fails the test by itself ([testing strategy](../testing/strategy.md#controlled-conditions)). *Driver*: each game's specification supplies a scripted input sequence, with a tick for each input, that ends a run with a given seed.

- **Where.** `tests/contract/test_game_contract.gd` receives every line of `GameList` and two fake contract games in `tests/fakes/` (a *drag* and a *press* variant of one small game), which prove the suite before a real game exists. The driver of a game is `tests/games/<id>/driver.gd`; it extends `GameDriver` (`tests/games/game_driver.gd`), states the gesture and release option of the game's `GameTouch`, and gives the touches of each tick, recorded or computed from the snapshot of the previous tick.
- **Observing actions.** The suite sees only signals and `debug_snapshot()`. CT-11 and CT-20 therefore compare the snapshot of every tick with a reference run that sends touches giving the expected actions: for CT-11 the same touch lifted before the tick at which the other run was frozen; for CT-20 no second finger, or, in a *press* game, a tap alone at the same tick and place. A *press* game uses the gesture PRESS without `report_release`.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| CT-01 | Game scene loaded | Instantiate | The root is a `MiniGame` and its size is 672 × 960 |
| CT-02 | New instance, tree paused | `setup`, add to the tree, wait 3 frames | No engine error; no signal except at most `status_changed` |
| CT-03 | Initialized, not started | Unpause the tree for 60 physics frames without `start` | No signal is emitted and no `finished` occurs |
| CT-04 | Initialized | Free it without `start` | No engine error and no orphan node |
| CT-05 | Initialized | `start`, unpause, 60 physics frames | No engine error |
| CT-06 | Initialized | `start` | Neither `finished` nor `failed` is emitted inside the call |
| CT-07 | Running | Run the driver to the end | `finished` exactly once, with a valid result |
| CT-08 | As CT-07 | Compare | The result's score equals the last `score_changed`, or 0 if there was none |
| CT-09 | As CT-07 | 60 more frames unpaused | No further signal |
| CT-10 | Running | Pause the tree, `on_pause`, wait 120 frames | No signal is emitted; the state snapshot is equal before and after |
| CT-11 | Running, touch held | Pause, `on_pause`, release while paused, `on_resume`, unpause | No action results from the old touch, except the one RELEASE of a game that [reports it](#gametouch) |
| CT-12 | Same seed and driver | One run without a pause and one with three pauses, at ticks without a held finger | Equal scores and equal details |
| CT-13 | Same seed and driver | Two runs in two instances | Equal scores and equal details |
| CT-14 | Running | Free the instance in the middle of the run | No engine error, no orphan node, no later signal |
| CT-15 | Running, `reduced_motion` changed during a pause | Resume and finish | Same score as without the change |
| CT-16 | Each language | Read every key used by the contract signals | A text exists and respects the length limits |
| CT-17 | Running | Record every `sound_requested` | Each cue is declared in the definition |
| CT-18 | Game source files | Search for forbidden names | None is found |
| CT-19 | Running, at the start and at the end of the driver | Look for a control inside the game, also created at run time, whose mouse filter is not *Ignore*; press the centre and the four corners | None; the root receives the five presses |
| CT-20 | Running, the first finger held | A second finger is pressed, moved and lifted | In a *press* game, one PRESS; in any other, nothing |

For CT-10 the snapshot is the value of `debug_snapshot()`. The suite fails if a game leaves it empty.
