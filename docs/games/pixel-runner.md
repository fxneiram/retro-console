# Pixel Runner

- **Issue:** #29
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-002 to NFR-ACC-007
- **ID:** `pixel_runner`

Numbers in brackets refer to the 23 points that the charter asks of each game. **(H)** marks a project hypothesis. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Get as far as possible along a corridor and collect discs on the way. A run lasts as long as three lives.

**Loop [2].** A disc-shaped runner rolls by itself. The player presses to jump over what stands on the floor, and presses again in the air to drop at once, under what hangs from the ceiling. The corridor gets faster and its obstacles come in harder groups.

**Win and loss [11] [12].** The game cannot be won. The run ends when the last life is lost, and only then.

## Rules

**Corridor [3].** The floor is at y = 640 u and the ceiling at y = 320 u of the playfield. The space below the floor stays free, so a thumb there covers nothing. **Heights in this document are measured upwards from the floor.** The runner stays at the same x; the corridor moves to the left.

### Movement of the runner

| Name | Value |
| --- | --- |
| Drawn size | 48 × 48 u, from x = 104 to 152 |
| `JUMP_SPEED` | 960 u/s upwards |
| `GRAVITY` | 2,880 u/s², so 48 u/s less in each step |
| `DROP_SPEED` | 1,800 u/s downwards, constant; gravity does not act |
| `MIN_AIR` | 8 steps |
| `QUEUE_HEIGHT` | 96 u |

A jump lasts exactly **39 steps** (650 ms). Its highest point is **152 u**, after 19 and 20 steps. After 1 step the runner is at 15.2 u. A drop reaches the floor in 4 to 6 steps.

**A press** has one effect, which depends on the state of the runner:

| State | Condition | Effect |
| --- | --- | --- |
| FLOOR | | **Jump** |
| JUMP | Falling, and height ≤ `QUEUE_HEIGHT` | **Queue:** a new jump begins on landing. These are the last 7 steps before the floor |
| JUMP | Otherwise, `air` ≥ `MIN_AIR` | **Drop** |
| JUMP | Otherwise | Nothing. A double tap therefore does not cancel its own jump |
| DROP | | **Queue** |

`air` is the number of steps since take-off. A queue holds one jump. There is no jump height to control, so the length of a press has no meaning.

### Obstacles

| Kind | Hit area: heights | Hit area: width | How to pass |
| --- | --- | --- | --- |
| **Low**, *n* = 1 to 3 | 0 to 48 u | 48*n* − 8 u | Jump |
| **Tall**, *n* = 1 | 0 to 96 u | 40 u | Jump near the middle of the arc |
| **Hanging**, *n* = 1 to 3 | 72 to 320 u | 48*n* − 8 u | Stay on the floor, or drop in time |

