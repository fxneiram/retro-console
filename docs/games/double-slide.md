# Double Slide

- **Issue:** #92
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-002 to NFR-ACC-007
- **ID:** `double_slide` (working title, open for the owner like [Q-013](../specification/unresolved-questions.md))
- **Owner decision, 2026-12-26:** a classic, simple sliding game: a 4 × 4 board, a swipe moves every tile, two equal tiles that meet become one of double value. [Number Merge](number-merge.md) stays as a game of its own.

Numbers in brackets refer to the 23 points that the charter asks of each game. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Build tiles of the highest value possible, and score as many points as possible, before the board is stuck.

**Loop [2].** The player swipes up, right, down or left. Every tile slides as far as it can in that direction; two equal tiles that meet become one tile of double value, and its value is added to the score. If anything moved, a new tile of 2, or sometimes 4, appears in an empty cell. Then the player looks for the next swipe.

**Win and loss [11] [12].** The game cannot be won: reaching a tile of 2,048 changes nothing, and play goes on. The run ends when no swipe would change the board, and only then. There is no time limit.

## Rules

**Board [3].** 4 × 4 cells, numbered by rows from the top left: `cell = row × 4 + column`. A cell is empty or holds a tile. A tile is stored as its **level** *k* ≥ 1 and shows the value 2^*k*: level 1 is 2, level 11 is 2,048. Only levels are stored; values are only shown and counted.

### A swipe

The four **lines** of a swipe are the rows (left, right) or the columns (up, down). Each line is read from the edge that the tiles move towards: for a swipe to the left from column 0 to 3, to the right from column 3 to 0, up from row 0 to 3, down from row 3 to 0.

In each line, independently:

1. Take the tiles in reading order, without the empty cells.
2. Walk through them. If a tile and the next one have the same level, they become **one tile of level *k* + 1**, the **merged** tile, and the walk goes on after both. Otherwise the tile stays as it is.
3. Put the result at the edge, in reading order; the rest of the line is empty.

What follows from this:

- **A tile merges at most once in a swipe.** 2, 2, 4 to the left gives 4, 4, not 8.
- Merging starts at the edge: 2, 2, 2 to the left gives 4, 2; to the right, 2, 4.
- 2, 2, 2, 2 gives 4, 4.

A swipe **changes** the board if any cell differs afterwards. Only then:

