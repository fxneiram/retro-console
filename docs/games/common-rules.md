# Common rules for the games

- **Issue:** #26
- **Decision:** [ADR-0010](../adr/ADR-0010-deterministic-rules.md)
- **Depends on:** [contracts](../architecture/contracts.md), [data models](../architecture/data-models.md), [game lifecycle](../architecture/game-lifecycle.md)
- **Requirements:** FR-GAME-003, FR-GAME-009, FR-REC-003
- **Used by:** #17 (actions), #27 to #31 (games), #33 and #36 (tests)

These conventions make every game deterministic and testable. A game specification uses them without repeating them. Code blocks are contract illustrations, not product code. **(H)** marks a project hypothesis.

## Rules and view

Each game has two parts:

| Part | Does | May not |
| --- | --- | --- |
| **Rules**, a `RefCounted` class `<Game>Rules` | Everything that affects the score or the end of a run: positions, time, collisions, difficulty, random choices | Use nodes, the engine's physics, floating point, or anything that differs between devices |
| **View**, the `MiniGame` scene | Turns touches into actions, calls the rules once per tick, draws, animates, asks for sounds, emits the contract signals | Decide anything about the rules |

```gdscript
class_name PixelRunnerRules      # the same shape in every game
extends RefCounted

func _init(run_seed: int) -> void
func step(actions: PackedInt32Array) -> void   # exactly one tick
func snapshot() -> Dictionary                  # everything that affects rules or score
```

