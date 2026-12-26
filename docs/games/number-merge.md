# Number Merge

- **Issue:** #30
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-002 to NFR-ACC-007
- **ID:** `number_merge`

Numbers in brackets refer to the 23 points that the charter asks of each game. **(H)** marks a project hypothesis. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Join equal numbers until they reach 7 and leave the board, before the board is full.

**Loop [2].** The player presses a number. It pulls in every equal number that it can *see* in a straight line and grows by one for each. If it now sees its new value, it pulls again by itself. Then new numbers arrive, in places that were announced one move earlier.

**Win and loss [11] [12].** The game cannot be won. The run ends when the board is full and no number sees an equal one, and only then. There is no time limit.

## Rules

**Board [3].** 5 × 5 cells, numbered by rows from the top left: `cell = row × 5 + column`. A cell is empty or holds a number from **1 to 6**. An empty cell may carry an **arrival**: the announced value of a number that will stand there after the current move.

**Sight.** From a number, look up, right, down and left. In each direction only the **first** number met counts; empty cells and arrivals do not block. If that number is equal, it is *seen*. Sight is mutual. A number that sees at least one equal is **awake**, any other is **still**.

### A move

1. **Press** an awake number: it becomes the *target*. A press on anything else does nothing and costs nothing.
2. **Wave.** All equal numbers that the target sees, *k* = 1 to 4, travel to it for `PULL_TICKS` = 20 ticks (333 ms). Then **all of them merge at once**: their cells become empty and the target grows from *v* to **v + k**. The order among them therefore has no meaning.
3. **Seven.** If the target is now 7 or more, it leaves the board and its cell is empty. The move has no further wave.
4. **Chain.** Otherwise, if the target sees its new value, the next wave begins at once, with the same target. Only the target pulls; other numbers that have become awake wait for the player.
5. **Growth,** when no wave follows: every arrival becomes a number, and new arrivals are [drawn](#random-generation).
6. **While no number is awake** and an empty cell exists, step 5 is repeated at once.
7. If no number is awake and no cell is empty, the run is over.

What follows from this:

- An arrival never finds its cell taken: a move only empties cells, because the target stays in its place.
- Arrivals exist exactly when an empty cell exists. Each repetition in step 6 fills at least one cell, so there are at most 25.
- **Game over is never early.** With an empty cell left there is always another move. On a full board sight reaches only the four neighbours, so the end means exactly: 25 numbers and no two equal side by side.
- A wave raises the target by at least 1, so a move has at most 6 waves and takes at most 120 ticks (2 s).

### Order of a step

`tick` is the number of steps already done; `S(n)` is the step made when `tick` = *n*.

1. **Presses,** in the order given. If the run is over, stop.
2. **Time:** in PULL, if `tick − since ≥ PULL_TICKS`: merge, points, then the next wave (`since` = `tick`) or growth, level and end.
3. `tick` + 1.

A press in S(*n*) with *w* waves therefore ends in S(*n* + 20*w*); the next press counts from S(*n* + 20*w* + 1).

## Worked examples

A digit is a number, `.` an empty cell, a letter an arrival: `a` = 1, `b` = 2 to `f` = 6. Rows and columns count from 0. Each board shows the state **before** the move; the next one shows its result. The arrivals come from the model's generator, not from Godot's.

```text
   1            2            3            4            5
. . . a b    b 2 b 1 2    2 . 2 1 2    3 b . 1 2    3 2 a 1 2
. . 2 . 1    . . 2 . 1    . . 2 b 1    . . 2 2 1    . . 2 2 1
. . 1 . 2    . . 1 b 2    . a 1 2 2    b 1 1 2 2    2 1 1 2 .
. . . 2 2    . 1 . 3 .    . . . 3 .    . a . 3 .    . 1 . 3 .
2 a 2 . .    2 1 2 . 1    . 5 a . 1    . 5 1 . 1    b 5 b . 3

   6            7            8            9          after 9
3 2 1 1 2    3 . . 5 .    3 . . a .    3 . . 1 .    3 . . 1 .
. . . 2 1    . . . . 1    a . . b 1    1 . 1 2 1    b a 3 . 1
a . 5 . .    1 b 5 a .    1 2 5 1 .    4 . 5 1 a    4 . 5 1 1
. 1 . 3 b    a 1 . 3 2    1 1 . . 2    . 1 . a 2    b 1 . 1 2
2 5 2 b 3    2 5 2 2 3    2 . . . .    . 2 b . 1    . 2 2 . 1
```

| Move | Press (row, column) | What happens | Points |
| --- | --- | --- | --- |
| – | (1, 2) = 2 | **Blocked:** it sees 1 on the right and 1 below. Nothing | – |
| 1 | (3, 3) = 2 | Sees the 2 on its right; becomes 3. The arrivals 1, 2, 1 grow, but nothing is awake: **extra growth** of three more | 30 |
| 2 | (4, 1) = 1 | Pulls the 1 above, becomes 2; now sees 2 above, right and left: **chain**, 2 + 3 = 5 | 20 + 300 = 320 |
| 3 | (0, 0) = 2 | Pulls the 2 at (0, 2) across an empty cell; becomes 3 | 30 |
| 4 | (4, 4) = 1 | Pulls the 1 at (4, 2), becomes 2; pulls the 2 above at (2, 4); becomes 3 | 20 + 60 = 80 |
| 5 | (2, 2) = 1 | Pulls the 1 on its left, becomes 2; sees 2 above, right and left; becomes 5 | 320 |
| 6 | (0, 3) = 1 | Pulls the 1 on its left, becomes 2; sees 2 right, below and left; becomes 5 | 320 |
| 7 | (4, 3) = 2 | Three waves: 2 + 1 = 3, then 3 above and right = 5, then 5 above and left = **7**, which leaves | 30 + 200 + 420 + 200 = 850 |
| 8 | (2, 0) = 1 | Pulls the 1 below, becomes 2; sees 2 right and below; becomes 4. One extra growth | 20 + 160 = 180 |
| 9 | (1, 2) = 1 | Pulls the 1 on its left, becomes 2; pulls the 2 on its right; becomes 3 | 80 |

**The end of a run.** The press on the 3 at (4, 3) merges two 3 into 4, which sees the 4 at (4, 1) and becomes 5. The 1 arrives at (1, 2). Nothing is awake, so the two freed cells (4, 1) and (4, 2) are filled by extra growth, here with 1 and 4. The run would go on if the first were 2, the second 1 or 5, or both equal:

```text
before        after
3 1 3 6 2     3 1 3 6 2
2 6 a 3 1     2 6 1 3 1
6 1 4 5 2     6 1 4 5 2
4 2 1 6 5     4 2 1 6 5
2 4 3 3 6     2 1 4 5 6      over
```

## States and transitions

**Phases of the rules [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)`, a number is awake | READY | First board, score 0 |
| (none) | The same, full board and none awake (possible, practically never seen) | OVER | `is_over` from the start, 0 points |
| READY | Press on an awake number | PULL | `moves` + 1, `wave` = 1, `since` = `tick` |
| READY | Any other press | READY | Nothing |
| READY | Time passes | READY | Nothing |
| PULL | Any press | PULL | Nothing; it is not kept |
| PULL | 20 ticks; the target is below 7 and sees its value | PULL | Merge, points; `wave` + 1, `since` = `tick` |
| PULL | 20 ticks; otherwise; a number is awake after growth | READY | Merge, points, perhaps a seven; growth |
| PULL | The same, no number awake and the board full | OVER | The same; `is_over` |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**States of a cell**

| From | Event | To |
| --- | --- | --- |
| EMPTY | Drawn as an arrival | ARRIVAL |
| ARRIVAL | Growth | NUMBER |
| NUMBER | Pulled in, or reached 7 | EMPTY |
| NUMBER | Target of a wave, result below 7 | NUMBER, higher |

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

Before `start()` the view shows the first board.

## Controls

**[6]** Gesture *press*, without release: `GameTouch.new(GameTouch.Gesture.PRESS)`. Every finger counts. No other gesture exists.

A cell has a side of 112 u, the [smallest target](../design/screens.md#minimum-sizes), and a gap of 16 u; the first begins at (24, 168) in the playfield. With `dx = x − 24` and `dy = y − 168`: both must be 0 or more, `dx / 128` and `dy / 128` are column and row if below 5, and `dx mod 128` and `dy mod 128` must be below 112. Otherwise the press belongs to no cell.

## Score

**[7]** For each wave, with `v + k` the new value even if it is above 7:

```text
points = 10 × (v + k) × k × wave            wave = 1, 2, 3 … within the move
seven  = 200 more, when v + k ≥ 7
```

Three things are worth more than a simple pair: high numbers, several numbers in one wave, and chains. Time gives no points. The score is limited [as in every game](common-rules.md#score).

**Result.** Three details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `NUMBER_MERGE_SEVENS` | `9` | Targets that reached 7 or more |
| `NUMBER_MERGE_MOVES` | `52` | Moves |
| `NUMBER_MERGE_CHAIN` | `4` | Most waves in one move; 0 without a move |

## Difficulty

**[8]** `L = moves / 10`. The move that has just been made is counted before its growth, so the arrivals drawn at the end of move 10 already use level 1.

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `highest_arrival` | value | 2 | `min(2 + L, 6)` | 6 | 4 |
| `arrivals` | count | 3 | Below level 5: 3; levels 5 to 7: 4; from level 8: 5 | 5 | 8 |

| Level | From move | Arrivals | Values |
| --- | --- | --- | --- |
| 0 | 0 | 3 | 1 to 2 |
| 1 | 10 | 3 | 1 to 3 |
| 2 | 20 | 3 | 1 to 4 |
| 3 | 30 | 3 | 1 to 5 |
| 4 | 40 | 3 | 1 to 6 |
| 5 | 50 | 4 | 1 to 6 |
| 8, 10 and later | 80 | 5 | 1 to 6 |

- **Shortest time to react:** none is needed; the board waits.
- **Survivable at the limit (H):** the best simulated player reaches level 8 in most runs and then goes on for dozens of moves.
- Constants without a level, in `number_merge_tuning.gd` with the tables above: `FIRST_NUMBERS` 8, `PULL_TICKS` 20, `SEVEN` 7, `SEVEN_BONUS` 200, `MOVES_PER_LEVEL` 10, `END_TICKS` 30.

## Random generation

**[9]** Drawing uses the [shuffle](common-rules.md#generators) and `randi_range(1, highest_arrival(L))`, in exactly this order:

1. **First board,** in `_init`: shuffle the list 0 to 24; the first 8 are the cells of the first numbers; draw their values in that order.
2. **Arrivals,** after the first board and at every growth, when the old ones have become numbers: list the empty cells in rising order, shuffle the whole list, take the first `arrivals(L)` or as many as there are; draw their values in that order. With no empty cell nothing is drawn.
3. In `_init`, step 6 of [a move](#a-move) then applies. In the model it was needed in 1 % of the first boards.

The number of draws depends on the empty cells, and so on the player. The same seed and the same presses give the same run.

**Collisions [10].** None beyond the conversion of a press into a cell. The way of a pulled number is free by definition, because sight stops at the first number.

## Pause, restart and end

- **Pause [13].** No step runs. `on_pause` calls `GameTouch.forget()`. A wave continues after the countdown of 2 s. Seeing the board meanwhile gives nothing, because there is no time limit.
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** The full board stays for 30 ticks with every number still, then `finished`. With reduced motion the picture is the same.
- **A run without a press has no end of its own;** the session pauses it after 120 s, as in [Memory Grid](memory-grid.md#pause-restart-and-end).

## Presentation

**Elements [15].** The HUD belongs to the shell. The status shows `NUMBER_MERGE_SEVENS` with the sevens so far. Inside the playfield there are only digits, written with `str()`, no words.

| Element | Drawing | Tokens |
| --- | --- | --- |
| Empty cell | A square of 8 × 8 u in its centre | `line` |
| Arrival | Digit of 40 u in the centre; at each corner of the cell an angle with arms of 16 u, line of 4 u | `text_dim`, `line` |
| Still number | Fill, outline of 4 u, digit of 72 u in the centre | `surface`, `line`, `text_dim` |
| Awake number | Fill, outline of **8 u**, digit of 72 u, and a **bar** of 40 × 8 u, 8 u above the lower outline | `surface`, `amber` |
| Merge | A plus of 24 u with arms of 8 u in the top right corner of the target, 12 u from the edges | `good` |
| Seven | A plus of 64 u with arms of 16 u in the centre of the cell | `good` |

- Digits are centred on their cell with the metrics of the font; a digit of 72 u is 39 u wide.
- Showing which numbers are awake is deliberate. The question is *which* move, not whether there is one; without the mark a player would search a full board for the last pair.
- During a move every other number keeps the look it had at the press. Looks change once, at its end.
- **Without colour [NFR-ACC-004]:** in greyscale a number has a digit; awake has a thick edge and a bar, still a thin edge; an arrival is a small digit in open corners. No meaning depends on colour. Colour does not show the value, so nobody has to learn a scale of colours.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Wave | The pulled numbers move in a straight line to the target, position `from + (to − from) × age / 20`, drawn below it | They stay in their cells and disappear at the merge |
| Merge | The new digit is a cut; the plus appears at once and fades out over 12 ticks | The plus stays for 12 ticks, then a cut |
| Seven | The plus appears at once and fades out over 20 ticks, over whatever the cell now holds | It stays for 20 ticks, then a cut |
| Growth, change between awake and still | Cut | Same |

The move takes the same number of ticks in both settings, because waves belong to the rules.

**Flashing [NFR-ACC-005], worst case.** A merge can happen in one place every 20 ticks, 3 times in a second at most, and looks change once in a move, which takes 21 ticks or more. At most 21 of 25 cells changed in one move of the simulation. An awake number has about 4,500 u² of bright drawing, so even 25 of them are 17 % of the playfield. No particles, no shake.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `good` | A merge below 7 | Small plus, new digit | [Shared](../services/audio.md#recipes) |
| `seven` | A merge that reaches 7 or more, in place of `good` | Large plus, sevens in the HUD | Own: `sounds/seven.wav`, pulse, 784 × 60, 1,047 × 60, 1,319 × 120, 240 ms |

A press without effect is silent, as in the [console](../design/interactions.md#cues-of-the-console). There is no cue for a new level: nothing on the screen would accompany it.

## Structure

**Files [19]** in `games/number_merge/`: `definition.tres`, `icon.png`, `number_merge.tscn`, `number_merge.gd` (root, `MiniGame`), `number_merge_board.gd` (drawing), `number_merge_rules.gd`, `number_merge_tuning.gd`, `sounds/seven.wav`.

```text
NumberMerge            Control, 672 × 960, extends MiniGame; owns rules and GameTouch
└── Board              Control, ignores touches; draws cells, numbers and marks in _draw
```

**Step of the view:** `rules.step(touch.take_actions())`; read `score`, `sevens` and `events`; emit `score_changed`, `status_changed` and `sound_requested` when needed; pass the marks to `Board`; call `queue_redraw()` in PULL, while a mark fades, and when something changed. The status is also emitted once in `_ready`, with 0. `Board` keeps which numbers were awake at the press until the phase leaves PULL.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `since` | `int` | Time; beginning of the wave |
| `phase` | `Phase`: `READY`, `PULL`, `OVER` | See above |
| `cells` | `PackedInt32Array`, 25 | 0 empty, 1 to 6 |
| `arrivals` | `PackedInt32Array`, 25 | 0 none, 1 to 6 |
| `target`, `wave` | `int` | Cell or −1; number of the wave or 0 |
| `pulled` | `PackedInt32Array` | Cells of the wave, in the order up, right, down, left |
| `score`, `moves`, `sevens`, `longest_chain` | `int` | State |
| `is_over` | `bool` | `phase` is `OVER` |
| `events` | `PackedInt32Array` | What happened in the last step, `kind × 32 + cell`: kind 0 merge, 1 seven. Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns all of them except `events`, with `rng.state` in place of `rng`. The rules also offer `cell_at(x, y) -> int`, −1 for none, and `seen_from(cell) -> PackedInt32Array`, used by the rules and by `Board`, so that the mark and the effect cannot disagree.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when a wave or a mark is drawn. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `number_merge`, Number Merge |
| `scene_path` | `res://games/number_merge/number_merge.tscn` |
| `sound_cues` | `good`, `seven` |
| `icon` | A large square outline in `amber` in the centre; four small filled squares in `text`, one on each side, each joined to it by a line in `line`. No digit |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `NUMBER_MERGE_GENRE` | Números | Numbers |
| `NUMBER_MERGE_GOAL` | Une números iguales hasta llegar a 7 y no dejes que se llene el tablero. | Join equal numbers until they reach 7 and do not let the board fill up. |
| `NUMBER_MERGE_CONTROLS` | Toca un número de borde grueso: atrae a los iguales que ve en línea recta. | Tap a number with a thick edge: it pulls in the equal ones it sees in a line. |
| `NUMBER_MERGE_SEVENS` | Sietes | Sevens |
| `NUMBER_MERGE_MOVES` | Jugadas | Moves |
| `NUMBER_MERGE_CHAIN` | Cadena más larga | Longest chain |

**Performance [21].** At most 25 cells, fewer than 200 rectangles and 25 digits. Sight from all cells compares at most 25 × 8 cells and is calculated once after each growth. While nobody presses, nothing is redrawn.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| Press on a still number, an arrival, an empty cell or a gap | Nothing; no move is counted |
| Two awake numbers pressed in one step | The first is the target; the second does nothing |
| The two numbers of a pair | Either may be pressed; the result stands where the player pressed |
| Two equal numbers with another number between them | They do not see each other |
| An arrival lies between two equal numbers | It does not block now; after the move it does |
| Two equal numbers in one direction | Only the nearer is pulled; the farther may no longer be equal afterwards |
| 6 that sees four 6 | 10: one seven, 600 points |
| Another number is 7 | Impossible: no number above 6 ever stands on the board |
| Arrivals that become awake at once | They wait for a press; they do not merge by themselves |
| The board becomes completely empty | Growth, repeated until a number is awake |
| Fewer empty cells than arrivals | One for each empty cell |
| Full board, one pair left | The move frees at least one cell; it is filled at the next growth, and the run goes on if a pair exists then |
| Press during a wave, also in the step in which it ends | Presses are handled first: nothing |
| Pause during a wave | The remaining ticks run after the countdown |
| Score at the maximum | It stays at 9,999,999; the run continues |
| Several ticks in one frame | The first receives all presses; a wave is shown for at least 13 ticks |
| Board over at `_init` | The view finishes after its first step: 0 points, details 0, 0, 0 |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`. Where a board is given, the test replaces `cells` and `arrivals` before the first step; the results then hold for **every** seed. Rows not written are empty.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| NM-01 | New rules, 200 seeds | Read the board | At least 8 numbers, all 1 or 2; 3 arrivals in empty cells; at least one awake; READY |
| NM-02 | Row 0: `1 . . 1 .` | Press cell 0 in S(0) | After S(19) both 1 still there and 0 points; after S(20) cell 0 = 2, 20 points, 1 move, READY |
| NM-03 | Row 0: `1 2 . 1 1` | Press cell 0, then an empty cell, then a gap | Nothing; 0 moves |
| NM-04 | 2 in the cells 2, 10, 12, 14, 22 | Press cell 12 | 6 in cell 12, 240 points |
| NM-05 | 6 in the same cells | Press cell 12 | Cell 12 is empty before the growth; 1 seven, 600 points |
| NM-06 | Board 7 of the [examples](#worked-examples) | Press cell 23 in S(0) | 30 points after S(20), 230 after S(40), 850 after S(60); then 1 seven, longest chain 3 |
| NM-07 | Boards 1 to 9, each by itself | Its press | The points of the table; the arrivals of the board have become numbers |
| NM-08 | Row 0: `1 . . . 1`; arrival 5 in cell 12 | Press cell 0 | 2 in cell 0 and 5 in cell 12, and by extra growth at least one awake number |
| NM-09 | The board *before* of the end | Press cell 23, 200 seeds | 140 points; full board; over exactly when cell 21 is not 2, cell 22 is neither 1 nor 5, and the two differ |
| NM-10 | As NM-02 | Press cells 0 and 3 in S(0), cell 3 in S(10) and S(20) | One move; the result stands in cell 0 |
| NM-11 | Values at moves 0, 9, 10, 39, 40, 49, 50, 79, 80, 1,080 | Read the functions | Highest 2, 2, 3, 5, 6, 6, 6, 6, 6, 6; arrivals 3, 3, 3, 3, 3, 3, 4, 4, 5, 5 |
| NM-12 | 200 seeds, random awake numbers pressed to the end | After every move | No arrival on a number; no number above 6; as many arrivals as the smaller of `arrivals(L)` and the empty cells; over exactly if the board is full and nothing is awake; at most 120 ticks for a move |
| NM-13 | Any board | `cell_at` for the centre, the four corner units and one unit outside each side of every cell | The cell for the first five; another result outside |
| NM-14 | 9 sevens, 52 moves, longest chain 4 | Build the details | `9`, `52`, `4` |
| NM-15 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once; `seven` and `good` never in the same step |
| NM-16 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots; pulled numbers do not move with reduced motion |
| NM-17 | The scene, PULL | Pause for 300 frames, resume | The wave ends after the same number of ticks as without the pause |

**Driver** for the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769; every 130 ticks a press on the awake number with the lowest cell, until the run is over. In the model such runs had a median of 42 moves, and at most 143 in 300 runs. The recorded file is made when the game exists, because the boards depend on the generator of the engine.

## Originality

Combining equal numbers is a general idea with many well-known examples, so this game is compared with them point by point.

| | Well-known swipe games (*2048*, *Threes!*) | *Just Get 10* | *Tap n Merge* | **Number Merge** |
| --- | --- | --- | --- | --- |
| Action | A swipe moves every tile | Tap a group of adjacent equals | Tap a block, move it to a free place | Press one number; it pulls the equals it **sees** |
| What merges | Two tiles that collide | An adjacent group | At least three connected | One to four from the four directions, across empty cells |
| Result | Double, or 1 + 2 and then doubles | One more | A higher number | One more **for each** number pulled |
| Chain | None in a move | Not stated | Not stated | The target pulls again |
| Top | Grows without a practical end | 10 and higher | Not stated | 7 **leaves the board** |
| New numbers | One tile after a swipe | Not stated | Three or four after a move without a connection, or by time | Announced one move ahead in their places |
| Board and look | 4 × 4, colour for each value | Not compared | Not compared | 5 × 5; one look for all values; edge shows what is awake |

Nothing of their names, layouts, colours, numbers or texts is used. Against the [checklist](../design/visual-system.md#originality-checklist), with the special care it asks for this game: every element is drawn for the project from basic shapes, no known title is imitated, nothing addresses children. The words *Number Merge* are descriptive and similar names are common in the stores; the [name check](../product/store-and-ip.md#names) found the same name on Google Play for a game with other rules (rows that rise, blocks dragged together); keeping it is Q-013. The question to an outside person stays open until there is something to show (RV-07).

**Three games found with the name check** (#38), from their descriptions: *Magnetic Merge* by Puzzled Pixel: blocks are slid, equal numbers attract each other and **double**; *Magnetic Merge: Number Master* by Artem Lanin: a tile is **placed** and joins equal neighbours, one number higher; *Magnetic Merge* of MAD BRICKS: coloured balls, no numbers. The first shares the idea that equal numbers attract. Number Merge has no sliding and no doubling; what is pulled depends on sight in four lines, and each number pulled adds one.

**Sources, 2026-12-23:** the store pages of [Just get 10](https://apps.apple.com/us/app/just-get-10/id1070851284) and [Tap n Merge](https://apps.apple.com/us/app/tap-n-merge/id1471084647), and an [article on 2048 and Threes!](https://junyu33.github.io/en/2024/12/24/threes), read through a summarizing tool. The 4 × 4 board, the colours and the single merge of the swipe games are general knowledge. The three *Magnetic Merge* pages, read the same way: [Puzzled Pixel](https://appgoblin.info/apps/com.puzzledpixel.magneticblocks), [Artem Lanin](https://apps.apple.com/us/app/id6450745805?l=en-us), [MAD BRICKS](https://apps.apple.com/us/app/magnetic-merge/id1622410953?uo=4). A search cannot prove that no similar game exists.

## Simulation

**Calculated, 2026-12-23,** by a throwaway program outside the repository that follows these rules step by step, with another random generator than Godot. It confirmed NM-01 to NM-12, the boards and the points of the examples. 1,000 runs for each kind of player (400 for *good*); median, and in brackets the lowest and highest tenth.

| Player | Chooses | Time per move | Duration | Moves | Sevens | Score |
| --- | --- | --- | --- | --- | --- | --- |
| Random | Any awake number | 1 s | 56 s (35 to 99) | 35 (23 to 62) | 2 | 5,320 (2,780 to 12,460) |
| Weak | Half of the moves at random | 2 s | 140 s (71 to 275) | 52 (27 to 103) | 9 | 12,250 (4,460 to 28,920) |
| Average | One in five at random | 2.5 s | 211 s (99 to 452) | 66 (31 to 140) | 17 | 17,890 (6,280 to 47,330) |
| Good | Looks two moves ahead | 3.5 s | 530 s (208 to 1,592) | 125 (50 to 370) | 53 | 46,940 (12,520 to 159,240) |

A choice that is not random prefers the board with the most empty cells and awake numbers after the arrivals. The players are invented. The numbers show that the choice of the move matters, by a factor of three to four in moves, and that most runs end within one to eight minutes; the best runs of a careful player can last much longer. They do not show that real people play like this.

**To decide with real players:** whether *sight* is understood from one sentence, the length of the longest runs, the 333 ms of a wave, and whether the mark of awake numbers helps too much. A change before release is free ([rule](common-rules.md#difficulty)).
