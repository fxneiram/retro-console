# Contracts between components

- **Issue:** #13. #17 adds the input section.
- **Decision:** [ADR-0005](../adr/ADR-0005-game-contract.md)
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
| `sound_requested` | A sound effect should play now | `cue` is a name that the game's definition declares in `sound_cues` ([data models](data-models.md#gamedefinition-resource), #19) |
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
| Ticks of `_physics_process` for the rules ([common rules](../games/common-rules.md#time)); for decoration also `Timer` nodes, `create_tween()` of its own nodes and `delta` | `SceneTree.create_timer`, `SceneTree.create_tween`, the system clock | They ignore the pause or outlive the game |
| One `RandomNumberGenerator` seeded with `run_seed` for the rules, and a separate one for decoration ([common rules](../games/common-rules.md#generators)) | `randi`, `randf`, `randomize`, `Array.shuffle`, `Array.pick_random` | Not reproducible (FR-GAME-009) |
| `preload` of its own scripts; assets named in its scenes and resources | `preload` or `load` of anything else | A preloaded asset stays in memory for the whole process ([ADR-0007](../adr/ADR-0007-game-loading.md)) |
| Memory only | Threads, files, `user://`, network | Nothing to end when the run is discarded; FR-DIAG-002 |
| `sound_requested` | Its own audio players, `AudioServer` | Levels and pause belong to `AudioService` (#19) |
| Collisions calculated by its own rules ([common rules](../games/common-rules.md#numbers)) | Physics bodies, areas and queries; `SceneTree.paused`, `process_mode`, `Engine.time_scale`, project or window settings | Not exactly reproducible; owned by the session or fixed |
| Logical coordinates 672 × 960 | The display size or safe area | Equal conditions on every device |
| `tr()` and automatic translation of its own keys | Text inside code | FR-LOC-001 |

### Why a game cannot write records or show ads

The only objects a game receives are its `GameContext`, which holds two plain values, and whatever it instantiates itself. No signal of the contract mentions a record or an ad, and no signal returns a value. The list above is enforced by an automated search of the games directory for the names of the service classes and for the forbidden calls.

## Session contract with `Shell`

The signals and methods of `GameSession` are in [scene architecture](scene-architecture.md#gamesession). `GameSession` guarantees that it emits exactly one of `closed` and `failed`, once, and nothing after it.

## What `GameSession` needs from the services

Final signatures belong to the issue shown. These are the minimum semantics that the lifecycle relies on.

| Service | Needed | Issue |
| --- | --- | --- |
| `Records` | `submit(game_id, score) -> RecordView`; `best(game_id) -> int` ([data models](data-models.md#records)) | #14, #20 |
| `AdsService` | `run_finished() -> bool`, `show_ad() -> bool`, signal `ad_finished()` ([advertising](../services/advertising.md#adsservice)) | #22 |
| `AudioService` | Play a cue; learn that a run is frozen, resumed or over | #19 |
| `Diagnostics` | `run_ended(game_id, outcome)`, `replay_chosen(game_id)`, `record_error(code, message)` ([diagnostics](../services/diagnostics.md#interface)) | #23 |
| `Settings` | `reduced_motion() -> bool` ([data models](data-models.md#settings)) | #14 |
| `SeedSource` | `next_seed() -> int`, once for each run; replaceable in tests ([common rules](../games/common-rules.md#source-of-seeds)) | #26 |

## Contract tests

One suite receives each `GameDefinition` as a parameter and runs all tests without exceptions (FR-GAME-008). The instance is added to a `PAUSABLE` parent of 672 × 960, and an engine error fails the test by itself ([testing strategy](../testing/strategy.md#controlled-conditions)). *Driver*: each game's specification supplies a scripted input sequence, with a tick for each input, that ends a run with a given seed.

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
| CT-11 | Running, touch held | Pause, `on_pause`, release while paused, `on_resume`, unpause | No action results from the old touch |
| CT-12 | Same seed and driver | One run without a pause and one with three pauses | Equal scores and equal details |
| CT-13 | Same seed and driver | Two runs in two instances | Equal scores and equal details |
| CT-14 | Running | Free the instance in the middle of the run | No engine error, no orphan node, no later signal |
| CT-15 | Running, `reduced_motion` changed during a pause | Resume and finish | Same score as without the change |
| CT-16 | Each language | Read every key used by the contract signals | A text exists and respects the length limits |
| CT-17 | Running | Record every `sound_requested` | Each cue is declared in the definition |
| CT-18 | Game source files | Search for forbidden names | None is found |

For CT-10 the snapshot is the value of `debug_snapshot()`. The suite fails if a game leaves it empty.
