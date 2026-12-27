# Kite Gates

- **Issue:** #84
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-002 to NFR-ACC-007
- **ID:** `kite_gates` (working title, open for the owner like [Q-013](../specification/unresolved-questions.md))
- **Owner decision, 2026-12-26:** a "tap to rise through gaps" game in its **classic, simple** form, without an extra twist.

Numbers in brackets refer to the 23 points that the charter asks of each game. **(H)** marks a project hypothesis. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Fly a kite through as many gates as possible. One touch of a gate or of the ground ends the run.

**Loop [2].** The kite falls. Each press lifts it. Gates come from the right with a gap at another height; the player keeps the kite in the gap until the gate has passed. Gates come faster, closer together and with smaller gaps.

**Win and loss [11] [12].** The game cannot be won. The run ends at the first crash, and only then. There are no lives: this is the classic form that the owner chose.

## Rules

**Sky [3].** The playfield is 672 × 960 u. The sky reaches from the **ceiling** at y = 96 u to the **ground** at y = 864 u. Positions are in [subunits](common-rules.md#numbers) (1 u = 60).

### The kite

| Name | Value |
| --- | --- |
| Hit area | Square of **32 × 32 u** around its centre, x from 152 to 184 |
| Start | Centre at y = 480 u, still |
| `FLAP_SPEED` | 600 u/s upwards: a press **sets** the vertical speed to −600 |
| `GRAVITY` | 2,400 u/s², so 40 u/s more in each step |
| `MAX_FALL` | 900 u/s downwards |
| Ceiling | The centre never rises above y = 112 u; there the vertical speed becomes 0 if it was upwards |

A press does not add to the speed; it replaces it. A flap alone rises **70 u**: the kite is highest after 14 and 15 steps. Several presses in one step are one flap.

### Gates

A **gate** is a column 96 u wide that enters at the right edge of the playfield and moves to the left. It has a **gap** of height *h* around a centre *g*; above the gap a block reaches to the ceiling, below it a block reaches to the ground.

- A gate made in flight step *f₀* with speed *s* has its left edge at `672 u × 60 − s × (flight − f₀)` subunits.
- It is **passed** when its right edge has reached x = 152 u, the left edge of the kite's hit area. Each gate passed is one point.
- It is removed when its right edge has reached x = 0.

**Crash.** The kite crashes when its hit area overlaps a block or touches the ground (`centre + 16 u ≥ 864 u`). Overlap is between [rectangles](common-rules.md#numbers): areas that only share an edge do not touch. The ceiling never crashes the kite. In one step the kite moves at most 15 u and a gate at most 6 u, so nothing is passed through between two steps.

### Order of a step

`tick` counts every step; `flight` counts the steps since the first press. `S(n)` is the step made when `tick` = *n*.

1. **Presses.** Any press sets the vertical speed to −600; the first one also starts the flight. While the kite waits for its first press, only `tick` + 1 happens.
2. **Movement:** vertical speed + 40, at most 900; centre + vertical speed; the ceiling limit.
3. **Crash.** If the kite touches the ground or a block, the run is over: stop.
4. **Gates passed:** one point for each gate whose right edge has just reached x = 152 u.
5. **Upkeep:** remove gates that have left; if `flight` = `next_gate`, make a gate.
6. `flight` + 1, `tick` + 1.

The first gate is made in flight step 60 (1 s).

## States and transitions

**Phases of the rules [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)` | WAITING | Kite at 480 u, still; score 0; `next_gate` = 60 |
| WAITING | No press | WAITING | Only `tick` + 1 |
| WAITING | Press | FLYING | Flap; flight 0 begins |
| FLYING | Press | FLYING | Flap |
| FLYING | `flight` = `next_gate` | FLYING | A gate is made; `next_gate` = `flight` + `interval(L)` |
| FLYING | A gate's right edge reaches 152 u | FLYING | Score + 1 |
| FLYING | Ground or block touched | OVER | `is_over` |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

Before `start()` the view shows the kite in the empty sky.

## Controls

**[6]** Gesture *press*, without release: `GameTouch.new(GameTouch.Gesture.PRESS)`. The position has no meaning, so a thumb anywhere works; every finger counts. No other gesture exists.

**Not Pixel Runner again.** Both games use a press, but Pixel Runner's jump has a fixed arc and a second meaning in the air, and the runner stands on a floor between presses. Here every press has the same effect, there is no floor to rest on, and the player keeps the kite at a height by a rhythm of presses. The skill is holding a height, not timing one jump.

## Score

**[7]** One point for each gate passed. Time gives no points. The score is limited [as in every game](common-rules.md#score).

**Result.** Two details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `KITE_GATES_TIME` | `84 s` | `flight / 60` |
| `KITE_GATES_FLAPS` | `312` | Presses that flapped, at most one per step |

The HUD shows the score only; this game sends no status.

## Difficulty

**[8]** `L = score / 10`, read when a gate is made. A gate keeps the values of the level at which it was made.

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `gate_speed` | u/s | 240 | `min(240 + 10 × L, 360)` | 360 | 12 |
| `gap` | u | 264 | `max(264 − 8 × L, 192)` | 192 | 9 |
| `interval` | steps | 96 (1,600 ms) | `max(96 − 2 × L, 72)` | 72 (1,200 ms) | 12 |
| `shift` | u | 96 | `min(96 + 8 × L, 160)` | 160 | 8 |

| Level | From gate | Speed | Gap | Interval | Distance between gates | Shift |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 0 | 240 | 264 | 96 | 384 u | 96 |
| 5 | 50 | 290 | 224 | 86 | 416 u | 136 |
| 9 | 90 | 330 | 192 | 78 | 429 u | 160 |
| 12 and later | 120 | 360 | 192 | 72 | 432 u | 160 |

- **Shortest time to react: 1,200 ms** between two gates at the limit, and a gate is in sight for 1.9 s before it reaches the kite. A flap takes effect in the next step.
- **Survivable at the limit:** see [passability](#passability).
- Constants without a level, in `kite_gates_tuning.gd` with the tables above: `FIRST_GATE` 60, `GATE_WIDTH` 96, `MARGIN` 48, `CENTRE_STEP` 16, `END_TICKS` 30, and the values of [the kite](#the-kite).

## Random generation

**[9]** One draw for each gate, when it is made: an index into the list of permitted centres.

- **Permitted centres:** `previous + 16 u × k` for every whole *k* with `|16 u × k| ≤ shift(L)`, that also lies between `96 u + h/2 + 48 u` and `864 u − h/2 − 48 u`, in rising order. The previous centre of the first gate is 480 u.
- The list is never empty: the previous centre itself (*k* = 0) is always permitted, because the range only grows as the gap shrinks.
- The margin of 48 u keeps every gap away from ceiling and ground, so a block is at least 48 u high.

The draws depend on the score through the level only at the moment of making, so the same seed and the same presses give the same run.

### Passability

**Claim.** Every state of the kite from which a gate can be passed also allows passing the next one, at every level.

**Calculated, 2026-12-26,** by a throwaway program outside the repository that follows these rules. It works backwards over all states (height in steps of 40 subunits, every vertical speed) from the time the second gate has passed to the time the first one reaches the kite, for the largest shift up and down, at levels 0, 5, 8, 9, 12 and 15:

| Level | Speed | Gap | Shift | States that pass the first gate | Of them, not the second |
| --- | --- | --- | --- | --- | --- |
| 0 | 240 | 264 | ±96 | 13,470 | 0 |
| 5 | 290 | 224 | ±136 | 11,250 | 0 |
| 8 | 320 | 200 | ±160 | 9,918 | 0 |
| 9 | 330 | 192 | ±160 | 9,474 | 0 |
| 12, 15 | 360 | 192 | ±160 | 9,474 | 0 |

A shift of 192 u at level 15 left 620 states without a way, all near the top of the first gap and falling fast; that is why `shift` stops at 160. **Anyone who changes a value of the kite, the gates or the difficulty must run this check again;** test KG-10 repeats it with a player.

**Collisions [10].** As above: rectangles, after the movement of the step.

## Pause, restart and end

- **Pause [13].** No step runs. `on_pause` calls `GameTouch.forget()`. The vertical speed is kept, so the flight continues after the countdown of 2 s exactly as it would have.
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** Everything stops; the kite stays with the crash mark for 30 ticks, then `finished`.
- **A run without a press has no end of its own:** the kite waits; the session pauses it after 120 s ([idle pause](../architecture/game-lifecycle.md#keeping-the-screen-on)).

## Presentation

**Elements [15].** The HUD belongs to the shell and shows the score. There is no text inside the playfield.

| Element | Drawing | Tokens |
| --- | --- | --- |
| Ceiling, ground | Lines of 4 u over the whole width, just outside the sky | `line` |
| Ground marks | Squares of 8 × 8 u, 8 u below the ground line, one each 96 u, moving with the gates | `line` |
| Kite | A diamond 48 u wide and 56 u high around the centre, filled; a cross of two spars of 4 u; a tail of three squares of 8 u behind and below it | `cyan`, `ink`, `text` |
| Gate | Each block: fill, outline of 8 u inside its edge; at the gap a band of 16 u across the block | `surface`, `danger`, `amber` |
| Crash | A diagonal cross of 72 u with lines of 8 u over the kite | `danger` |

- The kite is drawn larger than its hit area, so contact is never counted where nothing is seen to touch.
- **Without colour [NFR-ACC-004]:** in greyscale the kite is a solid diamond with a dark cross, a gate is two empty boxes with a bright band at the gap.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Movement of kite and gates | Drawn between the last two steps ([interpolation](common-rules.md#pause-slow-frames-and-other-rates)) | Same; it belongs to the rules |
| Tilt of the kite | Turned by `vertical speed / 900 × 20°` | Not turned |
| Tail | Swings by 4 u with the phase of `flight` | Still |
| Ground marks | Move with the gates | Not drawn |
| Crash | The cross stays for 30 ticks | Same |

No particles, no shake, no flash.

**Flashing [NFR-ACC-005], worst case.** Nothing changes colour. Gates pass a place at most once in 1.2 s. The bright bands at the gaps cover less than 3 % of the playfield.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `flap` | A press that flaps, at most once per step | The kite rises | Own: `sounds/flap.wav`, pulse, 659 × 25, 25 ms |
| `good` | A gate passed | Score in the HUD | [Shared](../services/audio.md#recipes) |

The end of a run has the console's own cue; there is no `bad`, because there are no lives.

## Structure

**Files [19]** in `games/kite_gates/`: `definition.tres`, `icon.png`, `kite_gates.tscn`, `kite_gates.gd` (root, `MiniGame`), `kite_gates_sky.gd` (drawing), `kite_gates_rules.gd`, `kite_gates_tuning.gd`, `sounds/flap.wav`.

```text
KiteGates              Control, 672 × 960, extends MiniGame; owns rules and GameTouch
└── Sky                Control, ignores touches, clips its content; draws everything in _draw
```

**Step of the view:** keep the previous height of the kite; `rules.step(touch.take_actions())`; read `score` and `events`; emit `score_changed` and `sound_requested` when needed, each cue at most once. In `_process`, while RUNNING, `Sky` receives the interpolation fraction and calls `queue_redraw()`.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `flight`, `next_gate` | `int` | Time |
| `phase` | `Phase`: `WAITING`, `FLYING`, `OVER` | See above |
| `y`, `speed` | `int` | Centre in subunits; vertical speed in u/s, positive downwards |
| `score`, `flaps`, `last_centre` | `int` | State |
| `gates` | `Array[PackedInt32Array]` | In order of making: flight step of making, centre, gap, speed, passed (0 or 1) |
| `is_over` | `bool` | `phase` is `OVER` |
| `events` | `PackedInt32Array` | What happened in the last step: 0 flap, 1 gate passed (once for each). Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns all of them except `events`, with `rng.state` in place of `rng`. The rules offer `gate_left(gate) -> int` in subunits; collision and drawing both use it.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when `Sky` draws. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `kite_gates`, Kite Gates |
| `scene_path` | `res://games/kite_gates/kite_gates.tscn` |
| `sound_cues` | `flap`, `good` |
| `icon` | The kite in `cyan` with its dark cross, between the two blocks of a gate in `danger`; ground and ceiling in `line` |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `KITE_GATES_GENRE` | Vuelo | Flight |
| `KITE_GATES_GOAL` | Pasa la cometa por todas las compuertas que puedas sin tocar nada. | Fly the kite through as many gates as you can without touching anything. |
| `KITE_GATES_CONTROLS` | Toca para elevar la cometa; si no tocas, cae. | Tap to lift the kite; without a tap it falls. |
| `KITE_GATES_TIME` | Tiempo de vuelo | Flight time |
| `KITE_GATES_FLAPS` | Toques | Taps |

**Performance [21].** At most three gates are present (they are at least 384 u apart and the playfield with one gate is 768 u wide), so fewer than 30 rectangles and polygons. A step compares the kite with six blocks at most.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| Several presses in one step | One flap; `flaps` + 1 |
| Press at the ceiling | Flap: speed −600, then the ceiling limit sets it to 0 again in the same step |
| Kite exactly on the edge of a gap | Edges that only touch do not overlap: no crash |
| Gate passed in the step of a crash | The crash comes first: no point |
| Score at the maximum | It stays at 9,999,999; the run continues |
| Level rises while gates are in sight | They keep speed and gap; the distance to the next gate uses the new interval |
| Several ticks in one frame | The first receives all presses; a gate jumps by at most 48 u in the picture |
| A run without any press | The kite waits; no gate is ever made |
| First press very late | Flight 0 begins then; the first gate still comes after 60 flight steps |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`. Where a gate is named, the test replaces `gates` before the step and sets `next_gate` to 1,000,000. "Held at *y*" means that the test sets the centre to *y* and the speed to 0 before every step; then the speed after the movement is 40 and the centre moves by 40 subunits, which the values below include.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| KG-01 | New rules | 100 steps without a press | WAITING; `tick` 100, `flight` 0, centre 480 u, no gate |
| KG-02 | New rules | Press in S(0) only | Centre 28,240 subunits after S(0); 410 u after S(13) and S(14) |
| KG-03 | As KG-02 | No further press | Over in S(54) by the ground; score 0 |
| KG-04 | New rules | Press in every step | Centre 6,960 subunits after S(38), 112 u after S(39) and later; speed 0 after S(39) |
| KG-05 | New rules, 200 seeds | Press in S(0) and keep the kite safe | First gate made in S(60): gap 264 u, centre 480 u ± a multiple of 16 u up to 96 u; `next_gate` 156 |
| KG-06 | Gate made at flight 0, centre 480 u, gap 264 u, speed 240; flight started | Held at 480 u | Score 1 after S(154), not before |
| KG-07 | As KG-06 | Held at 320 u | Over in S(123) |
| KG-08 | As KG-06 | Held at 343 u; in another run at 365 u | First: over in S(123). Second: passed, score 1 |
| KG-09 | Values at levels 0, 7, 8, 9, 11, 12, 1,012 | Read the functions | Speed 240, 310, 320, 330, 350, 360, 360; gap 264, 208, 200, 192, 192, 192, 192; interval 96, 82, 80, 78, 74, 72, 72; shift 96, 152, 160, 160, 160, 160, 160 |
| KG-10 | 200 seeds, the [driver's player](#driver) | 36,000 steps | No crash; at most 3 gates at once |
| KG-11 | 200 seeds, every gate made in KG-10 | Read it | Centre within the range of its gap; at most `shift` from the previous; a multiple of 16 u from 480 u |
| KG-12 | `flight` 5,075, `flaps` 312 | Build the details | `84 s`, `312` |
| KG-13 | New rules | First press in S(500) | `flight` 0 in S(500); first gate made in S(560) |
| KG-14 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once |
| KG-15 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots; no tilt and no ground marks with reduced motion |
| KG-16 | The scene, in flight | Pause for 300 frames, resume | The same snapshots as without the pause |

### Driver

For the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769. A press in tick 0, then a press whenever the kite is lower than 24 u below the centre of the first gate not yet passed and not rising, until the score is 20; then no presses, so the kite falls and the run ends by itself. The same player, without the limit of 20, is the one of KG-10. The recorded file is made when the game exists, because the gates depend on the generator of the engine.

## Originality

Tapping to keep something in the air and through gaps is a general idea with many examples, older than any one title. Nothing that identifies a known game is used: there is **no bird**, no pipes, no green, no ground of bricks, and no name like theirs. What is defined here by this project: the kite with its tail, gates as boxes with a band at the gap, the ceiling that never kills, the waiting state, every number and the look. Against the [checklist](../design/visual-system.md#originality-checklist): every element is drawn for the project from basic shapes, and nothing addresses children.

**Name check, 2026-12-26**, by web search; a search cannot prove that a name is free. The first working title *Glide Gap* was dropped, because a browser game called *GapGlide* has a ball that passes through gaps. For **Kite Gates** no game was found; a board game called *Kites* exists, with timers, not flight. The name stays open for the owner like Q-013.

## Simulation

**Calculated, 2026-12-26,** by a throwaway program outside the repository that follows these rules, with another random generator than Godot.

- **Passability:** the table [above](#passability).
- **A careful player:** the driver's player, without its limit, survived all 300 seeds for 40,000 steps (11 minutes), passing more than 530 gates each.
- **No press:** the kite waits; one press and nothing more crashes in step 54.

**To decide with real players:** the gap at the limit, the strength of the flap against the gravity, and whether the first 10 gates are too easy. A change before release is free ([rule](common-rules.md#difficulty)), with the passability check run again.
