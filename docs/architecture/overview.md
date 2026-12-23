# Architecture overview

- **Issue:** #24
- **Details:** each part links to the document that decides it. If this page and a linked document differ, the linked document is right and this page is a fault.

Retro Console is one Godot 4.7.2 project for Android, in GDScript, without a server. It has one permanent scene tree, eight services created in code, and games that know nothing about the console.

## The system

A solid arrow means "names and calls"; answers come back as signals or return values. A dotted arrow means "implements".

```mermaid
flowchart TD
    App --> Shell
    App --> Services
    Shell --> GameSession
    Shell --> Screens["Library, Settings, Credits, dialogs"]
    Shell --> GameLoader
    Shell --> EffectLayer
    Shell --> Services
    GameSession --> RunScreens["Ready, Pause, Result, play view"]
    GameSession --> MiniGame["MiniGame contract"]
    GameSession --> Services
    Screens --> Data
    EffectLayer --> Data
    subgraph Services["AppServices"]
        AudioService --> Data
        AdsService --> Data
        GameRegistry
        SeedSource
        subgraph Data["Stored data"]
            Settings --> LocalStore
            Records --> LocalStore
            Diagnostics --> LocalStore
        end
    end
    AdsService --> AdProvider
    AdMobProvider -. implements .-> AdProvider
    MockAdProvider -. implements .-> AdProvider
    Games["Five games: view and rules"] -. implement .-> MiniGame
```

- **`App`** creates the services, creates `Shell` and forwards Android's notifications.
- **`Shell`** decides what is on the screen outside an open game.
- **`GameSession`** controls one open game: states, pause, result, the moment for an ad.
- **A game** receives a seed and one display option, and reports score, status, cues and its end.
- **Services** hold what must survive a change of screen.

