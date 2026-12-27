# Memory Grid

- **Issue:** #28
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-002 to NFR-ACC-007
- **ID:** `memory_grid`

Numbers in brackets refer to the 23 points that the charter asks of each game. **(H)** marks a project hypothesis. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Find the pairs of equal symbols on board after board, without using up the tries.

**Loop [2].** The player opens two cards. Equal symbols stay open. Different ones close again and cost one try. When all pairs are found, a larger or harder board follows with new tries.

**Win and loss [11] [12].** A board can be won, the run cannot. The run ends when the last try is lost, and only then. There is no time limit: the player may think as long as needed.

## Rules

**Board [3].** A grid of cards, face down. Each symbol appears on exactly two cards. Cards are numbered by rows from the top left: `card = row × columns + column`.

**Turn.** The first press opens a card, which stays open for as long as the player wants. The second press opens another card and decides at once, in the same step:

| Second card | Effect |
| --- | --- |
| **Match:** same symbol | Both stay open for the rest of the board; points; streak + 1. The next turn can begin at once |
| **Miss:** another symbol | `tries` − 1; streak to 0. Both stay visible for `show_ticks` and then close. With no try left, the run is over |

- Every miss costs a try, also when the player could not have known better. The number of tries allows for that.
- Every symbol of a board is different from the others; only its own pair is equal.
- **Board complete:** 50 points for each try left. The board stays visible for 60 ticks (1,000 ms), then the next one is dealt. Tries that are left are not carried over.

### Which presses count

