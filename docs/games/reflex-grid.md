# Reflex Grid

- **Issue:** #27
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-003 to NFR-ACC-007
- **ID:** `reflex_grid`

Numbers in brackets refer to the 23 points that the charter asks of each game. **(H)** marks a project hypothesis. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Tap each target as soon as it appears. A run lasts as long as three lives.

**Loop [2].** An item appears in a cell of a grid. If it is a target, the player taps it before it goes out. If it is a decoy, the player leaves it alone. Items come faster and stay for less time.

**Win and loss [11] [12].** The game cannot be won. The run ends when the last life is lost, and only then.

## Rules

**Grid [3].** 4 columns by 6 rows. A cell is 168 × 160 u and fills the playfield without gaps, so every press belongs to exactly one cell: `cell = (y / 160) × 4 + x / 168`, from 0 to 23.

| Item | Tapped | Not tapped for its whole lifetime |
| --- | --- | --- |
| **Target** | Hit: points, streak + 1 | **Life lost** |
| **Decoy** | **Life lost** | Disappears; no effect |

| Other press | Effect |
| --- | --- |
| Empty cell | *Empty tap*: 20 points less, never below 0; streak to 0. No life is lost |
| [Locked](#cells) cell | Nothing at all |

**Life lost.** `lives` − 1; streak to 0; **all** items disappear and their cells are locked; the next item appears 45 ticks (750 ms) later. The pause shows what went wrong and prevents one mistake from causing the next. With no life left, the run is over.

### Cells

After an item leaves a cell, for any reason, the cell is **locked for 30 ticks** (500 ms): nothing appears there and presses there do nothing. A late tap on a target that has just gone out, or a double tap, is therefore neither an empty tap nor a hit on something new. This is also what prevents an unfair repeat in the same place.

### Time

`tick` is the number of steps already done. An item that appears in step *b* with lifetime *T* can be tapped in steps *b* + 1 to *b* + *T*. In step *b* + *T*, a press is handled before the item goes out, so the player wins the tie. **Reaction** = step of the hit − *b*, from 1 to *T*.

### Order of a step

1. **Presses,** in the order given. After a lost life, later presses of the step meet empty, locked cells. If the run is over, stop.
2. **Expiry,** in order of appearance: an item with `tick − born ≥ lifetime` leaves. The first target that expires costs a life and clears the grid, so one step costs at most one life here. If the run is over, stop.
3. **Appearance,** if `tick = next_spawn`; see [random generation](#random-generation).
4. `tick` + 1.

The first item appears in step 30 (500 ms).

## States and transitions

**Phases of the rules [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)` | RUNNING | 3 lives, score 0, `next_spawn` = 30 |
| RUNNING | Press on a target | RUNNING | Hit |
| RUNNING | Press on an empty or locked cell | RUNNING | Empty tap, or nothing |
| RUNNING | Press on a decoy, or a target expires; lives > 1 | RUNNING | Life lost, `next_spawn` = `tick` + 45 |
| RUNNING | The same with lives = 1 | OVER | Life lost; `is_over` |
| RUNNING | A decoy expires | RUNNING | Cell locked |
| RUNNING | `tick = next_spawn` | RUNNING | An item appears |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**States of a cell**

| From | Event | To |
| --- | --- | --- |
| EMPTY | Chosen for an item | TARGET or DECOY |
| TARGET, DECOY | Tapped, expired or cleared | LOCKED until `tick` + 30 |
| LOCKED | `tick` reaches that value | EMPTY |

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

Before `start()` the view shows the empty grid.

## Controls

**[6]** Gesture *press*, without release: `GameTouch.new(GameTouch.Gesture.PRESS)`. Every finger counts, so two thumbs can be used. No other gesture exists. A press on the edge of the screen is allowed, as [interactions](../design/interactions.md#games) states.

## Score

**[7]** For a hit with reaction *r* in ticks:

```text
streak = streak + 1
speed  = max(100 - r, 20)
factor = 100 + 10 × min(streak / 5, 10)          percent
points = speed × factor / 100
```

| | |
| --- | --- |
| Reaction 18 ticks (300 ms), 30 (500 ms), 80 and more | 82, 70, 20 points before the factor |
| Factor at a streak of 1, 5, 25, 50 and more | 100, 110, 150, 200 % |
| Empty tap | `score = max(score − 20, 0)` |
| Life lost | No points are taken; the streak is the price |

**Speed, accuracy and score.** Speed gives the base, accuracy gives the factor through the streak. The base uses the reaction in ticks and not a share of the lifetime, so an equally quick tap is worth the same at every level.

**Random tapping (H).** In a grid with at most three items, a blind press fails at least 7 times in 8. It costs points, never lets the streak grow, and hits decoys later. In the simulation, blind tapping at 10, 30 and 60 presses a second ended with a median of 0 points in under 40 s.

**Result.** Three details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `REFLEX_GRID_REACTION` | `412 ms` | Average of the hits, `(2 × 1000 × sum + 60 × hits) / (120 × hits)`. Omitted without a hit |
| `REFLEX_GRID_ACCURACY` | `93 %` | Hits as a percentage of hits + empty taps + taps on decoys, [rounded half up](common-rules.md#score). Omitted without such a press |
| `REFLEX_GRID_BEST_STREAK` | `37` | Longest streak |

### Precision of the reaction time

- One step is 16.7 ms, and a press waits for the next step. The value is therefore 0 to 16.7 ms too long, on average 8 ms.
- It also contains the delay of the screen and of the touch sensor, which the app cannot measure. It compares runs on one phone; it is not a laboratory value and not comparable between phones.
- After a frame of more than 8 ticks the game slows down, and that time is missing from the value.
- It is shown only in the result, as a whole number of milliseconds, and never stored.

## Difficulty

**[8]** `L = tick / 600`: one level each 10 s, counted also while the grid is empty after a lost life.

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `spawn_interval` | ticks | 54 (900 ms) | `max(54 − 3 × L, 21)` | 21 (350 ms) | 11 |
| `item_lifetime` | ticks | 108 (1,800 ms) | `max(108 − 6 × L, 42)` | 42 (700 ms) | 11 |
| `decoy_percent` | % | 0 | `min(4 × L, 32)` | 32 | 8 |

| Level | Begins at | Interval | Lifetime | Decoys | Targets per second |
| --- | --- | --- | --- | --- | --- |
| 0 | 0 s | 54 | 108 | 0 % | 1.1 |
| 5 | 50 s | 39 | 78 | 20 % | 1.2 |
| 10 | 100 s | 24 | 48 | 32 % | 1.7 |
| 11 and later | 110 s | 21 | 42 | 32 % | 1.9 |

- The values of the level at the step of appearance apply to that item for its whole life.
- **Shortest time to react: 700 ms.** The player has to see, decide and move the finger, about twice a second. That can be survived (H).
- Constants without a level, in `reflex_grid_tuning.gd`: `LIVES` 3, `FIRST_SPAWN` 30, `LOCK` 30, `BREAK_AFTER_LOSS` 45, `EMPTY_TAP_COST` 20, `LEVEL_TICKS` 600, `END_TICKS` 30.

## Random generation

**[9]** When an item appears, exactly two draws, in this order:

1. **Kind:** `randi_range(1, 100) ≤ decoy_percent` is a decoy, otherwise a target. The draw is made at level 0 as well.
2. **Cell:** `options[randi_range(0, n − 1)]` from the list of permitted cells in rising order.

**Permitted** is a cell that is EMPTY and does not touch the cell of a present item, not even at a corner. A finger near the edge of a cell then never meets a second item, and a decoy never lies directly beside a target. If no cell is permitted, the list of all EMPTY cells is used.

Then `next_spawn = tick + spawn_interval(L)`. An appearance is never skipped: at most 3 items exist at once, because no item lives longer than two intervals of its own level and the intervals shorten slowly, and an item and the locks of the last 30 ticks occupy only a few of the 24 cells. If both lists were nevertheless empty, nothing is drawn for the cell and the item is dropped.

**Collisions [10].** None beyond the conversion of a press into a cell. Targets appear at random *cells*, not at free positions: overlaps are impossible, and every touch area has the same size.

## Pause, restart and end

- **Pause [13].** No step runs, so lifetimes, locks and reaction stop. `on_pause` calls `GameTouch.forget()`. The countdown of 2 s shows the playfield with its items; the player can plan the next tap, which is accepted because it also helps to find the way back (H).
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** The culprit's cell keeps its mark for 30 ticks, then `finished`. With reduced motion the picture is the same.

## Presentation

**Elements [15].** The HUD belongs to the shell. The status shows `REFLEX_GRID_LIVES` with 3 to 0. Inside the playfield there is no text.

| Element | Drawing | Tokens |
| --- | --- | --- |
| Empty or locked cell | A square of 8 × 8 u in its centre | `line` |
| Target | Filled square in the centre of the cell with a dark square of a third of its side inside. Its side is `120 − 8 × (8 × age / lifetime)` u, division rounded down: from 120 to 64 u in eight steps | `amber`, `ink` |
| Decoy | Outline of a triangle pointing up, 120 u wide and high, line of 8 u, empty inside. It does not shrink | `danger` |
| Hit | A plus of 64 u | `good` |
| Empty tap | A diagonal cross of 40 u | `line` |
| Life lost | A diagonal cross of 104 u in the cell of the expired target or tapped decoy | `danger` |

- The touch area is always the whole cell, also when the target has become small. On the narrowest phone a cell is 74 × 71 dp.
- The shrinking square shows the remaining time. It is part of the rules' information and stays with reduced motion.
- **Without colour [NFR-ACC-004]:** in greyscale, a target is a bright, filled square; a decoy is an empty triangle; hit, empty tap and lost life are a plus, a small cross and a large cross.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Item appears, is cleared | Cut | Same |
| Hit, empty tap | The mark appears at once and fades out over 12 ticks | The mark stays for 12 ticks, then a cut |
| Life lost, end | The mark stays for 30 ticks | Same |

A new mark in a cell replaces an earlier one. A repeated empty tap in the same cell within 20 ticks prolongs its mark and does not draw it again.

**Flashing [NFR-ACC-005], worst case.** After an item leaves a cell, the next can appear there after 30 ticks at the earliest, so one place shows at most two items in a second. Blind tapping of an empty cell gives at most three marks in a second. Clearing three items changes about 7 % of the playfield. No particles, no shake.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `good` | Hit | Plus | [Shared](../services/audio.md#recipes) |
| `bad` | Life lost, if the run continues | Large cross, lives in the HUD | Shared |
| `empty` | Empty tap | Small cross | Own: `sounds/empty.wav`, pulse, 262 × 50, 50 ms |

There is no cue for a new level: nothing on the screen would accompany it.

## Structure

**Files [19]** in `games/reflex_grid/`: `definition.tres`, `icon.png`, `reflex_grid.tscn`, `reflex_grid.gd` (root, `MiniGame`), `reflex_grid_board.gd` (drawing), `reflex_grid_rules.gd`, `reflex_grid_tuning.gd`, `sounds/empty.wav`.

```text
ReflexGrid             Control, 672 × 960, extends MiniGame; owns rules and GameTouch
└── Board              Control, ignores touches; draws cells, items and marks in _draw
```

**Step of the view:** `rules.step(touch.take_actions())`; read `score`, `lives` and `events`; emit `score_changed`, `status_changed` and `sound_requested` when needed; pass the marks to `Board` and call `queue_redraw()` if something changed. The status is also emitted once in `_ready`, with 3 lives.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `next_spawn` | `int` | Time |
| `lives`, `score`, `streak`, `best_streak` | `int` | State |
| `hits`, `empty_taps`, `decoy_taps`, `expired`, `reaction_sum` | `int` | Totals; the last in ticks |
| `items` | `Array[PackedInt32Array]` | In order of appearance: cell, kind (0 target, 1 decoy), step of appearance, lifetime |
| `locked_until` | `PackedInt32Array`, 24 | The first `tick` at which the cell is EMPTY again; 0 at the beginning |
| `is_over` | `bool` | End |
| `events` | `PackedInt32Array` | Marks of the last step, `kind × 32 + cell`, with kind 0 hit, 1 empty tap, 2 life lost. Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns all of them except `events`, with `rng.state` in place of `rng`.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when a mark is drawn. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `reflex_grid`, Reflex Grid |
| `scene_path` | `res://games/reflex_grid/reflex_grid.tscn` |
| `sound_cues` | `good`, `bad`, `empty` |
| `icon` | Grid of 3 × 3 small squares in `line`; one large filled target in `amber`, one triangle outline in `danger` |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `REFLEX_GRID_GENRE` | Reacción | Reaction |
| `REFLEX_GRID_GOAL` | Toca cada cuadrado antes de que se apague y conserva tus 3 vidas. | Tap each square before it goes out and keep your 3 lives. |
| `REFLEX_GRID_CONTROLS` | Toca los cuadrados y evita los triángulos y las casillas vacías. | Tap the squares and avoid the triangles and the empty cells. |
| `REFLEX_GRID_LIVES` | Vidas | Lives |
| `REFLEX_GRID_REACTION` | Reacción media | Average reaction |
| `REFLEX_GRID_ACCURACY` | Precisión | Accuracy |
| `REFLEX_GRID_BEST_STREAK` | Mejor racha | Best streak |

**Performance [21].** At most 3 items, 24 cells and a handful of marks, drawn as fewer than 60 rectangles and lines. A redraw happens only when a cell, a mark or the size of a target changes. The search for permitted cells compares 24 cells with at most 3 items, about three times a second.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| Two presses on the same target in one step | The first is a hit; the second meets a locked cell: nothing |
| Press on a target in the step in which it expires | Hit; the reaction equals the lifetime |
| Press in the step in which an item appears in that cell | The press is handled first: an empty tap |
| Two targets expire in the same step | One life; the second is cleared |
| Decoy and target tapped in one step | Decoy first: life lost, the target is cleared, its press does nothing. Target first: hit, then life lost |
| Last life lost with more presses in the step | They are ignored |
| Decoy expires in the step in which a target expires | In order of appearance; the decoy never costs a life |
| `next_spawn` during the break after a lost life | It was replaced by `tick` + 45, so nothing appears earlier |
| Level rises while an item is present | The item keeps its lifetime |
| Empty tap with a score of 5 | Score 0 |
| Score at the maximum | It stays at 9,999,999; the run continues |
| Several ticks in one frame | The first receives all presses; an item can appear and lose time before it was drawn, at most 7 ticks |
| A run without any press | Ends in step 444 with 0 points and only the detail *best streak*, 0 |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`; `S(n)` is the call made when `tick` = *n*. At level 0 there are no decoys, so the times below hold for **every** seed; the test reads the cell from `items`.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| RG-01 | New rules | 30 steps; then S(30) | No item before; after it exactly one target, `born` 30, lifetime 108; `next_spawn` 84 |
| RG-02 | RG-01 | Press its cell in S(60) | Hit, reaction 30, 70 points, streak 1; the cell is locked until 90 |
| RG-03 | New rules | Hit each of the first five targets with reaction 30 | 70, 70, 70, 70, 77: score 357, streak 5 |
| RG-04 | RG-01 | Press in S(138), then in another run in no step up to S(138) | First: hit with 20 points. Second: 2 lives, no items, `next_spawn` 183 |
| RG-05 | New rules | No press | Lives lost in S(138), S(291) and S(444); over with `tick` 444; more steps change nothing |
| RG-06 | Score 70 and streak 1 | Press an EMPTY cell; twice more; four times more | 50, then 10, then 0; streak 0; lives unchanged |
| RG-07 | After a hit in S(60) | Press the same cell in S(61) and S(89), then in S(90) | Nothing, nothing, empty tap, if nothing has appeared there |
| RG-08 | Level 1 or higher; targets are hit until a decoy exists | Press the decoy | One life less, all items gone and their cells locked, next appearance after 45 |
| RG-09 | As RG-08 | Never press the decoy | It leaves after its lifetime; lives and streak unchanged |
| RG-10 | Values at levels 0, 10, 11 and 1,011; decoys at 7, 8 | Read the functions | 54, 24, 21, 21; 108, 48, 42, 42; 28 and 32 % |
| RG-11 | 200 seeds, all targets hit with reaction 20, 36,000 steps each | Observe each appearance | At most 3 items; the new cell is EMPTY and touches no item; the list of permitted cells is never empty |
| RG-12 | 1 hit with reaction 25, 1 empty tap | Build the details | `417 ms`, `50 %`, `1` |
| RG-13 | One life left, a decoy and a target present | Press decoy, then target, in one step | Over; no points for the target |
| RG-14 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once; no `bad` for the last life |
| RG-15 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots; marks do not fade with reduced motion |

**Driver** for the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769 and presses recorded from a run in which every target is hit with reaction 30 until step 1,200, followed by no presses. The run ends by itself. The recorded file is made when the game exists, because the cells depend on the generator of the engine.

## Originality

Tapping things that light up is a general idea, found in arcade machines, toys and laboratory tests. What is defined here by this project: absolute reaction in the score, the lock and the break after a mistake, the decoy as an empty triangle, the shrinking square, the name, the look and all numbers. There are no animals, holes, hammers or musical sequences. Against the [checklist](../design/visual-system.md#originality-checklist): every element is drawn for the project from basic shapes, no known title is imitated, nothing addresses children. The question to an outside person stays open until there is something to show (RV-07). No other app with this name was found ([name check](../product/store-and-ip.md#names)).

## Simulation

**Calculated, 2026-12-23,** by a throwaway program outside the repository that follows these rules, with another random generator than Godot. 400 runs for each kind of player; median, and in brackets the lowest and highest tenth.

| Player | Reaction | Duration | Score |
| --- | --- | --- | --- |
| Slow, 5 % mistakes | 700 ms | 92 s (76 to 101) | 8,000 (5,900 to 9,800) |
| Average, 3 % | 530 ms | 113 s (100 to 120) | 13,600 (10,700 to 16,600) |
| Good, 1.5 % | 430 ms | 182 s (131 to 285) | 33,100 (19,700 to 62,100) |
| No press | | 7 s | 0 |

The players are invented: their reaction varies by 20 % and they press at most once in 0.3 to 0.5 s. The numbers show that the rules end runs in one to three minutes for people of that kind, not that real people play like this. In all runs at most 3 items were present and at least 5 cells were permitted.

**To decide with real players:** level length, the two limits, the cost of an empty tap, and whether the first ten seconds are too slow. A change before release is free ([rule](common-rules.md#difficulty)).
