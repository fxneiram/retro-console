# ADR-0004: Persistent shell with owned, swapped screens

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #12
- **Requirements:** FR-NAV-001, FR-NAV-002, FR-NAV-005, FR-SET-001, FR-LIFE-002, NFR-PERF-004, NFR-MAINT-001

## Context

[ADR-0003](ADR-0003-autoload-strategy.md) keeps `App` alive for the whole process and forbids `SceneTree.change_scene_to_*`. The [user flows](../product/user-flows.md) contain screens that cover others and must later reveal them unchanged: *Settings* over a paused game, *Credits* over *Settings*, dialogs over almost anything.

## Problem

Who creates, shows, hides and frees each screen and the active game, and what makes a second active game impossible?

## Verified facts (2026-12-22, Godot 4.7.2 source and 4.7 documentation)

- The documentation describes three ways to swap scenes by hand: free, hide, or remove from the tree. Hidden nodes keep their state and keep processing. ([Change scenes manually](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/scripting/change_scenes_manually.rst))
- `queue_free` deletes at the end of the current process or physics frame. Until then the node still exists. ([scene_tree.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/main/scene_tree.cpp))
- Freeing an object while it emits a signal is an error; the engine advises `queue_free` or a deferred connection. Destroying an object removes its signal connections in both directions. ([object.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/object/object.cpp))
- `remove_child` fails while the parent is adding or removing children, for example from a child's `_ready` or `_exit_tree`. ([node.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/main/node.cpp))
- Removing a physics object from the tree inside a physics callback is an error. ([collision_object_2d.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/2d/physics/collision_object_2d.cpp))
- The Back notification is sent to every node of the main window, not only to the visible one. ([window.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/main/window.cpp))
- `Control.mouse_behavior_recursive` turns pointer input off for a control and its children. ([Control](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/Control.xml))

## Options considered

### A. `change_scene_to_file` for each screen
- Advantages: least code; the engine frees the old scene.
- Disadvantages: excluded by ADR-0003; cannot show *Settings* over a paused game without losing the game.

### B. One flat navigator that owns every screen, including the game's
- Advantages: all transitions are in one place.
- Disadvantages: the navigator needs the rules for pause, countdown, result and ads as well. It becomes a God Object.

### C. A generic screen stack with routes and parameters
- Advantages: supports any navigation graph.
- Disadvantages: untyped parameters; allows combinations that do not exist here, so each must be excluded; more machinery than eleven screens need.

### D. Two levels: `Shell` for app navigation, `GameSession` for one open game
- Advantages: each owner has few states; the session's screens disappear with the session; a single typed field holds the game.
- Disadvantages: Back passes through two objects.

## Decision

Option D. The full tree and transitions are in [scene architecture](../architecture/scene-architecture.md).

1. `App` creates one `Shell`. `Shell` holds exactly one **base** (`LibraryScreen` or `GameSession`), up to two **covers** (`SettingsScreen`, then `CreditsScreen`) and at most one **modal** (`LoadingPanel` or `DialogPanel`).
2. `GameSession` holds the play view, the active game and at most one session screen (`ReadyScreen`, `PauseScreen` or `ResultScreen`).
3. **The creator is the only owner.** Whoever instantiates a scene adds it, connects its signals and frees it. A scene never frees itself; it emits a signal.
4. **Removal has one form:** `remove_child`, then `queue_free`, then clear the reference. The old scene is therefore out of the tree before the new one enters.
5. Only the topmost full screen is visible. What lies below is hidden, not freed, and keeps its state.
6. Screens are created when needed and are not cached.
7. Back reaches one place. Only `App` reacts to the notification and calls `Shell.handle_back()`, which passes it to the topmost modal, cover or base.
8. A new screen accepts input from the next frame at the earliest. The same mechanism provides the 0.5 s guard of *Result*. The [entrance motion](../design/interactions.md#transitions) is decoration and does not block input. There is no global transition lock.

### The service bundle

`Shell` creates every screen, so it must hold every service, more than the four that ADR-0003 allows before a review. **Review result:** its responsibility is right, because it uses most services only to hand them on. `App` therefore passes one typed `AppServices` object, a plain holder without logic. Only `Shell` and `GameSession` receive it. All other screens, and every game, receive individual dependencies or plain values.

## Rationale

The base is one variable that holds either the library or a session, and a session has one variable for its game. Two active games would need two values in one variable. This follows from the structure and needs no check at run time.

## Consequences

- The library is rebuilt on return. It has five entries, so the cost is small; `Shell` remembers which game to highlight.
- Navigation signals may not be emitted from `_enter_tree`, `_ready` or `_exit_tree`.
- Signals that come from a game are handled in two steps, because they may come from a physics callback. #13 defines this.
- Global effects are drawn by one layer at the end of `Shell` ([ADR-0013](ADR-0013-screen-effects-and-renderer.md)), so screens do not know about them.

## Risks

- **`Shell` grows.** Limit: it contains no rule about pausing, scores or ad frequency.
- **`AppServices` spreads and hides dependencies.** The automated check below limits who may name it.
- **Rebuilding a screen drops a frame.** To be [measured](../testing/strategy.md#timed-actions). If it matters, cache the library only.

## Validation requirements

- Scene test: every row of the transition table, checking the number of children in each container.
- Scene test: ten taps on library entries in one frame create one session (FR-NAV-005).
- Automated check: only `App`, `Shell` and `GameSession` refer to `AppServices`.
- Automated check: `queue_free()` on `self` does not appear in any screen.
- The [leak check](../architecture/game-lifecycle.md#leak-check) passes for 20 cycles of open and exit (NFR-PERF-004).