- `step` first applies the actions in the order given and then advances one tick. What an action number means, and how a position is packed into it, is defined by [`GameTouch`](../architecture/contracts.md#gametouch); each game states the gesture it uses.
- What happened in a tick is read afterwards from typed properties of the rules, for example `score` and `is_over`. The rules emit no signals.
- `MiniGame.debug_snapshot()` returns `snapshot()`.
- There is no shared base class. Nothing outside a game calls its rules, except its own tests.

## Time

**One time step for all five games: 60 ticks per second**, in `_physics_process`. The alternative, a variable step for board games and a fixed one for action games, would need two conventions and two kinds of tests and saves nothing.

| Rule | Value |
| --- | --- |
| Tick | 1/60 s, about 16.7 ms |
| Unit of time in the rules | The tick, an `int`. A wait is a counter of ticks, not a `Timer` or a tween |
| Milliseconds to ticks | `ticks = ceil(ms × 60 / 1000)`; in integers `(ms × 60 + 999) / 1000` |
| Ticks to milliseconds, for display | `(ticks × 1000 + 30) / 60` |
| Tick counted as number 0 | The first tick after `start()` |

Specifications write a duration in ticks with the milliseconds in parentheses: *30 ticks (500 ms)*. Both conversions are `GameTime.ticks_from_ms` and `GameTime.ms_from_ticks` in `contract/game_time.gd`, which every game may use (TC-RUL-06).

`Timer` nodes, tweens, `_process` and `delta` are for decoration only.

### Pause, slow frames and other rates

| Situation | Behaviour |
| --- | --- |
| Pause, countdown, app in the background | No tick runs. The next tick continues from the same state, with no time to recover |
| A frame lasts longer than one tick | The missing ticks run together in the next frame, **at most 8** (133 ms) |
| A frame lasts longer than 8 ticks | The rest is dropped: the game slows down and never jumps. Results stay valid, because no tick is skipped in the rules |
| Display faster than 60 Hz | Some frames have no tick. Moving objects are drawn between their last two positions: `lerp(previous, current, Engine.get_physics_interpolation_fraction())` |
| Display slower than 60 Hz | Some frames have two ticks. Nothing changes in the rules |

- An action waits for the next tick that runs. If several ticks run in one frame, the first receives all actions. An action held back by a pause is discarded by `on_pause`.
- Measured times therefore have steps of 16.7 ms and include the delay of the screen. They are fair between runs on one device and are not laboratory values.
- Only things that move continuously need the interpolation: Pixel Runner and Neon Dodge.

**Project settings:** `physics/common/physics_ticks_per_second` = 60 and `physics/common/max_physics_steps_per_frame` = 8, the defaults, written explicitly; `physics/common/physics_jitter_fix` = 0.0, as the engine's documentation asks for a custom interpolation; `physics/common/physics_interpolation` = false. No code changes them.

### End of a run

When the rules are over, the score is final and actions are ignored. The view may show an end animation of **at most 30 ticks** (500 ms) (H), counted in ticks, and then emits `finished`. It is short because leaving the app before `finished` loses the run.

## Numbers

All arithmetic in the rules uses `int`. The view may use floating point for drawing.

| Quantity | Unit | Rule |
| --- | --- | --- |
| Position, size | 1/60 u (**subunit**) | 1 u = 60 subunits. The playfield is 40,320 × 57,600 subunits |
| Speed | u/s | Added to the position once per tick, exactly, because 1 u/s is 1 subunit per tick |
| Acceleration | u/s², a multiple of 60 | `speed += acceleration / 60` once per tick, **before** the position changes |
| Probability | Whole weights | See *Randomness* |
| Factor | Percent | `value × percent / 100`, rounded down |

- Positions written in specifications are in u. The rules convert them once.
- A touch position is rounded down to whole u before it becomes part of an action.
- Speeds along a diagonal are given by a table of whole x and y components, so no square root or sine is needed.
- Every division rounds towards zero, as GDScript does for integers; all divided values are 0 or more.

**Collisions** are comparisons of whole numbers, made in the rules after everything has moved. The game does not use `Area2D`, bodies or shapes.

| Shapes | They touch when |
| --- | --- |
| Rectangle and rectangle | `a.left < b.right and b.left < a.right and a.top < b.bottom and b.top < a.bottom` |
| Circle and circle | `dx² + dy² < (r1 + r2)²` |
| Circle and rectangle | The same with the nearest point of the rectangle and `r²` |

Shapes that only share an edge do not touch. A specification shows that no object moves further in a tick than the thinnest shape it can hit, or defines a swept test.

## Randomness

### Source of seeds

```gdscript
class_name SeedSource
extends RefCounted

func next_seed() -> int      # 0 to 4,294,967,295
```

- `App` creates one and puts it in `AppServices.seeds`. `GameSession` calls it in **prepare**, once per run, and passes the value as `GameContext.run_seed`. File: `services/seed_source.gd`.
- It uses its own `RandomNumberGenerator`, initialized with `randomize()`, and returns `randi()`. Seeds are thus unrelated, which matters because the engine gives similar streams for similar seeds.
- Tests replace it with `FakeSeedSource`, which returns a given list. Test seeds are large unrelated numbers, not 1, 2, 3.

### Recording a seed

| Where | What |
| --- | --- |
| `GameSession`, during the run | The seed, in memory |
| Debug builds | One line in the log at **prepare**: game ID and seed |
| An error during a run | The session adds ` seed=<n>` to the `message` of the `GameError` it passes on, so that `Diagnostics` keeps it. If needed, the original text is cut first, to respect the 200 characters |
| Tests | Seed, list of actions by tick, expected score |

The player never sees a seed, and a finished run keeps none.

### Generators

1. The rules have exactly one generator: `rng.seed = run_seed`, set in `_init`.
2. The view may have a second one for decoration, with any seed. It never uses the first. Decoration can then change, for instance with *reduced motion*, without changing the run (CT-15).
3. The only call allowed in the rules is `randi_range(from, to)`, with both ends included. If both ends are equal, the engine draws nothing.
4. A specification lists the draws in their exact order, because a different order is a different run.
5. **Never repeat a draw until it fits.** Build the list of permitted options, in a stated order, and draw an index once. If the list can be empty, the specification says what happens.

| Task | Method |
| --- | --- |
| One of *n* options | `options[randi_range(0, n - 1)]` |
| Options with whole weights of sum *W* | `r = randi_range(1, W)`; subtract the weights in table order; the option that brings `r` to 0 or less is chosen |
| Shuffle *n* items | For `i` from `n - 1` down to 1: `j = randi_range(0, i)`; exchange items `i` and `j` |
| Choose *k* of *n* | Shuffle, then take the first *k* |

## Difficulty

A game's difficulty is a **level**, an integer from 0, which depends only on ticks, score, moves or completed boards. Every parameter that changes is one row of this table in the game's specification. A sentence such as "gets faster" is not enough.

| Column | Content |
| --- | --- |
| Name | The constant or function in the code |
| Unit | Ticks, u, u/s, percent, count |
| Level 0 | Start value |
| Rule | A formula or a table by level |
| Limit | Lowest or highest value |
| Reached at | The level where the limit begins |

The usual formula, with integers, is `value(L) = clamp(start + step × L, minimum, maximum)`. Example of the notation, not of a game:

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `spawn_interval` | ticks | 60 (1,000 ms) | `max(60 - 4 × L, 24)` | 24 (400 ms) | 9 |

- The level formula is given in the same form, for example `L = ticks / 600`: one level each 10 s.
- Values are constants in one script per game, `<game>_tuning.gd`, named as in the table. They are not a `Resource`: nobody edits them outside the code, a script can be preloaded, and a change is visible in a comparison of versions.
- Every specification adds a table with the values at levels 0, 5, 10 and at the last limit, and states the shortest time that a player has to react there. It must be possible to survive at the limit (H).
- Tuning changes the meaning of old records. Before release this is free; afterwards it needs a decision of the owner.

## Score

| Rule | Value |
| --- | --- |
| Type and range | `int`, 0 to `GameResult.MAX_SCORE` = 9,999,999 |
| At the maximum | `score = min(score + points, MAX_SCORE)`. The run continues |
| Penalties | Allowed if the specification says so; the score never goes below 0 |
| Factors | Percent, rounded down after adding everything they apply to |
| Order in one tick | Actions, movement, collisions, points, level, end. The specification of a game may refine it, not reorder it |
| `score_changed` | At most once per tick, after `step`, only if the value differs |

**Details of the result** (percentages and averages) are rounded half up: `(2 × a + b) / (2 × b)` for `a / b`, and `(200 × a + b) / (2 × b)` for a percentage. If `b` is 0, the detail is omitted.

## What is guaranteed

**The same seed and the same actions at the same ticks give the same score, details and snapshot in every tick.**

| Condition | Guarantee |
| --- | --- |
| Same version of the app, any device, any frame rate, with or without pauses | Yes. The rules use only integers and one generator |
| Same version, a person repeating the same gestures | No. Touches fall into different ticks |
| Another version of the rules or of the tuning | No |
| Another version of Godot | Not guaranteed: its documentation calls the random algorithm an implementation detail. The replay test shows a change |

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| **[Replay](../testing/strategy.md#replays):** for each game, 3 seeds with recorded actions give the stored score and the stored hash of the snapshots | Unit | FR-GAME-009 |
| The same replay with 1, 2 and 8 ticks per frame, and with a pause at 3 places | Scene | FR-GAME-003, FR-GAME-009 |
| A frame of 500 ms runs exactly 8 ticks | Scene | FR-GAME-009 |
| Rule and tuning scripts contain no `float`, `Vector2`, `Rect2`, `delta`, `sin`, `cos`, `sqrt`, `pow`, `randf`, no node class and no decimal literal | Automated search | FR-GAME-009 |
| `randi_range` is the only random call in rule scripts | Automated search | FR-GAME-009 |
| A score at 9,999,990 plus 50 stays at 9,999,999 | Unit, each game | FR-GAME-006 |
| Each row of the difficulty table: value at level 0, one level before the limit, at the limit and 1,000 levels later | Unit, each game | FR-GAME-001 |
| Conversion: 0, 1, 16, 17, 500 and 1,000 ms give 0, 1, 1, 2, 30 and 60 ticks | Unit | FR-GAME-009 |
| The project settings have the values above | Automated check | FR-GAME-009 |

## Verified facts (2026-12-22, Godot 4.7.2)

- `RandomNumberGenerator` uses PCG32; the documentation calls the algorithm an implementation detail and warns that similar seeds can give similar streams. ([RandomNumberGenerator](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/RandomNumberGenerator.xml))
- `randi_range` works with 32-bit integers and draws nothing if both ends are equal. ([random_pcg.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/math/random_pcg.cpp))
- Ticks above `max_physics_steps_per_frame` are removed and not made up later. ([main.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/main/main.cpp)) The defaults are 60 and 8, and a custom interpolation should set the jitter fix to 0. ([ProjectSettings](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/ProjectSettings.xml))
- **Observed** in a disposable project outside this repository, on the official Linux build: after a frame of 500 ms exactly 8 ticks ran and later frames did not catch up; `delta` was the same in every tick; two generators with one seed gave equal numbers; in 48,000 shuffles of four items each of the 24 orders appeared between 1,911 and 2,091 times, against 2,000 expected.

**Not verified:** equality between Linux and an Android device. It follows from the use of integers and is confirmed by running the replay test on the device ([DV-01](../testing/strategy.md#device-only-tests)).
