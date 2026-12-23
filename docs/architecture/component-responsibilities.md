# Component responsibilities

- **Issues:** #11 for global lifetime and dependency access; #24 for the other components and the dependencies
- **Decisions:** [ADR-0003](../adr/ADR-0003-autoload-strategy.md), [ADR-0004](../adr/ADR-0004-scene-architecture.md)
- **Whole system on one page:** [overview](overview.md)

## Autoloads

None. The process-lifetime components below belong to `App`, the main scene.

## Process-lifetime components

"API" lists the intent of each public operation. The typed signatures are in the documents of the last column. A component is a `Node` only when it needs the scene tree; otherwise it is a `RefCounted` object, which `App` keeps alive by holding a reference.

| Component | Type | Why it lives for the whole process | State it owns | Depends on | API | Detail |
| --- | --- | --- | --- | --- | --- | --- |
| `LocalStore` | RefCounted | One owner of file access prevents conflicting writes | File paths and the condition of each document; no domain data | none | read, write and erase a document; report failure | [Persistence](../services/persistence.md#localstore) |
| `Settings` | RefCounted | Used by every screen and by audio | The current setting values | `LocalStore` | read value, change value, signal when changed | [Data models](data-models.md#settings), [persistence](../services/persistence.md) |
| `Records` | RefCounted | Shown in the library and compared after every run | Best score per game | `LocalStore` | get record, submit score, erase all | [Data models](data-models.md#records), [persistence](../services/persistence.md) |
| `Diagnostics` | RefCounted | Counts across screens and runs | Bounded counters and recent errors | `LocalStore`, clocks | count a run, a replay and an ad event; record error; foreground; erase all | [Diagnostics](../services/diagnostics.md) |
| `AudioService` | Node | Music continues across screens; owns bus levels | Wanted music, bus levels, cues of the open game, call state | `Settings`, call source | set music, play a cue, load and release the cues of a game, stop them, suspend, restore | [Audio](../services/audio.md) |
| `AdsService` | Node | Loading and frequency history span many runs | Provider, readiness, frequency history, consent status | `Diagnostics`, ad provider, clock | begin, count a finished run and decide, show, consent and privacy forms, signal when over | [Advertising](../services/advertising.md) |
| `GameRegistry` | RefCounted | Immutable list used by the library | The ordered valid definitions; fixed after start | none | list games, find by ID, list rejected entries | [Game loading](game-loading.md#registration) |
| `SeedSource` | RefCounted | One generator gives unrelated seeds to all runs | Its generator | none | next seed | [Common rules](../games/common-rules.md#source-of-seeds) |

The eight components form no cycle: `LocalStore`, `GameRegistry` and `SeedSource` depend on nothing, `Settings`, `Records` and `Diagnostics` depend only on `LocalStore` and the clock, and the two nodes depend only on those, the ad provider, the clock and the call source.

No service holds a reference to `App`, a screen or a game. This also prevents reference cycles, which `RefCounted` objects do not release.

### Test method and growth limit

| Component | Tested with | Must never |
| --- | --- | --- |
| `LocalStore` | A temporary directory and damaged files | Know what a setting or a record means |
| `Settings` | A fake store | Apply a setting to audio, language or effects; consumers react to its signal |
| `Records` | A fake store and constructed results | Calculate a score or decide navigation |
| `Diagnostics` | A fake store and a fake clock | Send data anywhere or influence behaviour |
| `AudioService` | Real `Settings` on a fake store and a fake call source, then buses and players are inspected | Decide when a game event deserves a sound |
| `AdsService` | The mock provider and a fake clock | Navigate, or know about a particular game |
| `SeedSource` | 1,000 seeds: all in range, none repeated in sequence | Be used by a game directly |
| `GameRegistry` | A registry with valid and invalid entries | Load or instantiate a game scene |

## `App`, the composition root

- **Does:** create the services in order, apply the initial language, create the first screen, forward Android lifecycle and Back notifications to the component that handles them.
- **Does not:** hold scores, settings values, ad rules or navigation rules.

### Initialization order

Each step finishes before the next one begins. No failure stops the start.

| Step | Action | If it fails |
| --- | --- | --- |
| 1 | Create `LocalStore` | Continue in memory only (FR-ERR-002) |
| 2 | Create `Settings` and load values | Use defaults for the affected fields (FR-SET-004) |
| 3 | Apply the language (FR-LOC-002) | Use the first active language |
| 4 | Create `Records` and `Diagnostics` and load them; record the storage failures reported so far and connect `LocalStore.failed` | Start empty, following the [recovery rules](../services/persistence.md#reading) |
| 5 | Create `GameRegistry` from `GameList`; record its rejected entries in `Diagnostics` | Skip invalid entries (FR-LIB-005); if none remain, show the empty library (FR-ERR-003) |
| 6 | Create `SeedSource`; create `AudioService` and apply levels | Continue without sound |
| 7 | [Choose the ad provider](../services/advertising.md#which-provider-and-which-identifier) and create `AdsService` with it, without contacting it | Continue without ads |
| 8 | Create `Shell` with the `AppServices` holder ([ADR-0004](../adr/ADR-0004-scene-architecture.md#the-service-bundle)); it shows the library | Not recoverable: this is a packaging fault that the start-up test must catch |
| 9 | After the library's first frame, call `AdsService.begin()`: consent, then ad initialization | Continue without ads (FR-ADS-003, FR-ADS-005) |

Step 9 comes last so that network and SDK work cannot delay the first screen (NFR-PERF-002) or block offline use (NFR-OFF-001).

### Services supplied by a test

`App` has one property for tests, `services: AppServices`, null by default. If it is set **before** `App` enters the tree, `App` uses that object and skips the creation of services in steps 1, 2, 4, 5, 6 and 7. Everything else is the same: it adds the two services that are nodes below `Services`, applies the language and the levels, records the reported failures, creates `Shell` and calls `AdsService.begin()`. An automated check confirms that only files in `tests/` set the property. The product starts from the scene file, where it is null.

This gives a test real services on a temporary directory, or fakes, without a second start-up path ([testing strategy](../testing/strategy.md)).

### Shutdown

Android may end the process without notice, so nothing relies on a shutdown step. Data is written when it changes ([save triggers](../services/persistence.md#save-triggers)).

## How a component obtains a dependency

```text
# Pseudocode: contract illustration, not product code
screen = SCREEN_SCENE.instantiate()
screen.play_requested.connect(...)   # child informs parent through signals
screen.setup(records, settings)      # stores references only
container.add_child(screen)          # _ready may now use the dependencies
```

A test does the same with fakes and needs no global preparation.

## Components below `App`

These live shorter than the process or serve one owner only. Nodes, signals and `setup` of the scenes are in [scene architecture](scene-architecture.md#scene-specifications).

| Component | Type | Decides | Depends on | Must never |
| --- | --- | --- | --- | --- |
| `Shell` | Scene, process lifetime | Which base, cover and modal exist; dialogs and notices; library music; the cues of its screens | `AppServices`, `GameLoader`, `EffectLayer`, its screens, `GameSession` | Know the state of a run, a rule about ads, or a particular game |
| `GameLoader` | `Node`, child of `Shell` | Whether a finished load is still wanted | `GameError` | Instantiate a scene or show anything |
| `EffectLayer` | `CanvasLayer`, child of `Shell` | Visibility and inputs of the shader | `Settings` | Hold information that the user needs |
| `LibraryScreen` | Screen | Nothing; shows games and records | `Records`, `GameDefinition` | Load a game |
| `SettingsScreen` | Screen | Nothing; writes the chosen value | `Settings` | Apply a setting |
| `CreditsScreen`, `LoadingPanel`, `DialogPanel` | Screens | Nothing | None | Know why they were opened |
| `GameSession` | Scene, one open game | State of the session, `SceneTree.paused`, screen kept on, the moment to save a record and to ask for an ad | `AppServices`, `GameDefinition`, `MiniGame`, its views and screens | Know a rule of a game or why an ad is not allowed |
| `ReadyScreen`, `PauseScreen`, `ResultScreen` | Screens | Nothing | `GameDefinition`, `GameResult`, `RecordView` | Receive a service |
| `PlayView`, `Hud`, `CountdownView`, `RunOverView` | Parts of the scene of `GameSession` | Placement and display | None | Change the state of the session |
| A game: view | Scene that extends `MiniGame` | How the run looks and sounds | `GameContext`, `GameTouch`, `GameResult`, its rules | Anything in [not allowed](contracts.md#what-a-game-may-use) |
| A game: rules | `RefCounted` | Score, difficulty, chance, end of the run | Nothing | Use nodes, floating point or the clock |
| `GameTouch` | `RefCounted`, one per game instance | Which gesture a touch is | Nothing | Know a rule of a game |
| `AdPolicy` | Static function | Whether an ad may appear now | Nothing | Hold state |
| `AdProvider` and its two implementations | `Node`, child of `AdsService` | Nothing; translates one ad system | The plugin, only in `AdMobProvider` | Decide about frequency |
| `Screen`, `SafeColumn` | Base class and helper in `ui/` | When input is accepted; the safe rectangle | Nothing | Hold content |

## Dependencies

A component names only components of a **lower** layer, so a cycle is impossible. Parts that belong to one component are in its row.

| Layer | Components | Uses |
| --- | --- | --- |
| 0 | Types of `contract/`, `Screen`, `SafeColumn`, `AdPolicy`, `Languages`, `GameList` | The engine |
| 1 | `LocalStore`, `GameRegistry`, `SeedSource`, `GameLoader`, `AdProvider`; each game | 0 |
| 2 | `Settings`, `Records`, `Diagnostics` | `LocalStore` |
| 3 | `AudioService`, `AdsService` | `Settings`, `GameDefinition`; `Diagnostics`, `AdProvider`, `AdPolicy` |
| 4 | `AppServices`; screens; `EffectLayer` | It holds the eight services; `Records`, `Settings`, types of layer 0 |
| 5 | `GameSession` | `AppServices`, `Screen` classes of its own, `MiniGame` |
| 6 | `Shell` | `AppServices`, `GameLoader`, `EffectLayer`, screens, `GameSession` |
| 7 | `App` | `Shell`, all services, `AdMobProvider`, `MockAdProvider`, `Languages`, `GameList` |

A game is in layer 1 because it names only `contract/`. `GameSession` names `MiniGame`, never a particular game.

**Information that travels upward** uses signals or return values, and the lower side never knows the listener ([patterns](../adr/ADR-0005-game-contract.md#signal-patterns-for-the-whole-app)). Three chains return to where they began and end by a rule:

| Chain | Why it ends |
| --- | --- |
| `LocalStore.failed` → `App` → `Diagnostics.record_error` → `LocalStore.write_document` | `failed` is emitted [once per process for each document and code](../services/persistence.md#who-hears-about-a-failure) |
| `SettingsScreen` → `Settings.changed` → `App`, `AudioService`, `EffectLayer`, `Shell` | No listener writes a setting |
| `GameSession` → `AdsService.show_ad` → `ad_finished` → `GameSession` | The signal never arrives inside the call, and only the state AD reacts |

**One order matters.** `ui_step` must sound at the new level, so `AudioService` has to hear `Settings.changed` before `Shell` does. Listeners are called in the order in which they connected (read in the source of 4.7.2: [object.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/object/object.cpp) walks a [map kept in insertion order](https://github.com/godotengine/godot/blob/4.7.2-stable/core/templates/hash_map.h); the manual does not promise it, so a test [checks the result](overview.md#validation)). `AudioService` connects in step 6 and `Shell` in step 8, and neither connects again later.

### Boundaries that are easy to confuse

| Question | Decided by | Not by |
| --- | --- | --- |
| Does Back leave the screen, the game or the app? | `Shell` picks the receiver; the receiver decides | `App`, which only forwards it |
| Is the run over? | The rules of the game | `GameSession`, which only accepts the report |
| Is it a new record? | `Records.submit` | The game, `GameSession`, `ResultScreen` |
| May an ad appear? | `AdPolicy`, asked by `AdsService` | `GameSession`, which knows only the moment |
| Which music plays? | `Shell` outside an open game and for *Settings*; `GameSession` inside | `AudioService`, which only plays it |
| Is a definition valid? | `GameRegistry` | `GameLoader`, which reports only whether the scene loads |
| Is a stored value valid? | `Settings`, `Records` or `Diagnostics` | `LocalStore`, which knows only whether the document is readable |
| Who records an error? | The one component named in the [error table](game-lifecycle.md#errors) | Any component that passes it on |

## Candidates from the charter

Every component that section 6 of the charter proposes, and one more that is common in Godot projects.

| Candidate | Outcome | Reason |
| --- | --- | --- |
| Console Shell | **Kept** as `Shell`, a scene and not a service | It owns navigation under `App`; see [scene architecture](scene-architecture.md) |
| Game Registry | **Kept** as `GameRegistry` | A fixed, validated list; it never loads a game ([game loading](game-loading.md#registration)) |
| Game Session Manager | **Kept** as `GameSession`, not process-lifetime | Its state belongs to one open game and must end with it; see [game lifecycle](game-lifecycle.md) |
| Game Lifecycle Manager | **Merged** into `GameSession` | The life of a run is the state of the session; two owners would have to agree |
| Game Loader | **Kept** as `GameLoader`, a permanent child of `Shell` | Only `Shell` uses it, but a cancelled load can outlive *Loading*; see [game loading](game-loading.md) |
| Game Result Processor | **Rejected** | Processing is one short sequence, submit to `Records` and record in `Diagnostics`, done by `GameSession` |
| Local Storage Manager | **Kept** as `LocalStore` | Reduced to file access so that it holds no domain rules; `Settings` and `Records` hold them |
| Audio Manager | **Kept** as `AudioService` | One owner of players and levels ([audio](../services/audio.md)) |
| Ads Manager | **Kept** as `AdsService` | With a pure policy and a replaceable provider ([advertising](../services/advertising.md)) |
| Input Manager | **Rejected** | The engine already decides which control a touch belongs to; games share the class `GameTouch` ([ADR-0014](../adr/ADR-0014-input-handling.md)) |
| Configuration Manager | **Merged** into `Settings` | There is no other runtime configuration, and remote configuration is out of scope |
| Analytics or diagnostics | **Kept** as `Diagnostics` | Local only ([diagnostics](../services/diagnostics.md)) |
| Event bus (not in the charter) | **Rejected** | It hides who depends on whom; direct signals between parent and child are enough |