**Collisions [10]** are between [rectangles](common-rules.md#numbers), after all movement of the step.

- The hit area of the runner is 40 × 40 u: x from 108 to 148, heights from `h` + 4 to `h` + 44, where `h` is the height of its lowest drawn point.
- Drawings are larger than hit areas on every side, so contact is never counted where nothing is seen to touch.
- An obstacle is dangerous on all sides. Nobody lands on it.
- In one step an obstacle moves at most 9.4 u and the runner at most 30 u. The thinnest hit area is 40 u wide and 48 u high, so nothing is jumped over between two steps.

**Life lost.** `lives` − 1; streak to 0; **everything left of the present section**, obstacles and disc, disappears. The runner continues in its movement. The next section begins with free floor, so one mistake cannot cause the next, and no invulnerable time is needed. With no life left, the run is over.

### Discs

A section may hold one disc. Its collecting area is 48 × 48 u, larger than the drawing of 32 u. Touching it with the hit area of the runner collects it. When the right edge of the area has reached or passed x = 108 without a touch, it is missed: the streak becomes 0. No other effect.

### Sections

The corridor is a chain of **sections**. Each has a *pattern*, the *level* at which it was made, and a length in **steps**, not in units:

```text
speed   = speed(level)                    subunits in a step, equal to u/s
length  = lead(level) + body(pattern)     steps
to      = from + length × speed           subunits of `distance`; the next section begins there
contact = from + (lead(level) + offset) × speed
```

*Contact* is the `distance` at which the left edge of the hit area of an object is at x = 148, the right edge of the hit area of the runner. Its screen position is `x = 148 u + (contact − distance)`. The first overlap is in the step after.

- `distance` grows in each step by the speed of the section in which the runner is. It therefore reaches every `to` **exactly**, and all of a section happens at its own speed.
- When `distance` = `to`, the section is removed and the next one gives the speed.
- The first section begins at 0 and has a lead of 60 steps in place of 44.
- While the last `to` is less than `distance` + 600 u, a further section is made with level `tick / 600`. An object first becomes visible 528 u before contact, so nothing appears in the middle of the screen. At most 4 sections exist, because none is shorter than 264 u.

### Patterns

Offsets are in steps after the lead. *Low 2* is a low obstacle with *n* = 2. A disc is given by offset and lowest height.

| No. | Pattern | From level | Body | Obstacles: offset | Disc |
| --- | --- | --- | --- | --- | --- |
| 0 | Low | 0 | 16 | Low 1: 0 | −2, 104 u |
| 1 | Beam | 0 | 26 | Hanging 2: 0 | −14, 104 u |
| 2 | Wide | 2 | 26 | Low 2: 0 | 2, 140 u |
| 3 | Post | 3 | 16 | Tall: 0 | −1, 140 u |
| 4 | Two jumps | 4 | 62 | Low 1: 0; Low 1: 46 | 23, 4 u |
| 5 | Low, beam | 5 | 50 | Low 1: 0; Hanging 3: 18 | 24, 4 u |
| 6 | Beam, low | 5 | 60 | Hanging 2: 0; Low 1: 36 | 18, 4 u |
| 7 | Post, beam | 7 | 50 | Tall: 0; Hanging 2: 20 | 26, 4 u |
| 8 | Gate | 9 | 80 | Hanging 1: 0; Low 1: 30; Hanging 2: 52 | 56, 4 u |
| 9 | Very wide | 12 | 34 | Low 3: 4 | 8, 140 u |

In every pattern and level the last obstacle has passed the runner before the section ends.

### Order of a step

`tick` is the number of steps already done; `S(n)` is the step made when `tick` = *n*.

1. **Presses,** in the order given.
2. **Movement:** `distance` + speed. In JUMP: vertical speed − 48, then height + speed; in DROP: height − 1,800; `air` + 1. If the height is 0 or less, it becomes 0: with a queue a new JUMP begins with 960 u/s, whose first movement is in the next step; otherwise FLOOR.
3. **Obstacles** of all sections present. A hit costs one life, at most one in a step. If the run is over, calculate the score and stop.
4. **Discs:** collected or missed.
5. **Score.**
6. **Sections:** leave the finished one, make new ones.
7. `tick` + 1.

## States and transitions

**States of the runner [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)` | FLOOR | 3 lives, score 0, first sections made |
| FLOOR | Press | JUMP | 960 u/s, `air` = 0 |
| JUMP | Press, falling at 96 u or less | JUMP | Queue |
| JUMP | Press, otherwise, `air` ≥ 8 | DROP | |
| JUMP | Press, otherwise | JUMP | Nothing |
| DROP | Press | DROP | Queue |
| JUMP, DROP | Height reaches 0, no queue | FLOOR | |
| JUMP, DROP | Height reaches 0, queue | JUMP | 960 u/s, `air` = 0, queue empty |
| FLOOR, JUMP, DROP | Obstacle hit, lives > 1 | Same | Life lost, section cleared |
| FLOOR, JUMP, DROP | Obstacle hit, lives = 1 | OVER | Life lost, `is_over` |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

Before `start()` the view shows the runner on the floor and the first obstacles that are in sight.

## Controls

**[6]** Gesture *press*, without release: `GameTouch.new(GameTouch.Gesture.PRESS)`. The position has no meaning. Every finger counts, so two thumbs can take turns. No other gesture exists.

## Score

**[7]**

```text
metres = distance / 3600                     1 m = 60 u
disc   = 10 + 10 × min(streak, 4)            after streak has risen: 20, 30, 40, 50, 50 …
score  = metres + sum of all discs           limited as in every game
```

A life lost takes no points; the streak is the price. Discs are always optional. In most patterns a clean passage collects the disc, so the streak rewards safe play. Pattern 1 is the exception: it can be passed without a press, but its disc asks for a jump and a drop just before the beam. The player chooses between the risk and the streak.

**Result.** Three details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `PIXEL_RUNNER_DISTANCE` | `842 m` | `metres` |
| `PIXEL_RUNNER_DISCS` | `33` | Collected discs |
| `PIXEL_RUNNER_BEST_STREAK` | `12` | Most discs without a miss or a lost life |

## Difficulty

**[8]** `L = tick / 600`: one level each 10 s. A section keeps the level at which it was made.

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `speed` | u/s | 320 | `min(320 + 10 × L, 560)` | 560 | 24 |
| `lead` | steps | 44 (733 ms) | `max(44 − 2 × L, 20)` | 20 (333 ms) | 12 |
| `patterns` | count | 2 | Patterns with *from level* ≤ L: 2, 2, 3, 4, 5, 7, 7, 8, 8, 9, 9, 9, 10 | 10 | 12 |

| Level | Begins at | Speed | Lead | Patterns | Object in sight before contact |
| --- | --- | --- | --- | --- | --- |
| 0 | 0 s | 320 | 44 | 2 | 1,650 ms |
| 5 | 50 s | 370 | 34 | 7 | 1,427 ms |
| 10 | 100 s | 420 | 24 | 9 | 1,257 ms |
| 12 | 120 s | 440 | 20 | 10 | 1,200 ms |
| 24 and later | 240 s | 560 | 20 | 10 | **943 ms** |

- **Shortest time to react: 943 ms** from the first sight of an obstacle to contact. The jump has to begin about 15 steps before contact, which leaves about 690 ms to see and decide. That can be survived (H).
- Constants without a level, in `pixel_runner_tuning.gd` with the tables above: `LIVES` 3, `FIRST_LEAD` 60, `LEVEL_TICKS` 600, `VIEW_AHEAD` 600 u, `END_TICKS` 30, and the values of [movement](#movement-of-the-runner).

## Random generation

**[9]** For each section exactly two draws, in this order:

1. **Pattern:** `randi_range(0, patterns(L) − 1)`. The table is in the order of *from level*, so this number is the number of the pattern. Repetition is allowed.
2. **Disc:** `randi_range(0, 1)`; 1 means that the disc of the pattern is present.

Presses never change what is drawn. Only the time at which a section is made matters, and that depends on `tick` alone.

### Passability

**Claim.** Whatever the player did before, and at every level, each section can be passed without losing a life. The corridor as a whole can therefore always be passed.

**Why it can be checked completely.** Within a section everything happens in whole steps at one speed. The runner has only **234** possible states (state, height, speed, `air`, queue). A section depends on nothing but its pattern and level, and from level 24 nothing changes. That is a finite number of cases.

**Calculated, 2026-12-23:** for all 10 patterns, at every level from their first to 24, going backwards from the end of the section: from **each** of the 234 states at its beginning there is a series of presses that touches nothing. Sections join only at their boundaries, where nothing of the last one is left, so the claim follows for any chain. A second program with the complete rules confirmed it: 60 runs of 18,000 steps with random presses in every lead and only then careful ones, without a lost life.

**A way through is not enough; it must be comfortable.** Beginning on the floor, each section also has a plan in which **every press may be independently early or late** by the number of steps below, and nothing is touched. A plan with the same smallest tolerance also collects the disc, except in pattern 1.

| Pattern | Smallest tolerance at any level | Example: presses at the first level, in steps from the end of the lead |
| --- | --- | --- |
| 0 Low | ± 8 | −12 |
| 1 Beam | No press needed. With the disc: ± 5 at level 0, ± 2 from level 12 | Jump −31, drop −10 |
| 2 Wide | ± 5 | −8 |
| 3 Post | ± 5 | −13 |
| 4 Two jumps | ± 7 | −14, 34 |
| 5 Low, beam | ± 3 | Jump −13, drop 12 |
| 6 Beam, low | ± 7 | 26 |
| 7 Post, beam | ± 3 | Jump −11, drop 14 |
| 8 Gate | ± 4 | Jump 19, drop 42 |
| 9 Very wide | ± 4 | −4 |

The narrowest press that a player cannot avoid has a window of 7 steps (117 ms); that of the optional disc of pattern 1 has 5 (83 ms) (H). **Anyone who changes a value of movement, obstacles, patterns, speed or lead must run this check again;** it is test PR-11.

### Reuse of obstacles

Nothing is created or freed for an obstacle. A section is a small record of numbers. `Track` draws the rectangles of the at most four present sections in `_draw`, so a pool of nodes has no use.

## Pause, restart and end

- **Pause [13].** No step runs. `on_pause` calls `GameTouch.forget()`. A jump, a drop and a queue continue after the countdown of 2 s, which shows the corridor as it was.
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** The corridor stops; the runner stays where it is under its mark for 30 ticks, then `finished`. With reduced motion the picture is the same.

## Presentation

**Elements [15].** The HUD belongs to the shell. The status shows `PIXEL_RUNNER_LIVES` with 3 to 0. There is no text inside the playfield.

| Element | Drawing | Tokens |
| --- | --- | --- |
| Floor, ceiling | Lines of 4 u over the whole width, directly below height 0 and above height 320 u | `line` |
| Floor marks | Squares of 8 × 8 u, 8 u below the floor, one each 192 u of `distance` | `line` |
| Runner | Octagon of 48 × 48 u: a square whose corners are cut by 8 u on both sides. Outline 4 u inside its edge; a notch of 8 × 8 u, 8 u from the edge | `cyan`, `text`, `ink` |
| Low, tall | Outline of 8 u around a box of 48*n* u width, 4 u wider than the hit area on both sides, and 52 or 100 u high; on it *n* triangular teeth, 48 u wide and 12 u high, pointing up. Inside `surface` | `danger`, `surface` |
| Hanging | The same from the ceiling down to height 68 u, with teeth pointing down to 56 u | `danger`, `surface` |
| Disc | Circle of 32 u in the centre of its area, with a plus of 16 u inside | `good`, `ink` |
| Collected | A plus of 40 u at the place of the disc, which stays on the screen and does not move | `good` |
| Life lost | A diagonal cross of 72 u with lines of 8 u over the runner, moving with it | `danger` |

- A runner on the floor, 48 u high, passes visibly under the teeth at 56 u.
- Bright elements lie on `bg` or `surface`; every pair is in the [contrast table](../design/visual-system.md#foregrounds-and-contrast).
- **Without colour [NFR-ACC-004]:** in greyscale the runner is a solid octagon at a fixed place, a danger is an empty box with teeth, a disc is a solid circle with a plus. High and low obstacles differ by position.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Movement of corridor and runner | Drawn between the last two steps ([interpolation](common-rules.md#pause-slow-frames-and-other-rates)) | Same; it belongs to the rules |
| Notch of the runner | Moves by a quarter turn for each 48 u of `distance`: right, bottom, left, top | Stays at the right |
| Floor marks | Move with the corridor | Not drawn |
| Disc collected | The plus appears at once and fades out over 12 ticks | It stays for 12 ticks, then a cut |
| Life lost | The rest of the section disappears at once; the cross stays for 30 ticks | Same |

A new mark replaces an earlier one of the same kind. No particles, no shake.

**Flashing [NFR-ACC-005], worst case at 560 u/s.** Each place of the notch and each place under the floor marks changes at most 2.9 times in a second. Two lost lives are at least 20 steps apart, and there are only three. An obstacle that passes a place is not a flash of feedback, but it may brighten one point more than three times in a second, first with its left and then with its right outline. The area is what counts here: all bright lines of obstacles in sight together cover at most 16,400 u² in the simulation, **2.6 %** of the playfield, which is far below the quarter of a 10° field that [WCAG 2.2](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html) takes as its limit. This is why the obstacles are not filled.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `jump` | A jump begins, also from a queue | The jump | Own: `sounds/jump.wav`, pulse, 330 × 30, 440 × 30, 60 ms |
| `drop` | A drop begins | The drop | Own: `sounds/drop.wav`, pulse, 440 × 30, 294 × 30, 60 ms |
| `good` | Disc collected | Plus | [Shared](../services/audio.md#recipes) |
| `bad` | Life lost, if the run continues | Cross, lives in the HUD | Shared |

There is no cue for a new level: nothing on the screen would accompany it.

## Structure

**Files [19]** in `games/pixel_runner/`: `definition.tres`, `icon.png`, `pixel_runner.tscn`, `pixel_runner.gd` (root, `MiniGame`), `pixel_runner_track.gd` (drawing), `pixel_runner_rules.gd`, `pixel_runner_tuning.gd`, `sounds/jump.wav`, `sounds/drop.wav`.

```text
PixelRunner            Control, 672 × 960, extends MiniGame; owns rules and GameTouch
└── Track              Control, ignores touches, clips its content; draws everything in _draw
```

**Step of the view:** keep `distance` and `height` as the previous values; `rules.step(touch.take_actions())`; read `score`, `lives` and `events`; emit `score_changed`, `status_changed` and `sound_requested` when needed, each cue at most once. In `_process`, while RUNNING, `Track` receives the interpolated values and calls `queue_redraw()`. The status is also emitted once in `_ready`, with 3 lives.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `distance` | `int` | Time; way in subunits |
| `state` | `State`: `FLOOR`, `JUMP`, `DROP`, `OVER` | See above |
| `height`, `rise`, `air` | `int` | Subunits; u/s, positive upwards; steps since take-off. All 0 on the floor |
| `queued` | `bool` | A jump waits for the landing |
| `lives`, `score`, `streak`, `best_streak` | `int` | State |
| `discs`, `disc_points` | `int` | Totals |
| `sections` | `Array[PackedInt32Array]` | In order: pattern, level, disc (0 none or gone, 1 present), cleared (0 or 1) |
| `section_from` | `int` | `from` of the first entry; the others follow by addition |
| `is_over` | `bool` | `state` is `OVER` |
| `events` | `PackedInt32Array` | What happened in the last step: 0 jump, 1 drop, 2 disc, 3 life lost. Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns all of them except `events`, with `rng.state` in place of `rng`. The rules offer `objects() -> Array[PackedInt32Array]` with kind, left contact as a value of `distance`, width, lowest and highest height of each object that is present; collision and drawing both use it, so they cannot disagree. A section is recognized as the first by `section_from` = 0.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when `Track` draws. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `pixel_runner`, Pixel Runner |
| `scene_path` | `res://games/pixel_runner/pixel_runner.tscn` |
| `sound_cues` | `jump`, `drop`, `good`, `bad` |
| `icon` | The octagon in `cyan` between an obstacle on the floor and one from the ceiling, in `danger`; floor and ceiling in `line` |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `PIXEL_RUNNER_GENRE` | Carrera | Runner |
| `PIXEL_RUNNER_GOAL` | Llega lo más lejos posible con 3 vidas y recoge los discos. | Get as far as you can with 3 lives and collect the discs. |
| `PIXEL_RUNNER_CONTROLS` | Toca para saltar y toca otra vez en el aire para caer de golpe. | Tap to jump and tap again in the air to drop at once. |
| `PIXEL_RUNNER_LIVES` | Vidas | Lives |
| `PIXEL_RUNNER_DISTANCE` | Distancia | Distance |
| `PIXEL_RUNNER_DISCS` | Discos | Discs |
| `PIXEL_RUNNER_BEST_STREAK` | Mejor racha | Best streak |

**Performance [21].** `Track` redraws in every frame, because everything moves: at most 4 sections with 3 obstacles and a disc each, so fewer than 100 rectangles and polygons, and a step compares the runner with at most 16 rectangles.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| Two presses in one step on the floor | The first jumps; the second is within `MIN_AIR`: nothing |
| Press in the step in which the runner lands | Handled first: queue, then landing, then a new jump |
| Press in the step after the landing | Jump from the floor |
| Queue, then the player no longer wants the jump | It happens; a drop is possible after 8 steps |
| Second press during a queue | Nothing more; one jump is kept |
| Drop above an obstacle | A hit |
| Obstacle and disc touched in one step | The life is lost first; the disc is gone with the section |
| Two obstacles touched in one step | One life: the first hit clears both |
| Life lost in the air | The movement continues; the next section can be passed from there |
| Life lost in the last steps of a section | The next section is not affected |
| Disc present in a cleared section | Neither collected nor missed; the streak is already 0 |
| Level rises while sections are in sight | They keep their level; the speed changes when the runner enters the next one |
| Last life lost | Metres of that step count; no disc of that step |
| Score at the maximum | It stays at 9,999,999; the run continues |
| Several ticks in one frame | The first receives all presses. The corridor jumps by up to 75 u in the picture, as the [common rules](common-rules.md#pause-slow-frames-and-other-rates) accept |
| A run without any press | Beams are passed, everything else costs a life, so the run ends soon: median 6.5 s |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`. Where patterns are named, the test replaces `sections` before the first step and sets `section_from` = 0; those times then hold for **every** seed. All sections have a disc unless stated.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| PR-01 | New rules, 200 seeds | Read `sections` | Patterns 0 and 1 only, level 0; the last `to` is at least 600 u |
| PR-02 | Pattern 1 first, no disc | Press in S(0) | Height 15.2 u after S(0); 152 u after S(18) and S(19); FLOOR after S(38) |
| PR-03 | As PR-02 | Press in S(0) and S(7); in another run S(0) and S(8) | First: no drop. Second: DROP, floor after S(11) |
| PR-04 | As PR-02 | Press in S(0) and S(31); in another run S(0) and S(32) | First: DROP. Second: queue; after S(38) JUMP with 960 u/s and height 0; 15.2 u after S(39) |
| PR-05 | Patterns 0, 1, 0, 0, 0 | No press | Lives lost in S(60), S(190) and S(250); over with `tick` 250, 22 points |
| PR-06 | Pattern 0 first | One press in S(38), S(39), S(57) or S(58) | Lives 2, 3, 3, 2 after S(75) |
| PR-07 | Pattern 0, six times | Press in S(48), S(108), S(168), S(228), S(288), S(348) | Six discs: score 25, 60, 105, 161, 216, 271 after S(58), S(118), S(178), S(238), S(298), S(358); 3 lives |
| PR-08 | Pattern 5 at level 5, then 1; the end of the lead is step *e* | Jump in S(*e* − 13); drop in S(*e* + 8), + 9, + 16 or + 17 | Life lost, none, none, life lost |
| PR-09 | Patterns 0, 1, 0, 0; in another run the disc of pattern 1 is absent | Press in S(48) and S(178) | First: score 25 after S(58), streak 0 after S(122), score 56 and streak 1 after S(188). Second: score 66 and streak 2 after S(188) |
| PR-10 | Values at levels 0, 11, 12, 23, 24, 1,024 | Read the functions | Speed 320, 430, 440, 550, 560, 560; lead 44, 22, 20, 20, 20, 20; patterns 2, 9, 10, 10, 10, 10 |
| PR-11 | All patterns, all levels from the first to 24 | The [passability](#passability) check, and that the last obstacle has passed at `to` | No failing state; the tolerances of the table or more |
| PR-12 | 60 seeds, 18,000 steps, random presses in each lead, then a way from PR-11 | Run | 3 lives; at most 4 sections; `distance` equals `to` at each change |
| PR-13 | Pattern 4 at level 4 | A hit on its first obstacle | The second obstacle and the disc are gone; one life lost in the section |
| PR-14 | 12,345 u of way, 0 discs | Build the details | `205 m`, `0`, `0` |
| PR-15 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once; no `bad` for the last life |
| PR-16 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots; no floor marks and a still notch with reduced motion |
| PR-17 | The scene, JUMP with a queue | Pause for 300 frames, resume | The jump ends as without the pause and the queued one follows |
| PR-18 | Pattern 1, then 0 | Jump in S(29), drop in S(50); in another run no drop | First: disc in S(50), 24 points, 3 lives. Second: disc in S(51), life lost in S(60) |

**Driver** for the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769 and presses recorded from a run in which no life is lost until step 1,200, followed by no presses. The run ends by itself. The recorded file is made when the game exists, because the patterns depend on the generator of the engine.

## Originality

Running by itself and jumping over obstacles is a general idea with many examples. Known titles of this kind are recognized by an animal or a person, a square that turns over rows of spikes in time with music, or roofs of a city. Nothing of that is used. What is defined here by this project: the drop as the second use of the one control, the corridor with beams, the section that clears after a mistake, distances measured in time, the rolling octagon, boxes with teeth, the look and all numbers. The player's piece is **not** a square, on purpose. The words *Pixel Runner* are descriptive, and others use them: the [name check](../product/store-and-ip.md#names) found an endless runner of the same name on Google Play, in which a hero of one pixel jumps over obstacles at a tap. The jump by a tap is common to the genre; drop, beams, sections and look are not in its description. Keeping the name is Q-013. Against the [checklist](../design/visual-system.md#originality-checklist): every element is drawn for the project from basic shapes, and nothing addresses children. The question to an outside person stays open until there is something to show (RV-07).

## Simulation

**Calculated, 2026-12-23,** by throwaway programs outside the repository that follow these rules, with another random generator than Godot. 400 runs for each kind of player; median, and in brackets the lowest and highest tenth.

| Player | Error of a press | Misread sections | Duration | Score |
| --- | --- | --- | --- | --- |
| Weak | 75 ms | 3 % | 35 s (22 to 52) | 560 (250 to 990) |
| Average | 50 ms | 1.5 % | 71 s (43 to 100) | 1,510 (800 to 2,430) |
| Good | 33 ms | 0.5 % | 141 s (89 to 198) | 3,700 (2,080 to 5,450) |
| Very good | 22 ms | 0.1 % | 198 s (143 to 285) | 5,700 (3,940 to 8,390) |
| Random, 6 presses a second | | | 3 s | 38 |
| No press | | | 6.5 s (3 to 24 in all 2,000 runs) | |

The players are invented: they know the best moment for each press, miss it by a normally distributed error with the given standard deviation, sometimes misread a section, and try for 50 to 95 % of the discs. The numbers show that the rules end runs in about half a minute to four minutes for players of that kind, not that real people play like this.

**To decide with real players:** the speed at the start, whether the drop is understood from one sentence, whether the disc of pattern 1 tempts or annoys, since it cost good players most lives, and the seven steps of the queue. A change before release is free ([rule](common-rules.md#difficulty)), with PR-11 run again.
