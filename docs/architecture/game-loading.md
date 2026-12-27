# Game registration and loading

- **Issue:** #15
- **Decisions:** [ADR-0006](../adr/ADR-0006-game-registration.md), [ADR-0007](../adr/ADR-0007-game-loading.md)
- **Depends on:** [data models](data-models.md), [scene architecture](scene-architecture.md), [game lifecycle](game-lifecycle.md)

Code blocks are contract illustrations, not product code. File locations are in [project structure](project-structure.md).

## Registration

```gdscript
class_name GameList
const DEFINITION_PATHS: Array[String] = [
	"res://games/reflex_grid/definition.tres",
	# one line per game, in library order
]

class_name GameRegistry
extends RefCounted

func load_definitions(paths: Array[String]) -> void   # once, by App
func all() -> Array[GameDefinition]                   # valid ones, in list order; read-only
func find(id: StringName) -> GameDefinition           # null if unknown
func rejected() -> Array[GameError]                   # code registry_entry, one per excluded entry
```

The library order is Reflex Grid, Memory Grid, Pixel Runner, Number Merge, Neon Dodge, Kite Gates, Fuel Lane, Double Slide (the last three added by the owner on 2026-12-26, #83).

`load_definitions` treats every path in turn:

1. Load it with `ResourceLoader.load(path)`. If the result is not a `GameDefinition`, reject the entry.
2. Check each field as [data models](data-models.md#gamedefinition-resource) requires. `ResourceLoader.exists(scene_path)` proves that the scene is present without loading it.
3. If the ID is already registered, reject the later entry.
4. Otherwise append it.

The message of a rejection contains the path and the first failed field. `App` passes the list from `rejected()` to `Diagnostics` in step 5 of the [initialization order](component-responsibilities.md#initialization-order). The user sees only that the entry is missing (ES-03), or the empty library if no entry remains (ES-02).

`LibraryScreen` and `ReadyScreen` read everything they show from the definition. Neither needs the game scene.

## Loading

```gdscript
class_name GameLoader
extends Node

signal loaded(scene: PackedScene)
signal failed(error: GameError)     # code load_failed

func start(scene_path: String) -> void
func cancel() -> void
```

`Shell` creates one `GameLoader` when it enters the tree and keeps it.

### State

| Field | Type | Meaning |
| --- | --- | --- |
| `_pending` | `Array[String]` | Paths requested from the engine and not yet collected |
| `_wanted` | `String` | The path whose result `Shell` is waiting for; empty if none |

### Behaviour

| Event | Effect |
| --- | --- |
| `start(path)`, `_wanted` empty | Set `_wanted`. If the path is not in `_pending`, request it and add it. If the engine refuses the request, do not add it; with a deferred call, clear `_wanted` and emit `failed`, provided that the path is still wanted |
| `start(path)`, `_wanted` not empty | Programming fault: ignored, and an assertion in debug builds. *Loading* cannot be entered twice |
| `cancel()` | Clear `_wanted`. `_pending` is unchanged. Without a wanted path it does nothing |
| Each frame, for each pending path | Read the status. If it is still in progress, continue. Otherwise collect with `load_threaded_get`, remove the path from `_pending`, and go to the next row |
| Collected, path is `_wanted` | Clear `_wanted`. If the result is a `PackedScene`, emit `loaded`; otherwise emit `failed` |
| Collected, path is not `_wanted` | Drop the result; it is released at once. Nothing is emitted or recorded |

- The loader processes only while `_pending` is not empty.
- No signal is emitted inside `start` or `cancel`, so `Shell` always finishes creating `LoadingPanel` first. A scene that is still in memory arrives the next time the loader processes.
- After `cancel()` no signal is emitted for that load. This is the guarantee that [scene architecture](scene-architecture.md#why-two-games-cannot-be-active) asks for.
- There is no timeout. Back always leaves *Loading*, and a local file does not wait for anything external.
- In the background Android may suspend the main loop. Polling then continues on return, as the *Interruptions* rules expect.

### Sequence

```mermaid
sequenceDiagram
    participant U as User
    participant S as Shell
    participant L as GameLoader
    participant E as ResourceLoader
    U->>S: choose game A
    S->>L: start(A)
    L->>E: load_threaded_request(A)
    U->>S: Back
    S->>L: cancel()
    Note over S: library, input restored
    U->>S: choose game B
    S->>L: start(B)
    L->>E: load_threaded_request(B)
    E-->>L: A finished
    Note over L: collected and dropped
    E-->>L: B finished
    L-->>S: loaded(scene B)
    S->>S: free LoadingPanel and library, create GameSession
```

## What can go wrong

| Fault | Detected by | Code | Result |
| --- | --- | --- | --- |
| Definition missing, damaged or incomplete | `GameRegistry` at start | `registry_entry` | Entry not shown |
| Scene file missing | `GameRegistry` at start | `registry_entry` | Entry not shown |
| Scene cannot be loaded, or the file is not a scene | `GameLoader` | `load_failed` | Library with ES-04, "This game could not be opened" (N4) |
| Root script damaged or of another class | `GameSession`, in **prepare** | `contract` | Library with ES-04 (N7) |
| Game detects a missing part in `setup` or `_ready` | The game, through `failed` | `game_…` | Library with ES-04 (N7) |
| An asset is missing inside the scene | **Nothing at run time**; the asset test below | none | Must not ship |

After any of these, the other games still work and the same game can be chosen again.

## Release

| Object | Held by | Released when |
| --- | --- | --- |
| `GameDefinition` and icon | `GameRegistry` | Process end |
| `PackedScene` and the assets it names | `GameSession`; `GameLoader` and `Shell` drop theirs when they hand it over | The session is freed (N6, N7), at the end of that frame |
| Game instance | `GameSession` | Each run ends ([game lifecycle](game-lifecycle.md)) |
| Abandoned scene | The engine, until collected | The frame in which it finishes |
| Scripts of a game | The engine | Process end |

- The session keeps the `PackedScene` between runs. A living instance does not keep it in memory, so without this reference *Play again* would read it from disk.
- One game's assets are in memory at a time. The only exception is an abandoned load that has not finished.
- Nobody calls a manual unload: dropping the last reference is the unload.

## Adding a game

1. Create its folder with the scene, scripts, assets and `definition.tres`.
2. Add its texts in every active language.
3. Add one line to `GameList`.

The full list of steps is in [project structure](project-structure.md#adding-a-game). No other file of the app changes (NFR-MAINT-001). The shared tests read `GameList`, so they include the new game by themselves; its driver for the [contract tests](contracts.md#contract-tests) belongs to its own tests.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| All entries of `GameList` are valid and in the order above, in the project and in the test app | Unit, Device | FR-LIB-001 |
| Lists with a missing file, a null icon, a duplicated ID and a missing scene keep all other entries and give one rejection each | Unit | FR-LIB-005 |
| An empty list gives the empty library | Scene | FR-ERR-003 |
| After the library is shown, `ResourceLoader.has_cached` is false for every `scene_path` | Scene | NFR-PERF-002 |
| Loading a valid scene emits `loaded` once, never inside `start` | Scene | NFR-PERF-003 |
| A missing file and a definition passed as a scene each emit `failed` once | Scene | FR-GAME-010 |
| `cancel`, then 120 frames: no signal, and the scene is not cached | Scene | FR-NAV-005 |
| Cancel A, start B: only B is delivered | Scene | FR-NAV-005 |
| Cancel A, start A again: delivered once, and `load_threaded_get_status(A)` is *invalid* afterwards | Scene | FR-NAV-005 |
| After a session is closed, its scene and textures are not cached | Scene | NFR-PERF-004 |
| Every dependency named by each game's scene exists (`ResourceLoader.get_dependencies`, followed recursively in the project) | Unit | FR-GAME-010 |
| Tap to *Ready* on the reference device | Device | NFR-PERF-003 |

## Experiment

On 2026-12-22 a disposable project, kept outside this repository, was run with the official 4.7.2-stable Linux build (`ed1daf0bf`), without a display. It ran once from the project and once from a package exported with `--export-pack`. It contains nothing of the product.

| Question | Observation |
| --- | --- |
| Does loading a definition load the scene it names? | No. The scene was not cached; the icon was |
| Request for a missing file | The request returned `OK`; the status became *failed*; collecting gave null and cleared the request |
| Two requests for one path | Two collections were needed |
| Finished but not collected | The scene stayed cached until it was collected |
| Scene with a missing texture | Loaded; the property was null. In the package not even an error was printed |
| Scene whose root script does not parse | Loaded; the root had no script |
| Request with the wrong type hint | Loaded without complaint |
| `ResourceLoader.exists` with a type hint | In the package it answered true for a file of another type, so only the plain form is used |
| Instance removed, scene dropped | Scene and texture left the cache; script and its preloaded resource stayed. Three cycles left static memory unchanged |

A disposable model of the behaviour table was also run from the project: valid scene, missing file, wrong type, cancel, cancel then another game, cancel then the same game. Each gave the stated result.

**Limits.** The package ran in the editor build and not in an Android release template. Times were not measured. The test app repeats the relevant cases on the device ([DV-02, DV-03](../testing/strategy.md#device-only-tests)).
