# Component responsibilities

- **Status:** partial. This version covers global lifetime and dependency access (#11). #24 completes it with the remaining components and the full dependency diagram.
- **Decision:** [ADR-0003](../adr/ADR-0003-autoload-strategy.md)

## Autoloads

None. The process-lifetime components below belong to `App`, the main scene.

## Process-lifetime components

"API" lists the intent of each public operation. Final typed signatures belong to the issue in the last column. A component is a `Node` only when it needs the scene tree; otherwise it is a `RefCounted` object, which `App` keeps alive by holding a reference.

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
screen.setup(records, settings)      # stores references only
screen.play_requested.connect(...)   # child informs parent through signals
container.add_child(screen)          # _ready may now use the dependencies
```

A test does the same with fakes and needs no global preparation.

## Rejected candidates

| Candidate from the charter | Outcome | Reason |
| --- | --- | --- |
| Console Shell | Not a service | It is `Shell`, the scene under `App` that owns navigation; see [scene architecture](scene-architecture.md) |
| Game Session Manager, Game Lifecycle Manager | Merged into `GameSession`, not process-lifetime | Their state belongs to one open game and must end with it; see [game lifecycle](game-lifecycle.md) |
| Game Loader | Not a service; `GameLoader`, a permanent child of `Shell` | Only `Shell` uses it, but a cancelled load can outlive *Loading*; see [game loading](game-loading.md) |
| Game Result Processor | No component | Processing is one short sequence, submit to `Records` and record in `Diagnostics`, done by `GameSession` |
| Local Storage Manager | Kept as `LocalStore` | Reduced to file access so that it holds no domain rules |
| Audio Manager, Ads Manager | Kept as services | See the table above |
| Input Manager | No component | The engine already decides which control a touch belongs to; games share the class `GameTouch` ([ADR-0014](../adr/ADR-0014-input-handling.md)) |
| Configuration Manager | Merged into `Settings` | There is no other runtime configuration, and remote configuration is out of scope |
| Analytics or diagnostics | Kept as `Diagnostics` | Local only |
| Event bus | Rejected | It hides who depends on whom; direct signals between parent and child are enough |
