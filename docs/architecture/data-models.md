# Data models and state ownership

- **Issue:** #14
- **Depends on:** [contracts](contracts.md), [game lifecycle](game-lifecycle.md), [component responsibilities](component-responsibilities.md)
- **Used by:** [game loading](game-loading.md), [persistence](../services/persistence.md) (files), #22 (ads), #23 (diagnostics), #26 (seeds)

This document defines every structure that crosses a component boundary and the single owner of each piece of state. Code blocks are contract illustrations, not product code. **(H)** marks a project hypothesis.

## Which kind of object

| Kind | Used for | Reason |
| --- | --- | --- |
| Custom `Resource` | Data written by developers and shipped with the app: `GameDefinition` | Typed, editable in the inspector, loaded by the engine |
| Typed `RefCounted` class | Data created at run time and passed between components | Fields are checked by the compiler; freed when the last reference goes |
| Enumeration or plain value | A single choice or number | No object is needed |
| `Dictionary` | Only at the file boundary, inside `LocalStore`, `Settings`, `Records` and `Diagnostics`; and `debug_snapshot()` in tests | A misspelt key is not detected, so no `Dictionary` crosses any other boundary |

User data is never stored as a `Resource` ([ADR-0008](../adr/ADR-0008-persistence-format.md)).

### General rules