A press belongs to a card only if it lies on it: with `s`, `x0` and `y0` of the [board table](#difficulty), `dx = x − x0` must not be negative, `dx / (s + 16)` is the column if it is below the number of columns, and `dx mod (s + 16)` must be below `s`. The same holds for the row with `y`.

| Pressed | FIRST or SECOND | COMPARE, steps 0 to 19 after the miss | COMPARE, from step 20 | BREAK |
| --- | --- | --- | --- | --- |
| Closed card | Opens it | Nothing | **Closes the two and opens this one** as the first card of the next turn | Nothing |
| Open or found card | Nothing | Nothing | Nothing | Nothing |
| Gap or edge | Nothing | Nothing | Nothing | Nothing |

A quick player therefore never waits for the cards to close, and a double tap on the second card does not hide it. The first 20 ticks (333 ms) also keep a third tap made too early from ending the view, and they limit how fast a card can change.

### Order of a step

`tick` is the number of steps already done; `S(n)` is the step made when `tick` = *n*.

1. **Presses,** in the order given. If the run is over, stop.
2. **Time:** in COMPARE, if `tick − since ≥ show_ticks`, both cards close. In BREAK, if `tick − since ≥ 60`, the next board is dealt.
3. `tick` + 1.

A closed card pressed in the very step in which the view ends is therefore opened, and the pair closes in both cases.

## States and transitions

**Phases of the rules [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)` | FIRST | Board of level 0, its tries, score 0 |
| FIRST | Press on a closed card | SECOND | It opens |
| SECOND | Press on a closed card, equal, pairs remain | FIRST | Match |
| SECOND | The same, last pair | BREAK | Match, bonus; `since` = `tick` |
| SECOND | Press on a closed card, different, tries > 1 | COMPARE | Miss; `since` = `tick` |
| SECOND | The same with tries = 1 | OVER | Miss; `is_over`; the cards stay open |
| COMPARE | Press on a closed card, `tick − since ≥ 20` | SECOND | The two close, this one opens |
| COMPARE | `tick − since ≥ show_ticks` | FIRST | The two close |
| BREAK | `tick − since ≥ 60` | FIRST | `level` + 1; new board, new tries |
| FIRST, SECOND, COMPARE, BREAK | Any other press | Same | Nothing |
| FIRST, SECOND | Time passes | Same | Nothing |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**States of a card**

| From | Event | To |
| --- | --- | --- |
| CLOSED | Pressed, as above | OPEN |
| OPEN | Its turn was a match | FOUND |
| OPEN | Its turn was a miss and the view ended | CLOSED |
| FOUND | New board | (removed) |

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

Before `start()` the view shows the first board, face down.

## Controls

**[6]** Gesture *press*, without release: `GameTouch.new(GameTouch.Gesture.PRESS)`. Every finger counts, so the two cards can be pressed with two thumbs. No other gesture exists.

## Score

**[7]** For a match, after `streak` has risen:

```text
points = 100 + 25 × min(streak - 1, 4)
```

| | |
| --- | --- |
| Match number 1, 2, 3, 4, 5 and later in a row | 100, 125, 150, 175, 200 points |
| Board complete | 50 × tries left |
| Miss | No points are taken; the try and the streak are the price |

The streak goes on from one board to the next. Time gives no points: a game of memory should not reward haste, and a pause can then never pay. The score is limited [as in every game](common-rules.md#score).

**Result.** Three details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `MEMORY_GRID_BOARDS` | `4` | Completed boards |
| `MEMORY_GRID_ACCURACY` | `52 %` | Matches as a percentage of turns, [rounded half up](common-rules.md#score). A run that ends has at least 10 turns |
| `MEMORY_GRID_BEST_STREAK` | `6` | Most matches in a row |

## Difficulty

**[8]** `L` = completed boards. Three things change: the size of the board, the tries and the time to see a miss. Owner decision after the device test, 2026-12-27 (#97): difficulty grows with the board, not with look-alike symbols.

**Boards**

| Level | Columns × rows | Pairs | Card side `s` | `x0`, `y0` | Side of the symbol |
| --- | --- | --- | --- | --- | --- |
| 0 | 3 × 4 | 6 | 208 u | 8, 40 | 160 u |
| 1 | 4 × 4 | 8 | 144 u | 24, 168 | 80 u |
| 2 | 4 × 5 | 10 | 144 u | 24, 88 | 80 u |
| 3 | 4 × 6 | 12 | 144 u | 24, 8 | 80 u |
| 4 and later | 5 × 6 | 15 | 112 u | 24, 104 | 80 u |

The gap is always 16 u. 112 u is the [smallest target](../design/screens.md#minimum-sizes), 49.8 dp on the narrowest phone, so five columns are the most that fit: six would have 98 u. Seven rows of five would fit, but 35 cards are not pairs.

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `tries` | count | 10 | Levels 0 to 4: 10, 12, 13, 14, 16. Later `max(16 − (L − 4), 10)` | 10 | 10 |
| `show_ticks` | ticks | 90 (1,500 ms) | `max(90 − 10 × L, 40)` | 40 (667 ms) | 5 |

| Level | Pairs | Tries | View of a miss |
| --- | --- | --- | --- |
| 0 | 6 | 10 | 90 |
| 3 | 12 | 14 | 60 |
| 5 | 15 | 15 | 40 |
| 10 and later | 15 | 10 | 40 |

- **Shortest time to react:** none is needed. The shortest time to *see* two cards is 667 ms, or as long as the player waits before the second card, because the first stays open.
- **Survivable at the limit (H):** a player who forgets nothing completes 84 % of the boards of level 10 in the simulation. With `n` pairs such a player misses about 0.6 × *n* times by bad luck alone, which is why the tries never fall below 10.
- Constants without a level, in `memory_grid_tuning.gd` with the tables above: `MIN_SHOW` 20, `BREAK_TICKS` 60, `BONUS_PER_TRY` 50, `SYMBOLS` 24, `GAP` 16, `END_TICKS` 30.

## Random generation

**[9]** Only when a board is dealt, with *n* pairs, in this order:

1. **Symbols:** [shuffle](common-rules.md#generators) the list 0 to 23 (23 draws); take the first *n*.
2. **Cards:** write each symbol twice, in that order, and shuffle the 2*n* cards (2*n* − 1 draws). Item *i* of the list is card *i*.

At most 15 of the 24 symbols are needed. Every board can be solved, because every symbol has its pair; no check and no repetition is needed. Nothing is drawn between two deals, so the presses of the player do not change later boards.

**Collisions [10].** None beyond the conversion of a press into a card.

## Pause, restart and end

- **Pause [13].** No step runs. `on_pause` calls `GameTouch.forget()`. The pause screen is opaque. During the countdown of 2 s the board is visible as it was, so a miss can be seen for 2 s longer. That is accepted: the player sees again two cards that were visible anyway, and nothing else becomes known.
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** The last two cards stay open with their mark for 30 ticks, then `finished`. The other cards are not shown.
- **A run without a press has no end of its own.** After 120 s without a touch the session pauses it, and the screen can turn off ([idle pause](../architecture/game-lifecycle.md#keeping-the-screen-on)).

## Presentation

**Elements [15].** The HUD belongs to the shell. The status shows `MEMORY_GRID_TRIES` with the tries left. There is no text inside the playfield.

| Card | Fill | Outline | Content |
| --- | --- | --- | --- |
| CLOSED | `raised` | `line`, 4 u | A square of 16 × 16 u in the centre, `text_dim` |
| OPEN | `surface` | `amber`, 4 u | Symbol in `amber` |
| OPEN after a miss | `surface` | `amber`, 4 u | Symbol in `amber`; a right triangle with sides of 24 u in each corner, `danger` |
| Match, for 24 ticks | `good` | None | Symbol in `ink`; in the top right corner a plus of 24 u with arms of 8 u, `ink` |
| FOUND, afterwards | None | None | Symbol in `line` |

Everything is measured from the edge of the card. Neither the triangles nor the plus touch the symbol, whose distance to the edge is at least 16 u.

**Without colour [NFR-ACC-004]:** in greyscale a closed card is a plain tile with a dot, an open one has a symbol and an outline, a miss has cut corners, a match is dark on bright, and a found card is a symbol without a tile. Symbols differ only by shape; all have the same colour, so colour never helps and never misleads.

### Symbols

24 symbols that people recognize, of 16 × 16 cells each (owner decision after the device test, 2026-12-27, #97). A cell is 10 u on level 0 and 5 u later, so the symbol keeps its side of 160 u and 80 u.

```text
0 happy            1 sad              2 heart            3 diamond
.....######.....   .....######.....   ................   .......##.......
...##########...   ...##########...   ..####....####..   .......##.......
..############..   ..############..   .######..######.   ......####......
.##############.   .##############.   ################   ......####......
.###..####..###.   .###..####..###.   ################   .....######.....
####..####..####   ####..####..####   ################   ....########....
####..####..####   ####..####..####   ################   ...##########...
################   ################   .##############.   ..############..
################   ################   ..############..   ..############..
###.########.###   #####......#####   ...##########...   ...##########...
####.######.####   ####.######.####   ....########....   ....########....
.####......####.   .##.########.##.   .....######.....   .....######.....
.##############.   .##############.   ......####......   ......####......
..############..   ..############..   .......##.......   ......####......
...##########...   ...##########...   ................   .......##.......
.....######.....   .....######.....   ................   .......##.......

4 spade            5 club             6 sun              7 moon
.......##.......   ......####......   .......##.......   .......#........
......####......   .....######.....   .......##.......   ....###.........
.....######.....   .....######.....   .##....##....##.   ..####..........
....########....   .....######.....   ..##........##..   .#####..........
...##########...   ......####......   ......####......   .####...........
..############..   ..###..##..###..   .....######.....   #####...........
.##############.   .#####.##.#####.   ....########....   #####...........
################   ################   ##..########..##   #####...........
################   ################   ##..########..##   ######..........
################   .#####.##.#####.   ....########....   ######..........
.######..######.   ..###..##..###..   .....######.....   #######.........
..####.##.####..   .......##.......   ......####......   .########.......
.......##.......   ......####......   ..##........##..   .#############..
......####......   .....######.....   .##....##....##.   ..###########...
.....######.....   ................   .......##.......   ....#######.....
................   ................   .......##.......   .......#........

8 star             9 bolt             10 note            11 bell
.......##.......   .........####...   .......##.......   .......##.......
.......##.......   ........####....   .......###......   ......####......
......####......   .......####.....   .......####.....   .....######.....
......####......   ......####......   .......##.##....   ....########....
.....######.....   .....####.......   .......##..##...   ....########....
################   ....####........   .......##...##..   ....########....
.##############.   ...##########...   .......##....#..   ...##########...
...##########...   ..##########....   .......##.......   ...##########...
....########....   .......####.....   .......##.......   ...##########...
....########....   ......####......   .......##.......   ..############..
...####..####...   .....####.......   ...######.......   .##############.
...###....###...   ....####........   ..#######.......   ################
..###......###..   ...####.........   .########.......   ################
..##........##..   ..###...........   .#######........   ................
.##..........##.   .##.............   ..#####.........   ......####......
................   ................   ................   .......##.......

12 key             13 lock            14 house           15 tree
................   ................   .......##.......   .......##.......
................   .....######.....   ......####......   ......####......
................   ....##....##....   .....######.....   .....######.....
................   ...##......##...   ....########....   ....########....
..####..........   ...##......##...   ...##########...   ......####......
.######.........   ...##......##...   ..############..   .....######.....
##....##########   ..############..   .##############.   ....########....
##....##########   ..############..   ################   ...##########...
##....##...##.##   ..#####..#####..   ..############..   .....######.....
.######....##.##   ..####....####..   ..#######..###..   ....########....
..####..........   ..#####..#####..   ..#######..###..   ...##########...
................   ..#####..#####..   ..############..   ..############..
................   ..############..   ..###....#####..   .##############.
................   ..############..   ..###....#####..   ......####......
................   ................   ..###....#####..   ......####......
................   ................   ..###....#####..   ......####......

16 umbrella        17 anchor          18 drop            19 leaf
.......##.......   ......####......   .......##.......   ................
....########....   .....##..##.....   .......##.......   ................
..############..   .....##..##.....   ......####......   ..........###...
.##############.   ......####......   ......####......   ........######..
################   .......##.......   .....######.....   .......####.##..
################   ...##########...   .....######.....   .....#####..##..
.......##.......   .......##.......   ....########....   .....####..###..
.......##.......   .......##.......   ...##########...   ....####..####..
.......##.......   .......##.......   ..############..   ...####..####...
.......##.......   .......##.......   ..############..   ...###..####....
.......##.......   ##.....##.....##   ..############..   ...##..#####....
.......##.......   ###....##....###   ..############..   ...#######......
.......##..##...   .##....##....##.   ..############..   ...######.......
.......##..##...   ..###..##..###..   ...##########...   ..#####.........
........####....   ...##########...   ....########....   ..#.............
................   .....######.....   ......####......   ................

20 mug             21 crown           22 fish            23 car
................   ................   ................   ................
................   ................   ................   ................
.##########.....   ................   ................   ................
.###########....   .##....##....##.   .....###.......#   .....######.....
.##########.##..   .##....##....##.   ..#########...##   ....##.##.##....
.##########..##.   .###..####..###.   .###########.###   ...##..##..##...
.##########..##.   .####.####.####.   .##..###########   ..##...##...##..
.##########..##.   .##############.   ###.############   .##############.
.##########.##..   .##############.   ################   ################
.###########....   .##############.   .###############   ################
.##########.....   .##############.   .###########.###   ################
..########......   ................   ..#########...##   ..####....####..
...######.......   .##############.   .....###.......#   .######..######.
................   .##############.   ................   ..####....####..
##############..   ................   ................   ................
................   ................   ................   ................
```

- **Calculated:** two symbols differ in at least 16 of 256 cells: the happy and the sad face, which differ only by the mouth; every other two differ in at least 32.
- The names are for this document only. Plus, diagonal cross and triangle are left out, because they are marks in other games.
- They are delivered as one white image, `symbols.png`, 192 × 32 px, one pixel for each cell: symbol *s* in column *s* / 2 and row *s* mod 2, so even symbols above and odd ones below. It is drawn with nearest-neighbour filtering. The generator draws some from text and some from circles and ellipses.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Card opens or closes, board is dealt | Cut | Same |
| Match | Look *Match* for 12 ticks, then a fade to *Found* over 12 | Look *Match* for 24 ticks, then a cut |
| Miss | The corners stay as long as the cards are open | Same |

Cards do not turn: a turn would hide the symbol for part of a short view.

**Flashing [NFR-ACC-005], worst case.** A card that was part of a miss stays open for at least 20 ticks, so it can close and open again at most three times in a second, and each time costs a try. A match happens once for each card and board, on two cards: 13 % of the playfield at most. A new board changes more than half of the playfield from `bg` to `raised`, two dark colours, at most once in a second. No particles, no shake.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `flip` | The first card of a turn opens | The symbol | Own: `sounds/flip.wav`, pulse, 523 × 30, 30 ms |
| `good` | Match | Look *Match* | [Shared](../services/audio.md#recipes) |
| `bad` | Miss, if the run continues | Cut corners, tries in the HUD | Shared |
| `level_up` | A new board is dealt | The board | Shared |

## Structure

**Files [19]** in `games/memory_grid/`: `definition.tres`, `icon.png`, `symbols.png`, `memory_grid.tscn`, `memory_grid.gd` (root, `MiniGame`), `memory_grid_board.gd` (drawing), `memory_grid_rules.gd`, `memory_grid_tuning.gd`, `sounds/flip.wav`.

```text
MemoryGrid             Control, 672 × 960, extends MiniGame; owns rules and GameTouch
└── Board              Control, ignores touches; draws the cards in _draw; texture filter Nearest
```

**Step of the view:** `rules.step(touch.take_actions())`; read `score`, `tries` and `events`; emit `score_changed`, `status_changed` and `sound_requested` when needed, each cue at most once; pass the matches to `Board`, which counts their 24 ticks; call `queue_redraw()` if something changed. The status is also emitted once in `_ready`, with 10 tries, and again when a board is dealt.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `since` | `int` | Time; beginning of COMPARE or BREAK |
| `phase` | `Phase`: `FIRST`, `SECOND`, `COMPARE`, `BREAK`, `OVER` | See above |
| `level`, `tries`, `score`, `streak`, `best_streak` | `int` | State |
| `turns`, `matches` | `int` | Totals of the run |
| `cards` | `PackedInt32Array` | Symbol of each card, 0 to 23 |
| `card_states` | `PackedInt32Array` | 0 closed, 1 open, 2 found |
| `first`, `second` | `int` | Cards of the turn, or −1 |
| `is_over` | `bool` | `phase` is `OVER` |
| `events` | `PackedInt32Array` | What happened in the last step, `kind × 32 + card`: kind 0 first card opened, 1 match (one entry for each of the two cards), 2 miss (the same), 3 board dealt, with card 0. Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns all of them except `events`, with `rng.state` in place of `rng`. The rules also offer `card_at(x, y) -> int`, −1 for none; the view reads the board table directly.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when a match is drawn. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `memory_grid`, Memory Grid |
| `scene_path` | `res://games/memory_grid/memory_grid.tscn` |
| `sound_cues` | `flip`, `good`, `bad`, `level_up` |
| `icon` | Four cards, two by two: two closed with an outline in `line`, two open with the symbol *heart* in `amber` |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `MEMORY_GRID_GENRE` | Memoria | Memory |
| `MEMORY_GRID_GOAL` | Encuentra las parejas de símbolos antes de quedarte sin intentos. | Find the pairs of symbols before you run out of tries. |
| `MEMORY_GRID_CONTROLS` | Toca dos cartas para verlas; si son distintas, pierdes un intento. | Tap two cards to see them; if they differ, you lose a try. |
| `MEMORY_GRID_TRIES` | Intentos | Tries |
| `MEMORY_GRID_BOARDS` | Tableros completos | Boards completed |
| `MEMORY_GRID_ACCURACY` | Precisión | Accuracy |
| `MEMORY_GRID_BEST_STREAK` | Mejor racha | Best streak |

**Performance [21].** At most 30 cards, each a rectangle, an outline and one piece of one small image. A redraw happens only after a press, at the end of a view and during the fade of a match. A deal costs at most 47 draws of the generator.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| The same closed card pressed twice in one step | It opens; the second press does nothing |
| Two closed cards pressed in one step | A complete turn, in the order given |
| Three in one step, the first two different | Miss; the third is within the first 20 steps: nothing |
| Three in one step, the first two equal | Match; the third opens as the next first card |
| Press on the first card while it waits for the second | Nothing; a card cannot be closed again |
| Press on one of the two cards of a miss | Nothing, also after 20 steps |
| Closed card pressed in the step in which the view ends | The pair closes and the card opens |
| Third card is the partner of one of the two | Allowed; it is the first card of a new turn |
| Last pair found and more presses in the step | Ignored; BREAK |
| Last pair | It always matches, because only two cards are closed |
| Miss with one try left | Over, even if the player has just been unlucky |
| Presses during BREAK | Dropped, not kept for the next board |
| Press in the step in which the new board is dealt | Handled first: nothing |
| Pause during COMPARE or BREAK | The remaining ticks run after the countdown |
| Score at the maximum | It stays at 9,999,999; the run continues |
| Several ticks in one frame | The first receives all presses. A view loses at most 7 ticks before it is drawn and still lasts at least 33 |
| Press in a gap, or beside a small board | Nothing, no sound |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`. The test reads the symbols from `cards`, so they hold for **every** seed. *A* and *A′* are two cards with one symbol, *C*, *D* and *E* have other symbols, all different.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| MG-01 | New rules, 200 seeds | Read the board | 12 cards, 6 different symbols, each exactly twice; 10 tries; phase FIRST |
| MG-02 | New rules | A in S(0), A′ in S(1) | 100 points, streak 1, both found, 10 tries, phase FIRST |
| MG-03 | New rules | A in S(0), C in S(10) | 9 tries, streak 0, both open; still open after S(99), closed after S(100) |
| MG-04 | As MG-03 | D in S(29); in another run D in S(30) | First: nothing. Second: A and C closed, D open, phase SECOND |
| MG-05 | As MG-03 | A in S(30) | Nothing; both stay open |
| MG-06 | New rules | One card of the next pair in each step, without a miss | After S(11): 950 points for matches + 500 bonus = 1,450; phase BREAK |
| MG-07 | As MG-06 | Steps up to S(70), then S(71) | The old board until S(70); after S(71) level 1, 16 cards, 12 tries, streak 6 |
| MG-08 | New rules | A and C in S(0), D and E in S(20), A and C in S(40) and so on | The tenth miss is in S(180): over, `tick` 180, 0 points; more steps change nothing |
| MG-09 | Values of the functions | Levels 0, 4, 5, 9, 10, 1,010; 0, 4, 5, 1,005 | Tries 10, 16, 15, 11, 10, 10; view 90, 50, 40, 40 |
| MG-10 | Boards of levels 0 to 12, 200 seeds | Deal | *n* different symbols out of the 24, each twice |
| MG-11 | Every board | `card_at` for the centre, the four corner units and one unit outside each side of every card | The card for the first five; −1 outside |
| MG-12 | The happy face on one card, the sad face on another | Open both | Miss |
| MG-13 | New rules | All 12 cards, pair by pair, in one step | 1,450 points, phase BREAK |
| MG-14 | 3 matches in 7 turns, 0 boards, best streak 2 | Build the details | `0`, `43 %`, `2` |
| MG-15 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once; no `bad` for the last miss; `level_up` once |
| MG-16 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots; no fade with reduced motion |
| MG-17 | The scene, COMPARE | Pause for 300 frames, resume | The remaining ticks of the view are the same as without the pause |

**Driver** for the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769; the first board is completed without a miss, one card every 10 ticks; on the second board two different cards are opened every 90 ticks until the tries are used up. The recorded file is made when the game exists, because the cards depend on the generator of the engine.

## Originality

Finding pairs of face-down cards is an old and general idea. What is defined here by this project: the tries for each board, the streak, the way a third press ends the view, the drawings, the look and all numbers. The symbols are common signs (faces, the four card suits, sun, moon, a key, a house) drawn for this project from cells; there are no persons, no playing cards and no imitation of a known edition. Against the [checklist](../design/visual-system.md#originality-checklist): every symbol was drawn for this document from cells, nothing was traced, nothing addresses children. The question to an outside person stays open until there is something to show (RV-07). Another app on Google Play is also called *Memory Grid* ([name check](../product/store-and-ip.md#names), Q-013).

## Simulation

**Calculated, 2026-12-23,** by throwaway programs outside the repository. The first follows the rules step by step and confirmed MG-01 to MG-11 and MG-13 with 200 seeds or more. The second plays 1,000 runs for each kind of player; median, and in brackets the lowest and highest tenth. These runs used the earlier symbols with look-alikes; since #97 no board has look-alikes, so the confusion column no longer applies and real runs may last a little longer.

| Player | Keeps a seen card | Forgets it, per turn | Confused look-alikes (old symbols) | Time per turn | Duration | Boards | Score |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Weak | 70 % | 12 % | 30 % | 3.2 s | 170 s (95 to 251) | 2 (1 to 3) | 2,950 (1,300 to 4,425) |
| Average | 85 % | 6 % | 15 % | 2.6 s | 258 s (180 to 342) | 4 (3 to 5) | 6,425 (4,450 to 8,600) |
| Good | 95 % | 2 % | 5 % | 2.2 s | 405 s (296 to 517) | 7 (6 to 9) | 14,225 (10,425 to 18,225) |
| Perfect | 100 % | 0 % | 0 % | 1.8 s | 592 s (445 to 1,063) | 13 (10 to 23) | 29,175 (21,800 to 50,900) |
| Random presses | 0 % | | | 1 s | 16 s | 0 | 100 (0 to 325) |

The players and all their values are invented. The numbers show that the rules end runs in about two to seven minutes for players of that kind, longer than in Reflex Grid, not that real people play like this.

**To decide with real players:** the tries of the first three boards, the shortest view, and whether the happy and the sad face are told apart at a glance on the largest board. A change before release is free ([rule](common-rules.md#difficulty)).