The precise responsibilities, the layers and the proof that there is no cycle are in [component responsibilities](component-responsibilities.md#dependencies). Folders follow the same directions, and an automated check guards them ([project structure](project-structure.md#responsibilities-and-allowed-dependencies)).

## From the icon to the second run

| Step | What happens | Detail |
| --- | --- | --- |
| 1 | `App` creates the services in a fixed order. No failure stops the start | [Initialization](component-responsibilities.md#initialization-order) |
| 2 | `Shell` shows the library. After its first frame, consent and ads begin | [Transitions](scene-architecture.md#navigation-transitions) |
| 3 | A tap starts `GameLoader`, which loads one game scene in another thread | [Loading](game-loading.md#loading) |
| 4 | The library is freed; `GameSession` creates the game, still frozen, and *Ready* | [Actions](game-lifecycle.md#actions) |
| 5 | *Play* starts it. Touches become actions, and the rules advance in fixed ticks | [Input](contracts.md#input), [common rules](../games/common-rules.md) |
| 6 | The game emits `finished`. The session frees it, saves a record and asks for an ad | [An ad before the result](game-lifecycle.md#an-ad-before-the-result) |
| 7 | *Result*. *Play again* creates a new instance with a new seed; *Library* frees the session and all assets of the game | [Release](game-loading.md#release) |

## Answers to the charter

The questions of section 5 of the [charter](../specification/agent-charter.md).

| Question | Short answer | Where |
| --- | --- | --- |
| Which scenes exist? | `App`, `Shell`, `GameSession`, eight screens and dialogs, two list items, five games | [Ownership](scene-architecture.md#ownership) |
| Which nodes compose each scene? | One tree with named nodes and a table for each scene | [Runtime tree](scene-architecture.md#runtime-tree), [scene specifications](scene-architecture.md#scene-specifications) |
| Which scripts own each responsibility? | One owner for each decision and each piece of state | [Components](component-responsibilities.md), [state ownership](data-models.md#state-ownership) |
| Which components are Autoloads? | None | [ADR-0003](../adr/ADR-0003-autoload-strategy.md) |
| Which services are ordinary nodes? | `AudioService` and `AdsService`; the other six are `RefCounted` | [Services](component-responsibilities.md#process-lifetime-components) |
| How are games registered? | One line in `GameList` names a definition file | [Registration](game-loading.md#registration), [ADR-0006](../adr/ADR-0006-game-registration.md) |
| How are scenes loaded and unloaded? | Threaded, one at a time; dropping the last reference unloads | [Game loading](game-loading.md), [ADR-0007](../adr/ADR-0007-game-loading.md) |
| How does the game lifecycle work? | Nine session states with a complete event table; one instance for each run | [Game lifecycle](game-lifecycle.md#state-and-event-table), [ADR-0005](../adr/ADR-0005-game-contract.md) |
| How are results communicated? | `finished(GameResult)`, once; the session validates it | [Game contract](contracts.md#game-contract) |
| How are errors propagated? | As `GameError` values, upward by signal, recorded once | [Errors](game-lifecycle.md#errors) |
| How is persistence validated? | The document by `LocalStore`, each value by its owner; every write is read back | [Reading](../services/persistence.md#reading), [writing](../services/persistence.md#writing) |
| How are advertisements scheduled? | One position, after a run; a table of five conditions decides | [Policy](../services/advertising.md#policy), [ADR-0009](../adr/ADR-0009-ad-placement-and-abstraction.md) |
| How are input events handled? | The engine finds the control; `GameTouch` turns touches into actions | [Input](contracts.md#input), [ADR-0014](../adr/ADR-0014-input-handling.md) |
| How are resources released? | The creator of a scene frees it, and the engine releases the rest | [Cleanup](game-lifecycle.md#cleanup), [release](game-loading.md#release) |
| How are game states modeled? | `GameSession.State` outside; phases inside the rules of each game | [Session states](game-lifecycle.md#session-states), [rules and view](../games/common-rules.md#rules-and-view) |
| How are dependencies injected or accessed? | `setup(...)` before `add_child`; nothing looks up a service | [How a component obtains a dependency](component-responsibilities.md#how-a-component-obtains-a-dependency) |
| How are components tested? | GUT without a display, with fakes; a separate test app on the phone | [Testing strategy](../testing/strategy.md), [ADR-0011](../adr/ADR-0011-test-framework.md) |
| How does a new game get added without modifying unrelated modules? | Its folder, its texts and one line in the list | [Adding a game](project-structure.md#adding-a-game) |

## How Godot is used

| Mechanism | Use |
| --- | --- |
| Scenes and composition | Each screen and game is a scene, created and freed by one owner |
| `SceneTree` | Only `paused`, set by `GameSession`. `change_scene_to_*` is not used |
| Autoloads, groups | Not used |
| Custom `Resource` | `GameDefinition` only. User data is never a `Resource` |
| `class_name`, abstract classes | Typed contract: `MiniGame`, `Screen`, `AdProvider` |
| Signals | From a child to its owner, and from a service to its listeners |
| `InputMap`, physics engine | Not used; touches come through the interface, and rules calculate collisions |
| Resource loading | `ResourceLoader` in another thread for games; everything else with its scene |
| Shaders | One static overlay for the whole app ([ADR-0013](../adr/ADR-0013-screen-effects-and-renderer.md)) |
| Android | Generated Gradle project, one third-party ad plugin, and a few calls through `AndroidRuntime` ([ADR-0012](../adr/ADR-0012-android-build.md)) |
| GDExtension | Not used by the app |

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| The folders respect the allowed dependencies | [Automated check](project-structure.md#validation) | NFR-MAINT-001, NFR-MAINT-002 |
| No Autoload in the project settings, except one that the ad plugin may need | Automated check | FR-REC-004, FR-ADS-006 |
| After a change of an effects level, `ui_step` is requested when the bus already has the new volume | Scene, real `AudioService` | FR-AUD-001 |
| The layers have no cycle, and the diagram agrees with them | Review, repeated when a component is added | NFR-MAINT-001 |