1. **Objects are written once.** The creator fills all fields before it hands the object over; afterwards nobody changes them. GDScript cannot enforce this, so reviews and CT-13 cover it. The only exception is `GameContext.reduced_motion` ([contracts](contracts.md#values)).
2. `RefCounted` types take their fields in the constructor, in the order of the tables below.
3. An **identifier** (game ID, error code, cue name) matches `^[a-z][a-z0-9_]{0,31}$`.
4. A **text key** is a non-empty `StringName` with a value in every [active language](project-structure.md#languages).
5. "Required" means that the owner rejects the object without it. Optional fields state their default.

## Charter models and where they went

| Charter model | Result |
| --- | --- |
| GameDefinition | `GameDefinition` |
| GameMetadata | Merged into `GameDefinition`. It names the scene by path and does not load it, so there is nothing to gain from a second type |
| GameSession | The scene `GameSession`. Its fields are listed below; there is no separate data object, because nothing outside may read them |
| GameState | `GameSession.State`, an enumeration. The inner state of each game belongs to that game (#27 to #31) |
| GameResult | `GameResult` with `ResultDetail` |
| LocalSettings | The typed properties of the `Settings` service |
| LocalRecords | The private contents of the `Records` service, read through `RecordView` or `best()` |
| AdRequest | No type. There is one ad position, so `AdsService.show_ad()` needs no argument; everything the policy needs is state of `AdsService` |
| Error representation | `GameError`, plus a success value for storage |

## Models

### `GameDefinition` (`Resource`)

One file per game. Read-only at run time. Written by the game's developer; validated and kept by `GameRegistry`.

| Field | Type | Required | Validation | Default |
| --- | --- | --- | --- | --- |
| `id` | `StringName` | Yes | Identifier; unique in the registry; never changed after release, because records use it | none |
| `title` | `String` | Yes | 1 to 13 characters; a proper name, not translated | none |
| `genre_key` | `StringName` | Yes | Text key; text at most 16 characters | none |
| `goal_key` | `StringName` | Yes | Text key; one sentence, at most 90 characters | none |
| `controls_key` | `StringName` | Yes | As `goal_key` | none |
| `icon` | `Texture2D` | Yes | Not null; [480 × 480 px](../design/visual-system.md#game-icons-and-art) | none |
| `scene_path` | `String` | Yes | `res://` path ending in `.tscn`; the resource exists | none |
| `sound_cues` | `Array[StringName]` | No | Identifiers, no duplicates, at most 16 (H) | empty |

- The lengths follow from the [text budget](../design/screens.md#text-fitting): 320 u at 40 u allows 13 characters, and at 32 u allows 16.
- `scene_path` is declared with `@export_file_path`. A `PackedScene` field would load the whole game together with the library.
- `sound_cues` holds names only. A cue finds its file [by its name](../services/audio.md#cues-of-games).
- **What is checked when.** At start-up `GameRegistry` checks everything that costs no loading: identifiers, uniqueness, empty fields, title length, icon and the existence of the scene. Text lengths, the presence of translations and the type of the scene's root are checked by automated tests. A failure at start-up excludes the entry (FR-LIB-005).

### `GameContext` (`RefCounted`)

Defined in [contracts](contracts.md#values).

| Field | Type | Required | Validation | Mutable |
| --- | --- | --- | --- | --- |
| `run_seed` | `int` | Yes | 0 to 4,294,967,295 ([source](../games/common-rules.md#source-of-seeds)) | No |
| `reduced_motion` | `bool` | Yes | none | By `GameSession`, only while frozen |

### `GameResult` and `ResultDetail` (`RefCounted`)

Created by the game, validated by `GameSession`, shown by `ResultScreen`, then released. Never stored.

| Type | Field | Type of field | Required | Validation | Default |
| --- | --- | --- | --- | --- | --- |
| `GameResult` | `score` | `int` | Yes | 0 to `GameResult.MAX_SCORE`, the constant 9,999,999 | none |
| `GameResult` | `details` | `Array[ResultDetail]` | No | At most 3, none null | empty |
| `ResultDetail` | `label_key` | `StringName` | Yes | Text key; text at most 22 characters | none |
| `ResultDetail` | `value` | `String` | Yes | 1 to 10 characters: digits, spaces and unit symbols such as `%` or `ms`; no words and no decimal separator, which differs between languages | none |

`GameSession` checks for null, the score range, the number of details and empty fields. The rest is checked by CT-16. A failed check gives `invalid_result`.

### `RecordView` (`RefCounted`)

What `Records` answers after a run. Created by `Records`, used by `ResultScreen`.

| Field | Type | Meaning |
| --- | --- | --- |
| `best` | `int` | Best after this run, or `Records.NO_RECORD` |
| `is_new` | `bool` | This run set the record |

`Records.NO_RECORD` is the constant `-1`. Every place that shows a record compares with it and shows "No record yet"; 0 is never shown as a record. A first run of 0 points therefore leaves "No record yet".

### `GameError` (`RefCounted`)

Any failure that prevents opening a game or ends a run.

| Field | Type | Required | Validation |
| --- | --- | --- | --- |
| `code` | `StringName` | Yes | A code from the table below |
| `message` | `String` | No, default empty | At most 200 characters, longer text is cut; English; for diagnostics only; no user data |

| Code | Raised by | Condition | User sees |
| --- | --- | --- | --- |
| `load_failed` | `GameLoader` | The scene cannot be loaded or is not a scene | ES-04 |
| `contract` | `GameSession` | The root is not a `MiniGame` | ES-04 or ES-05 |
| `invalid_result` | `GameSession` | A result fails validation | ES-05 |
| `game_…` | A game, through `failed` | Listed in that game's specification | ES-04 or ES-05 |

These codes are recorded only and never reach the user as an error of a game:

| Code | Recorded by | Condition |
| --- | --- | --- |
| `illegal_event` | `GameSession` | An *illegal* cell of the [state table](game-lifecycle.md#state-and-event-table) |
| `registry_entry` | `App`, from the list kept by `GameRegistry` | An entry was excluded |
| `storage_read`, `storage_write` | `LocalStore` reports; `App` records | A stored document was damaged, locked, or could not be written or erased ([when](../services/persistence.md#reading)). ES-06 is shown separately |

Errors are values, never exceptions, because GDScript has none. The recorder always calls `Diagnostics.record_error(code, message)`. Advertising failures are outcomes of `AdsService`, not errors ([advertising](../services/advertising.md)). The handling of each category is in [game lifecycle](game-lifecycle.md#errors).

### Advertising types

`AdProvider.ConsentStatus` and `AdPolicy.Decision` are enumerations defined in [advertising](../services/advertising.md). No other component uses them.

### `AppServices` (`RefCounted`)

A holder without logic ([ADR-0004](../adr/ADR-0004-scene-architecture.md#the-service-bundle)). Created and filled once by `App`; every field is required.

`local_store: LocalStore`, `settings: Settings`, `records: Records`, `diagnostics: Diagnostics`, `audio: AudioService`, `ads: AdsService`, `registry: GameRegistry`, `seeds: SeedSource` ([common rules](../games/common-rules.md#source-of-seeds)). `Shell` uses `local_store` only to hear about storage failures.

## Services that hold stored data

### `Settings`

```gdscript
class_name Settings
extends RefCounted

enum ScreenEffects { FULL, REDUCED, OFF }

signal changed(field: StringName)   # name of the property

var music_level: int
var effects_level: int
var screen_effects: ScreenEffects
var language: StringName
var languages: Array[StringName]     # active languages, given at creation; read-only, not stored

func reduced_motion() -> bool       # screen_effects != FULL
```

| Property | Stored key and form | Valid | Default |
| --- | --- | --- | --- |
| `music_level` | `music_level`, integer | 0 to 10 | 6 (H) |
| `effects_level` | `effects_level`, integer | 0 to 10 | 8 (H) |
| `screen_effects` | `screen_effects`, text | `full`, `reduced`, `off` | `full` |
| `language` | `language`, text | `auto` or an [active language](project-structure.md#languages) | `auto` |

- Assigning a different valid value updates it, saves the document and emits `changed`, in that order. Assigning the same value does nothing.
- Assigning an invalid value is a programming fault: it is ignored, and stops a debug build with an assertion.
- An invalid or missing **stored** value takes its default without affecting the others (FR-SET-004), and nothing is written until the next change.
- `screen_effects` is stored as text so that reordering the enumeration cannot change its meaning.
- With one active language nothing changes this property. A stored language that is not active counts as invalid and becomes `auto`.
- `Settings` only stores *auto*. `App` resolves it to a language (FR-LOC-002).

### `Records`

```gdscript
class_name Records
extends RefCounted

const NO_RECORD: int = -1

signal changed()

func best(game_id: StringName) -> int
func submit(game_id: StringName, score: int) -> RecordView
func erase_all() -> bool            # false: erased in memory only
```

| Stored item | Form | Valid |
| --- | --- | --- |
| `best` | One entry per game: game ID to integer | Key: identifier. Value: 1 to 9,999,999 |

- A score is a new record if it is greater than `max(best, 0)`. This covers all of FR-REC-003.
- For a new record, `submit` updates memory, saves and emits `changed`, in that order. Otherwise it changes and writes nothing. Both return a `RecordView`. It never fails: if saving fails, the value stays in memory and `LocalStore` reports it (FR-ERR-002). `GameSession` has already validated the score.
- An invalid stored entry is dropped alone. A valid entry for an unknown game is kept, so that a game missing from one version does not lose its record.
- `erase_all` empties memory first, then storage. `Shell` calls it and the same function of `Diagnostics` (N12); if either returns false it shows TX-09.

### Stored documents and versions

| Document | Owner | Version | Contents |
| --- | --- | --- | --- |
| `settings` | `Settings` | 1 | The four keys above |
| `records` | `Records` | 1 | `best` |
| `diagnostics` | `Diagnostics` | 1 | [Diagnostics](../services/diagnostics.md#stored-document) |

- Each document has a top-level integer `version`. Its owner defines the contents and the migration; `LocalStore` knows only names, files, the version number and the success of writing.
- They are separate so that a damaged file costs only its own data, and erasing records cannot touch settings (FR-REC-005).
- The version rises only when an older app version would misread the document. Adding an optional field does not raise it.
- **Integers:** a stored number is accepted as an integer when it has no fractional part. Godot's JSON parser returns every number as `float`, so a check for `TYPE_INT` alone would reject valid data. `LocalStore.is_integer` is the one place that does this check. All integers here are far below the limit where a `float` loses precision.
- File names, format, safe writing, recovery and migration are in [persistence](../services/persistence.md).

## State ownership

Exactly one component may change each item. "Read by" lists everyone else who sees it, always as a value or through a method.

| State | Owner | Lifetime | Read by |
| --- | --- | --- | --- |
| Valid game definitions and their order | `GameRegistry` | Process, fixed after start | `Shell`, screens, `GameSession` |
| Loads in progress and the wanted one | [`GameLoader`](game-loading.md#state) | Process | None; it emits a signal |
| Setting values | `Settings` | Stored | Screens, `App`, `AudioService`, `GameSession`, [`EffectLayer`](scene-architecture.md#effectlayer) |
| Current locale of the engine | `App` | Process | Engine |
| Best scores | `Records` | Stored | `LibraryScreen`, `GameSession` |
| Counters and recent errors | `Diagnostics` | Stored | None in the app |
| Which documents are damaged, locked or at risk; failures already reported | `LocalStore` | Process | `Shell`, `App` |
| Storage notice already shown | `Shell` | Process | None |
| Bus levels, wanted music, loaded cues, suspended or in a call | [`AudioService`](../services/audio.md) | Process | None |
| Ad readiness, frequency history, consent status | `AdsService` | Process; [never stored](../services/advertising.md#policy) | `Shell` learns that a form is pending and whether the privacy entry is needed |
| Visible base, covers, modal; last game played | `Shell` | Process | `LibraryScreen` receives the last game |
| Loaded `PackedScene` of the open game | `GameSession` | Session | None |
| `SceneTree.paused` | `GameSession` | Session | Engine |
| Session fields (next table) | `GameSession` | Session | None |
| Seed of the current run | `GameSession` | Run | The game, through `GameContext` |
| Score, rules and generator of the run | The `MiniGame` instance | Run | `GameSession` receives the score by signal |
| Displayed score and status | `Hud` | Session | None; a copy for display only |

### Fields of `GameSession`

| Field | Type | Initial | Changed when |
| --- | --- | --- | --- |
| `state` | `State`: `READY`, `PLAYING`, `COUNTDOWN`, `PAUSED`, `ENDING`, `RUN_OVER`, `AD`, `RESULT`, `CLOSED` | `READY` | The [state table](game-lifecycle.md#state-and-event-table) |
| `run_started` | `bool` | false | **prepare**, **go** |
| `any_run_started` | `bool` | false | The first **go**; `before_first_run` is its negation |
| `last_score` | `int` | 0 | **prepare**; `score_changed`. Shown on the pause screen |
| `pending_result` | `GameResult` or null | null | **latch**, **show result** |
| `pending_error` | `GameError` or null | null | **latch**, **conclude** |
| `record_view` | `RecordView` or null | null | **conclude**, **show result** |
| `has_foreground` | `bool` | true | Foreground events |
| `idle_ticks` | `int` | 0 | Each physics tick in PLAYING; 0 on **go** and on each touch. At 7200, *Idle limit elapsed* ([idle pause](game-lifecycle.md#keeping-the-screen-on)) |

Exactly one of `pending_result` and `pending_error` is set in `ENDING`; `pending_error` is null in every other state. `pending_result` is kept, together with `record_view`, through `RUN_OVER` and `AD`; both are null afterwards.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Each invalid field of a definition is detected | Unit | FR-LIB-005 |
| Results with −1, 10,000,000, four details, a null detail and an empty label are rejected | Unit | FR-GAME-010 |
| No record and 0; no record and 1; best 10 with 9, 10 and 11 | Unit | FR-REC-003 |
| Each stored setting replaced by a wrong type, an out-of-range value and nothing: only that one takes its default | Unit | FR-SET-004 |
| `6.0` is accepted as 6; `6.5` is not | Unit | FR-SET-004 |
| Restart, exit and failure leave `Records` untouched | Scene | FR-REC-002 |
| Every definition's texts exist in every active language and respect the lengths | Unit | FR-LOC-001, FR-LOC-004 |
| `Dictionary` does not appear in the signature of a public method, except `LocalStore` and `debug_snapshot` | Review | NFR-MAINT-001 |

## Verified facts (2026-12-22, Godot 4.7.2)

- JSON text has no integer type, and the engine's parser produces `float` for every number. ([JSON](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/JSON.xml), [json.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/io/json.cpp)) Also observed by running 4.7.2: `9999999` returned as `TYPE_FLOAT` and converted back exactly.
- `RefCounted` objects in a reference cycle are not freed. No model here refers back to its owner. ([RefCounted](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/RefCounted.xml))
- `@export_file_path` stores a raw path, while `@export_file` stores a UID. ([@GDScript](https://github.com/godotengine/godot/blob/4.7.2-stable/modules/gdscript/doc_classes/%40GDScript.xml))
- Loading a definition that names its scene by path does not load the scene. Observed by running 4.7.2; see [the experiment](game-loading.md#experiment).
