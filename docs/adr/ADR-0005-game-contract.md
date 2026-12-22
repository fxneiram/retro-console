# ADR-0005: Games extend one abstract class; one instance per run

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #13
- **Amended by:** [ADR-0010](ADR-0010-deterministic-rules.md): games no longer use the engine's physics
- **Requirements:** FR-GAME-002 to FR-GAME-008, FR-GAME-010, FR-REC-002, FR-REC-004, FR-ADS-001, FR-ADS-006, FR-LIFE-001, NFR-MAINT-001

## Context

Five games with different mechanics must work in the same `GameSession` ([ADR-0004](ADR-0004-scene-architecture.md)). A sixth must fit without changing it. Games may not reach records or ads ([ADR-0003](ADR-0003-autoload-strategy.md)).

## Problem

What is the smallest typed contract that lets the session start, freeze, resume, discard and score any game, and which side is responsible for each step?

## Verified facts (2026-12-22, Godot 4.7.2 source and 4.7 documentation)

- GDScript has abstract classes and methods since 4.5. A concrete class must implement every abstract method with a compatible signature. Optional methods should be normal methods with a default. ([GDScript basics](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/scripting/gdscript/gdscript_basics.rst))
- `SceneTree.paused` stops the 2D physics server and, for nodes that cannot process, `_process`, `_physics_process`, `_input`, GUI input callbacks, `Timer` nodes, bound tweens, animations, audio players and particles. Signals and direct calls still work. ([Pausing games](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/scripting/pausing_games.rst), [viewport.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/main/viewport.cpp), [tween.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/animation/tween.cpp))
- `PROCESS_MODE_DISABLED` also stops a subtree, but by default it takes its physics bodies and areas out of the physics space. ([collision_object_2d.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/2d/physics/collision_object_2d.cpp))
- `SceneTree.create_timer` continues during a pause by default, and such a timer is not tied to a node. `SceneTree.create_tween` makes an unbound tween; `Node.create_tween` binds it, so it stops and ends with the node. ([SceneTree](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/SceneTree.xml), [Tween](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/Tween.xml))
- The shader variable `TIME` is the time since the engine started. The documentation names no effect of pausing on it. ([Canvas item shaders](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/shaders/shader_reference/canvas_item_shader.rst))

## Options considered

### Form of the contract

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. Abstract base class** | Checked by the engine; typed signals and calls; one place for documentation | Uses the single inheritance slot of the root node |
| B. Duck typing with `has_method` | No common class | Errors appear only at run time; untyped |
| C. Separate adapter node inside each game scene | The root may be any type | One more object and one more indirection per game, without a present need |

### Restart

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. A new instance for each run** | No reset code; no state can leak into the next run; the same path for first run, restart and *Play again* | Cost of one instantiation per run |
| B. A `restart()` method in each game | No instantiation | Every game must reset every variable, timer and tween; a classic source of faults |

### Pause

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. `SceneTree.paused`, set only by `GameSession`** | Stops physics cleanly; documented; nothing to do in the games | Global: the rest of the app must be `ALWAYS` |
| B. Disable the playfield subtree | Local | Physics objects leave the space, and overlaps may be reported again on return |
| C. Each game stops itself | No engine dependency | Five implementations of the same rule |

## Decision

Option A in all three.

1. A game's root script extends the abstract class `MiniGame`, a `Control` of 672 × 960. The full contract is in [contracts](../architecture/contracts.md).
2. **One instance is one run.** A game instance is prepared, started once, ended once and freed. The session keeps the loaded `PackedScene` and instantiates it again for each run.
3. **The session decides, the game reports.** The session calls four methods: `setup`, `start`, `on_pause`, `on_resume`. The game has five signals: `score_changed`, `status_changed`, `sound_requested`, `finished`, `failed`.
4. **Freezing is automatic.** The tree is paused in every session state except PLAYING. `GameSession` is the only writer of `SceneTree.paused`. `on_pause` exists only to drop held touches.
5. **The first end report wins.** `finished` or `failed` immediately latches the state and pauses the tree. The change of screens is deferred, because the signal may come from a physics callback. A second report is ignored and recorded.
6. A game receives a `GameContext` with plain values and no service. It asks for sound with a signal.

### Signal patterns for the whole app

1. **Down by call, up by signal.** An owner calls methods of what it created. A child emits a typed signal and does not know who listens.
2. Connections are made in code, by the owner, before `setup`. Scene files contain only connections between nodes of the same scene.
3. No event bus, no groups for communication, and no connection between siblings: their owner passes the information.
4. Arguments are typed. Data objects sent in a signal are not modified afterwards by either side.
5. Owners do not disconnect from children they free, because the engine does it. Only a connection from a short-lived object to a service needs thought: the engine removes it when the object is freed.

## Rationale

The common faults of small game collections are incomplete resets, timers that ignore the pause and results counted twice. Each is removed by structure: there is no reset, the engine freezes the game, and a single latch accepts a single result. What remains for a game is its own mechanics.

## Consequences

- Instantiation must be quick. Scenes keep heavy work out of `_ready`, and resources stay loaded with the `PackedScene`.
- A game may not use `SceneTree.create_timer`, `SceneTree.create_tween`, `process_mode`, `SceneTree.paused` or `Engine.time_scale`. Shaders in a game receive time as a parameter if their motion matters.
- An end animation belongs to the run: the game plays it first and emits `finished` afterwards.
- Script errors in GDScript cannot be caught. Only failures that the game detects and reports become an error message.
- A test that waits while the tree is paused also waits forever if the test runner is pausable. The main scripts of GUT 9.7.1 set no process mode; [ADR-0011](ADR-0011-test-framework.md) sets it to `ALWAYS`.

## Risks

- **A visible delay at *Play again*.** To be [measured](../testing/strategy.md#timed-actions): at most 50 ms (H) from tap to first frame on the reference device. If a game exceeds it, the session can prepare the next instance during *Result*, without a change to the contract.
- **A game that never ends.** The player can always leave through *Pause*, so no watchdog is needed.

## Validation requirements

- The contract tests CT-01 to CT-18 pass for all five games without exceptions (FR-GAME-008).
- Automated check: only `game_session.gd` writes `paused`, and the forbidden calls above do not appear under the games directory.
- Unit tests cover every cell of the state and event table with a fake game.