- `moves` + 1; `score` + the value of every merged tile, 2^(*k* + 1) each.
- A **new tile** is [drawn](#random-generation) into an empty cell. A swipe that changes the board always leaves at least one empty cell or has made one by a merge, so a place always exists.
- If now no swipe in any direction would change the board, the run is over.

A swipe that changes nothing is ignored completely: no move, no new tile, no sound.

**Start.** The board is empty; two new tiles are drawn, one after the other.

### Order of a step

1. Every swipe of the step, in order, as above. Swipes after the end are ignored.
2. Upkeep: `tick` + 1.

Each swipe is complete in the step: the rules know no animation. The [view](#presentation) shows the last swipe over 6 ticks.

## States and transitions

**Phases of the rules [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)` | PLAYING | Two new tiles |
| PLAYING | Swipe that changes nothing | PLAYING | Nothing |
| PLAYING | Swipe that changes the board, a swipe still possible after it | PLAYING | Slide, merges, score, `moves` + 1, new tile |
| PLAYING | Swipe that changes the board, no swipe possible after the new tile | OVER | The same, then `is_over` |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**States of a cell:** EMPTY and TILE. A cell becomes TILE by a slide into it, a merge or a new tile, and EMPTY when its tile slides away or merges into another.

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks; the last swipe is still shown |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

## Controls

**[6]** Gesture *swipe*: `GameTouch.new(GameTouch.Gesture.SWIPE)`, so a swipe of at least 48 u counts once per touch, in its main direction ([interactions](../design/interactions.md#limits-for-games)). The place of the swipe does not matter. No other gesture exists.

**Not Number Merge again.** In Number Merge one number is pressed and pulls the equal numbers it sees, values grow by one up to 7, and new numbers are announced. Here every tile moves with each swipe, two equal tiles double, nothing is announced, and the board is the classic 4 × 4.

## Score

**[7]**

```text
score = sum of the values of all merged tiles      limited as in every game
```

**Result.** Two details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `DOUBLE_SLIDE_BEST` | `512` | The value of the highest tile on the board at the end, digits only |
| `DOUBLE_SLIDE_MOVES` | `231` | `moves` |

The status shows `DOUBLE_SLIDE_BEST` with the value of the highest tile; it is sent once in `_ready` and again whenever it grows.

## Difficulty

**[8]** No level and no time: the board itself grows harder as it fills, because the tiles grow while the board stays at 16 cells. The only constant of chance is `FOUR_IN` = 10: a new tile is a 4 in one draw out of ten.

| Name | Value |
| --- | --- |
| `SIZE` | 4 |
| `FOUR_IN` | 10 |
| `SLIDE_TICKS` | 6 (100 ms), view only |
| `END_TICKS` | 30 |

## Random generation

**[9]** One generator; two draws for each new tile, in this order:

1. **Place:** the empty cells in rising order; `randi_range(0, count − 1)` chooses one.
2. **Value:** `randi_range(0, FOUR_IN − 1)`; 0 gives level 2 (a 4), anything else level 1 (a 2).

At the start the first tile is drawn completely before the second. The same seed and the same swipes give the same run.

**Collisions [10].** None: tiles live in cells and the rules above decide every meeting.

## Pause, restart and end

- **Pause [13].** No step runs. `on_pause` calls `GameTouch.forget()`, so a swipe started before the pause does not count after it.
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** The last swipe is shown, the board stays for 30 ticks, then `finished`.

## Presentation

**Elements [15].** The HUD belongs to the shell. There is no text inside the playfield other than the values of the tiles.

| Element | Drawing | Tokens |
| --- | --- | --- |
| Board | A frame of 656 × 656 u around the centre (336, 480), outline 4 u; 16 empty cells of 144 u with gaps of 16 u, each an outline of 2 u | `line` |
| Tile, levels 1 to 6 | A box of 144 u filled with `surface`, an outline of 8 u in the colour of its level; the value centred in `text` | Outline by level: 1 `line`, 2 `cyan`, 3 `good`, 4 `amber`, 5 `violet`, 6 `danger` |
| Tile, level 7 and higher | A box filled with the colour of level *k* − 6, the value in `ink` | As above, repeated |
| Value | The default font of the theme: 64 u for 1 or 2 digits, 52 u for 3, 40 u for 4, 32 u for 5 or 6 | `text` or `ink` |

- **Without colour [NFR-ACC-004]:** the value is written on every tile, so colour only supports it. Filled and outlined tiles also separate the high levels from the low ones in greyscale.
- **Originality of the look:** no beige board and no warm scale of tile colours; the tiles use the tokens of the console, outlined first and filled later.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Slide | Each tile moves from its old cell to its new one in 6 ticks, eased out | Cut |
| Merge | Both tiles slide to the cell; the merged tile is drawn 10 % larger in the last 2 ticks of the slide | Cut, no growth |
| New tile | Appears after the slide, growing from 50 % to full size in 6 ticks | Cut |
| A swipe during an animation | The animation jumps to its end, then the new swipe is shown | Same |

**Flashing [NFR-ACC-005], worst case.** Nothing blinks. One swipe moves at most 16 tiles for 100 ms, and swipes are made by the player.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `slide` | A swipe that changes the board, without a merge | The tiles move | Own: `sounds/slide.wav`, pulse, 330 × 25 |
| `merge` | A swipe that changes the board with at least one merge | The merged tile grows | Own: `sounds/merge.wav`, pulse, 440 × 25 then 554 × 25 |
| `good` | The highest tile reaches a value of 128 or more for the first time in the run | The new highest tile, the status | [Shared](../services/audio.md#recipes) |

At most one cue of `slide` and `merge` per step; `good` may come with `merge`.

## Structure

**Files [19]** in `games/double_slide/`: `definition.tres`, `icon.png`, `double_slide.tscn`, `double_slide.gd` (root, `MiniGame`), `double_slide_board.gd` (drawing), `double_slide_rules.gd`, `double_slide_tuning.gd`, `sounds/slide.wav`, `sounds/merge.wav`.

```text
DoubleSlide            Control, 672 × 960, extends MiniGame; owns rules and GameTouch
└── Board              Control, ignores touches, clips its content; draws everything in _draw
```

**Step of the view:** `rules.step(touch.take_actions())`; if a swipe changed the board, hand its paths to `Board`; emit `score_changed`, `status_changed` and `sound_requested` when needed. While RUNNING, `Board` counts the ticks of its animation in `_physics_process` of the root and draws between them in `_process`.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `moves`, `score` | `int` | Time and totals |
| `cells` | `PackedInt32Array` | 16 levels, 0 for empty |
| `best` | `int` | Highest level reached in the run |
| `is_over` | `bool` | End |
| `paths` | `PackedInt32Array` | Of the last swipe that changed the board: for each tile, from cell, to cell, 1 if it merged there; in reading order |
| `new_cell` | `int` | Cell of the last new tile, −1 before the first swipe |
| `events` | `PackedInt32Array` | What happened in the last step: 0 slide, 1 merge, 2 good. Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns `tick`, `moves`, `score`, `cells`, `best`, `is_over` and `rng.state`. The rules offer `can_move(direction) -> bool` and `slid(direction) -> PackedInt32Array`, the board that a swipe would give, without changing anything.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when `Board` draws. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `double_slide`, Double Slide |
| `scene_path` | `res://games/double_slide/double_slide.tscn` |
| `sound_cues` | `slide`, `merge`, `good` |
| `icon` | A 2 × 2 corner of the board: two outlined tiles in `cyan` side by side with an arrow in `line` pointing from one to the other, and a filled tile in `good` |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `DOUBLE_SLIDE_GENRE` | Rompecabezas | Puzzle |
| `DOUBLE_SLIDE_GOAL` | Junta fichas iguales para doblar su valor hasta que el tablero se llene. | Join equal tiles to double their value until the board is full. |
| `DOUBLE_SLIDE_CONTROLS` | Desliza en cualquier dirección: todas las fichas se mueven a la vez. | Swipe in any direction: every tile moves at once. |
| `DOUBLE_SLIDE_BEST` | Ficha mayor | Best tile |
| `DOUBLE_SLIDE_MOVES` | Movimientos | Moves |

**Performance [21].** At most 16 tiles and one text each; a swipe reads four lines of four cells, and the end check tries four directions.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| Swipe towards a side where nothing can move | Ignored: no move, no tile, no sound |
| 2, 2, 2, 2 in a line | 4, 4 |
| 4, 2, 2 to the left | 4, 4: the 4 at the edge does not merge with the new 4 |
| 2, 2, 4, 4 to the right | 4, 8 at the right end |
| Two swipes in one step | Both, in order |
| The last empty cell filled, but two equal tiles side by side | The run goes on |
| Full board, no equal neighbours | Over in the step of that swipe |
| Score at the maximum | It stays at 9,999,999; the run continues |
| A tile above 131,072 | Impossible on 16 cells; the drawing still fits 6 digits |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`. Where a board is given, the test sets `cells` before the step; rows are written top to bottom as values, `.` for empty.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| DS-01 | New rules, 200 seeds | Read them | Exactly two tiles, each a 2 or a 4; `moves` 0; `score` 0 |
| DS-02 | Row 0: `2 . . 2` | Swipe left | Row 0: `4 . . .`; score + 4; one new tile in another cell |
| DS-03 | Row 0: `2 2 2 2` | Swipe left | `4 4 . .`; score + 8 |
| DS-04 | Row 0: `4 2 2 .` | Swipe left | `4 4 . .`; score + 4 |
| DS-05 | Row 0: `2 2 2 .` | Swipe right | `. . 2 4` |
| DS-06 | Column 0, top to bottom: `2 . 2 4` | Swipe down | `. . 4 4` |
| DS-07 | Only row 0: `2 4 8 16` | Swipe left | Nothing changes: `moves`, `rng` state and cells the same; no event |
| DS-08 | Board with one empty cell and no swipe possible after any new tile there | A swipe that fills it | Over in that step; a further swipe changes nothing, not even `tick` |
| DS-09 | Full board with two equal tiles side by side | Read `can_move` | True in their direction; the run is not over |
| DS-10 | A known seed | 40 swipes of the driver | `score` equals the sum of the values of the merged tiles in `paths`; every new tile was in a cell that was empty |
| DS-11 | Tiles 64 and 64 side by side | Swipe that merges them | Events merge and good; `best` 7 |
| DS-12 | `score` 9,999,990, two 8s side by side | Swipe | `score` 9,999,999 |
| DS-13 | Values of the result: best level 9, 231 moves | Build the details | `512`, `231` |
| DS-14 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once; score as in the rules |
| DS-15 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots; with reduced motion the animation is always at its end |
| DS-16 | The scene, during a slide | Pause for 300 frames, resume | The same snapshots as without the pause |

### Driver

For the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769. Every second tick it swipes in the first direction of down, left, right, up that would change the board: a press at (336, 480), a move of 96 u in that direction, and a release in the same tick. It never stops, so the run ends by itself when the board is stuck. The recorded file is made when the game exists, because the tiles depend on the generator of the engine.

## Originality

Sliding tiles that double when they meet is a general idea with many examples, the best known being *2048*, released as open source in 2014, and *Threes!* before it. The owner asked for this classic rule on purpose. Nothing that identifies a known title is used: not its name, number in the title, colours, board colours, fonts, texts or sounds. What is defined here by this project: the outlined and filled tiles in the tokens of the console, the sounds, every number and the look. Against the [checklist](../design/visual-system.md#originality-checklist): every element is drawn for the project from basic shapes, and nothing addresses children.

**Name check, 2026-12-26**, by web search; a search cannot prove that a name is free. For **Double Slide** no game was found; results were sliding picture puzzles (*Slide Puzzle*, *Slide It+*). *Twin Tiles*, also considered, is a tile-matching game on Google Play and the App Store. The name stays open for the owner like Q-013.

## Simulation

**Calculated, 2026-12-26,** by a throwaway program outside the repository that follows these rules, with another random generator than Godot, for the driver's player in 500 runs: median 222 moves (65 to 489), median score 2,548; the highest tile was 512 in 4 % of the runs, 256 in 51 %, 128 in 34 % and 64 or less in 11 %. A person who keeps the large tiles in a corner and thinks ahead does better.

**To decide with real players:** the length of the slide and whether a 4 in one draw of ten feels right.
