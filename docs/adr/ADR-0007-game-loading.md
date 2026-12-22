# ADR-0007: Threaded loading of one game scene, released with its session

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #15
- **Requirements:** FR-NAV-005, FR-GAME-010, NFR-PERF-003, NFR-PERF-004

## Context

A game scene and its assets are loaded when the player chooses it. The [user flows](../product/user-flows.md) require an indicator after 300 ms, a Back that cancels, and a return to the library when loading fails.

## Problem

How is a scene loaded without freezing the app, what does cancelling mean, and when is the memory released?

## Verified facts (2026-12-22, Godot 4.7.2)

- `load_threaded_request` loads in a worker thread, `load_threaded_get_status` reports progress and is meant to be called once per frame, and `load_threaded_get` returns the resource, blocking if it is not ready. ([ResourceLoader](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/ResourceLoader.xml))
- **There is no way to cancel a request.** Each request adds a reference that only a call to `load_threaded_get` removes, also after a failure. ([resource_loader.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/io/resource_loader.cpp)) Observed: an uncollected scene stayed in memory; two requests needed two collections.
- The request returns `OK` even for a file that does not exist; the failure appears later in the status. Observed.
- The type hint is not enforced: a definition requested as `PackedScene` was delivered as loaded. Observed.
- **A damaged scene can still load.** A scene whose root script had a syntax error loaded and was instantiated without a script. A scene with a missing texture loaded with that property null. Observed.
- A loaded scene and its textures leave memory with the last reference. A script stays in memory for the rest of the process, together with everything it obtained through `preload`. Observed.

The observations come from [our experiment](../architecture/game-loading.md#experiment), run on Linux.

## Options considered

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| A. `preload` every game | No waiting | All games in memory, which the charter excludes |
| B. `load` when chosen | Simplest; no states | Blocks the main thread: no indicator, no cancel, and a slow device looks frozen |
| **C. `load_threaded_request` when chosen** | The app stays responsive; standard engine API | Needs polling and a rule for abandoned requests |
| D. C, and keep the last game in memory | Faster to reopen | More memory, for a gain that nobody has measured |

## Decision

Option C.

1. A small node, `GameLoader`, is a permanent child of `Shell`. It makes requests with `use_sub_threads` false and the default cache mode.
2. **Cancelling abandons the result; it does not stop the work.** The loader forgets which scene is wanted at once. It collects the abandoned scene when it finishes and drops it.
3. At most one request per path is open. Choosing a game again while its abandoned load is running makes that load the wanted one.
4. The loader keeps no reference to a delivered scene. `GameSession` owns it, and it is released with the session.
5. A game's scripts may `preload` only other scripts. Textures, sounds, scenes and other data are referenced from the game's scene or from resources it uses.

## Rationale

Loading should be short, but this is unmeasured on Android. C keeps the promised behaviour whatever the duration, for about one screen of code. Rule 5 follows from the last fact: a preloaded texture would survive its game for the whole process.

## Consequences

- `GameLoader` must live as long as `Shell`, because an abandoned load can outlive the *Loading* state.
- "Loaded" does not mean "complete". `GameSession` checks the root type, and a test must detect missing assets, because the run time cannot.
- Scripts of games already opened stay in memory. They are small and do not grow with repetition, so NFR-PERF-004, which compares with the state after the first cycle, is unaffected.

## Risks

- **Several abandoned loads at once**, if a player opens and cancels different games quickly. At most five, each released on completion. Accepted.
- **Threaded loading behaves differently on Android.** To be checked on the device ([DV-02, DV-03](../testing/strategy.md#device-only-tests)), with NFR-PERF-003.

## Validation requirements

- Scene: the loader cases in [game loading](../architecture/game-loading.md#validation).
- Automated check: under the games directory, `preload` names only `.gd` files and `load` does not appear.
- Automated check: `ResourceLoader.load_threaded_*` appears only in `game_loader.gd`.
