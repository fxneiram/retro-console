# Neon Dodge

- **Issue:** #31
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-002 to NFR-ACC-007
- **ID:** `neon_dodge`

Numbers in brackets refer to the 23 points that the charter asks of each game. **(H)** marks a project hypothesis. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Stay alive in a closed arena and collect discs. A run lasts as long as three lives.

**Loop [2].** Marks at the edge announce where shards will cross the arena in straight lines. The player drags a circle out of their way and towards the next disc. Waves come faster, closer together and in denser forms.

**Win and loss [11] [12].** The game cannot be won. The run ends when the last life is lost, and only then.

## Rules

**Arena [3].** 576 × 864 u, from x = 48 to 624 and y = 48 to 912 of the playfield. The border of 48 u around it holds the warnings. The arena is divided into **lanes** of 48 u: 12 columns, numbered from the left, and 18 rows, numbered from the top.

### Player

| Name | Value |
| --- | --- |
| Drawn size | Circle of 56 u |
| **Core** (hit area) | Square of **24 × 24 u** in its centre, always visible |
| Start | Centre at (336, 480) |
| Limits of the centre | 28 u inside the arena: x 76 to 596, y 76 to 884 |
| `MAX_STEP` | 30 u for each step and axis, 1,800 u/s |

**Relative drag, not direct follow.** The circle moves by what the finger moves, 1 : 1, wherever the finger is.

| Option | Finding |
| --- | --- |
| **Relative** | The finger never has to cover the circle; it may rest in any free part of the playfield and may be lifted and placed again. No jump at the first touch |
| Direct follow | The finger hides the circle and the shards around it. An offset above the finger would make the lowest part of the arena unreachable |

The rules keep a **goal**. A drag moves the goal, which is limited like the centre; the rest of a movement beyond the limit is lost, so turning back works at once. In every step the centre moves towards the goal by at most `MAX_STEP` on each axis. Lifting the finger changes nothing.

### Waves of shards

A **wave** is a set of shards that enter together from one side and cross to the other at one speed, each in its own lane.

- **Hit area** of a shard: 40 × 40 u in the middle of its lane.
- A wave made in step *b* is announced for `warning(L)` ticks, **30 more if it comes from the bottom**, where a hand may hide the marks. `enter` = *b* + that number.
- For `tick` > `enter`, the front of its hit areas is `speed × (tick − enter)` subunits inside the arena and their back 40 u behind it. Up to `enter` nothing can hit.
- When the back has reached the other side, the wave is removed.

**Minimum warning time.** Every shard is announced at least **42 ticks (700 ms)** before it enters, 72 ticks (1,200 ms) from the bottom. The core is never closer than 16 u to the edge, so contact comes later still.

**Collisions [10]** are between [rectangles](common-rules.md#numbers), after all movement of the step. In one step, circle and shard approach by at most 30 + 9 = 39 u on an axis, and the two hit areas together measure 64 u. So nothing is jumped over head-on; only a cut of a corner can go unseen, in favour of the player.

**Life lost.** `lives` − 1; streak to 0; **all** waves disappear, also those only announced; the next one is made 60 ticks (1 s) later. The circle stays where it is, discs stay too. One mistake cannot cause the next, so no invulnerable time is needed. With no life left, the run is over and the waves stay, to show what happened.

### The guide: why there is always a way

The rules move an invisible point, the **guide**, through the arena. It goes from stop to stop. Each **leg** lasts 120 ticks: 60 at rest at its stop, then 60 in a straight line to the next one.

```text
leg = tick / 120        a = tick mod 120
guide = stop[leg]                                                    if a < 60
        stop[leg] + (stop[leg + 1] − stop[leg]) × (a − 60) / 60      otherwise
```

Stops lie where lanes meet: (48 + 48*c*, 48 + 48*r*) with *c* from 1 to 11 and *r* from 1 to 17. Two stops in a row are 96 to 192 u apart on the longer axis, so the guide needs at most 192 u/s, and every division above is exact in subunits.

**A wave may never touch the guide.** When a wave is made, its flight is calculated in advance, step by step. A lane is **forbidden** if a shard in it would touch the square of 72 × 72 u around the guide at any step. Only the other lanes are **permitted**.

- **Fair by construction:** a player whose core stays within 24 u of the guide on both axes is never hit, at any level, whatever the draws. The way always exists; no check afterwards and no repeated draw is needed.
- **The way is shown:** the next disc always lies at the next stop. Who follows the discs follows the guide. The game rewards the safe place instead of luring away from it.
- **There is always a permitted lane:** a wave passes the guide's square in at most 32 steps while it rests, so it meets at most one journey of 192 u. On that way the square touches the hit areas of at most 6 lanes, so at least 6 of 12 or 12 of 18 remain. The model confirmed the 6.
- A player far from the guide has **no guarantee**; see [simulation](#simulation) for how often that matters.

### Patterns

Permitted lanes are listed in rising order.

| No. | Pattern | From level | Lanes |
| --- | --- | --- | --- |
| 0 | Single | 0 | One permitted lane |
| 1 | Aimed | 0 | The permitted lane whose centre is nearest to the centre of the circle now; if two are equal, the lower number. Standing still is therefore never safe for long |
| 2 | Pair | 1 | Two different permitted lanes |
| 3 | Block | 3 | Three neighbouring permitted lanes; if there are none, as *Single* |
| 4 | Comb | 5 | Every permitted lane with number mod 3 = *q* |
| 5 | Wall | 7 | **All** permitted lanes. The gap is at least 2 lanes, 104 u between hit areas, more than four times the core |

### Discs

At the beginning of leg *i*, the disc of stop *i* + 1 appears; the first one, of stop 1, is there from the start. It can be collected until the guide leaves that stop: for 180 ticks (3 s). At most two exist. Its collecting area is 48 × 48 u; the core collects it by touch. If it is not collected in time, it disappears and the streak becomes 0.

### Order of a step

`tick` is the number of steps already done; `S(n)` is the step made when `tick` = *n*.

1. **Drags,** in the order given, change the goal.
2. **Movement** of the circle. Shards and guide follow from `tick`.
3. **Shards.** A hit costs one life, at most one in a step. If the run is over, calculate the score and stop.
4. **Discs:** collected; otherwise missed if `tick` ≥ `until`.
5. **Score.**
6. **Upkeep:** remove waves that have left; if `tick` > 0 and `tick mod 120` = 0, add the disc of the next stop; draw stops; if `tick` = `next_wave`, make a wave.
7. `tick` + 1.

The first wave is made in step 60.

## States and transitions

**Phases of the rules [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)` | RUNNING | 3 lives, score 0, first stops, first disc, `next_wave` = 60 |
| RUNNING | Drag | RUNNING | Goal moves |
| RUNNING | `tick` = `next_wave` | RUNNING | Wave ANNOUNCED; `next_wave` = `tick` + `wave_interval(L)` |
| RUNNING | Core touches a shard, lives > 1 | RUNNING | Life lost, waves gone, `next_wave` = `tick` + 60 |
| RUNNING | The same with lives = 1 | OVER | Life lost; `is_over` |
| RUNNING | Disc touched, or its time ends | RUNNING | Points and streak, or streak 0 |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**States of a wave**

| From | Event | To |
| --- | --- | --- |
| ANNOUNCED | `tick` > `enter` | CROSSING |
| CROSSING | Its back reaches the other side | (removed) |
| ANNOUNCED, CROSSING | Life lost, the run continues | (removed) |

**States of a disc**

| From | Event | To |
| --- | --- | --- |
| PRESENT | Touched | (collected) |
| PRESENT | `tick` ≥ `until` | (missed) |

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

Before `start()` the view shows the empty arena with the circle and the first disc.

## Controls

**[6]** Gesture *drag*, without release: `GameTouch.new(GameTouch.Gesture.DRAG)`. It follows one finger, [the first](../architecture/contracts.md#gametouch). The drag may begin anywhere in the playfield, so none has to begin within 56 u of its sides, where Android's Back gesture lies. No other gesture exists.

A movement in u is multiplied by 60 for the goal. The factor is 1 : 1 (H): the whole width of the arena is one movement of the thumb, or two.

## Score

**[7]**

```text
disc  = 10 + 10 × min(streak, 4)          after streak has risen: 20, 30, 40, 50, 50 …
score = tick / 6 + sum of all discs       10 points a second; limited as in every game
```

A life lost takes no points; the streak is the price. Following the discs is worth up to 25 points a second, more than twice the time alone.

**Result.** Three details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `NEON_DODGE_TIME` | `84 s` | `tick / 60` |
| `NEON_DODGE_DISCS` | `33` | Collected discs |
| `NEON_DODGE_BEST_STREAK` | `12` | Most discs without a miss or a lost life |

## Difficulty

**[8]** `L = tick / 600`: one level each 10 s. A wave keeps the values of the level at which it was made.

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `wave_interval` | ticks | 84 (1,400 ms) | `max(84 − 5 × L, 24)` | 24 (400 ms) | 12 |
| `shard_speed` | u/s | 210 | `min(210 + 20 × L, 540)` | 540 | 17 |
| `warning` | ticks | 72 (1,200 ms) | `max(72 − 3 × L, 42)` | 42 (700 ms) | 10 |
| `patterns` | count | 2 | Patterns with *from level* ≤ L: 2, 3, 3, 4, 4, 5, 5, 6 | 6 | 7 |

| Level | Begins at | Interval | Speed | Warning | From the bottom | Patterns |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | 0 s | 84 | 210 | 72 | 102 | 2 |
| 5 | 50 s | 59 | 310 | 57 | 87 | 5 |
| 10 | 100 s | 34 | 410 | 42 | 72 | 6 |
| 12 | 120 s | 24 | 450 | 42 | 72 | 6 |
| 17 and later | 170 s | 24 | 540 | 42 | 72 | 6 |

- **Shortest time to react: 700 ms** from the first sight of a mark to the entry of its shard, for a player at the edge. In the middle of the arena another 0.4 s or more is added.
- **Survivable at the limit:** following the guide needs 192 u/s and 1 s of rest in every 2 s. That a person can do it is (H).
- Constants without a level, in `neon_dodge_tuning.gd` with the tables above: `LIVES` 3, `FIRST_WAVE` 60, `BREAK_AFTER_LOSS` 60, `BOTTOM_EXTRA` 30, `LEG` 120, `REST` 60, `DISC_TICKS` 180, `PLAN_AHEAD` 600, `LEVEL_TICKS` 600, `END_TICKS` 30, and the values of the [player](#player).

## Random generation

**[9]** Two kinds of draws share the one generator, in this order within a step:

1. **Stops,** in `_init` and in every upkeep: while (index of the last planned stop + 1) × 120 < `tick` + 600, draw one more. The options are all stops whose distance from the last is −4 to 4 columns and −4 to 4 rows, with at least 2 on one of the two axes; listed by rows from the top, within a row from the left; one draw of an index. Stop 0 is the start of the circle, *c* = 6, *r* = 9.
2. **Wave,** when due: side `randi_range(0, 3)` = top, right, bottom, left; pattern `randi_range(0, patterns(L) − 1)`; then the lanes:

| Pattern | Draws |
| --- | --- |
| Single | Index in the permitted lanes |
| Aimed | None |
| Pair | Index in the permitted lanes; remove that lane; index in the rest |
| Block | Index in the list of possible first lanes, rising; if it is empty, as *Single* |
| Comb | *q* = `randi_range(0, 2)`. The forbidden lanes are neighbours and at most 6, so on one side of them at least 3 permitted lanes lie together. They contain every remainder, and the wave is never empty |
| Wall | None |

The flight of a wave lasts at most 102 + 259 steps, so 600 ticks of planned stops always cover it.

The guide never depends on the player. The waves do, in two ways: *Aimed* uses the position of the circle, and a lost life moves the time of the next wave. The same seed and the same drags give the same run.

## Pause, restart and end

- **Pause [13].** No step runs. `on_pause` calls `GameTouch.forget()`; the goal stays, so the circle finishes at most the movement already made. The countdown of 2 s shows the arena as it was, and the finger can be placed anywhere meanwhile; it is known from its next press.
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** Everything stops; the waves stay visible, with the mark over the circle, for 30 ticks, then `finished`. With reduced motion the picture is the same.

## Presentation

**Elements [15].** The HUD belongs to the shell. The status shows `NEON_DODGE_LIVES` with 3 to 0. There is no text inside the playfield.

| Element | Drawing | Tokens |
| --- | --- | --- |
| Edge of the arena | Outline of 4 u, just outside it | `line` |
| Circle | Filled circle of 56 u with an outline of 4 u inside its edge; the core as a filled square of 24 u | `cyan`, `text`, `ink` |
| Shard | Box of 44 × 44 u around the hit area, outline of 8 u inside its edge, empty inside `surface`; on its front two filled triangular teeth, 22 u wide and 10 u high, pointing in its direction | `danger`, `surface` |
| Warning | For each lane of the wave a filled triangle, 32 u wide and 24 u high, in the border at the side of entry, pointing inwards. It is steady from *b* to `enter` and then disappears | `danger` |
| Disc | Circle of 32 u with a plus of 16 u inside | `good`, `ink` |
| Collected | A plus of 40 u at the place of the disc | `good` |
| Life lost | A diagonal cross of 72 u with lines of 8 u over the circle, moving with it | `danger` |

- The arena clips its content, so a shard is seen as it enters. Drawing order: discs, shards, circle, marks.
- Every drawing of a shard is larger than its hit area, and the circle larger than the core. Contact is therefore never counted where nothing is seen to touch, and many visible touches do no harm.
- *Neon* is only a name: there is no [glow](../design/visual-system.md#screen-effects). Light lines on a dark field carry the idea.
- **Without colour [NFR-ACC-004]:** in greyscale the player is a solid circle with a dark square, a shard an empty box with teeth, a warning a triangle in the border, a disc a small solid circle with a plus.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Movement of circle and shards | Drawn between the last two steps ([interpolation](common-rules.md#pause-slow-frames-and-other-rates)) | Same; it belongs to the rules |
| Warning, disc appears or is missed | Cut | Same |
| Disc collected | The plus appears at once and fades out over 12 ticks | It stays for 12 ticks, then a cut |
| Life lost | The waves disappear at once, except at the end of the run; the cross stays for 30 ticks | Same |

A new mark replaces an earlier one of the same kind. No particles, no shake, no trail.

**Flashing [NFR-ACC-005], worst case at the limit.** Warnings are steady; one place in the border could be used again after 24 ticks at the earliest, 2.5 times in a second. Discs are at least 60 ticks apart, lost lives more than 60. Shards that pass a place can brighten it more often than three times in a second, so the area counts, as in [Pixel Runner](pixel-runner.md#presentation): a shard has about 1,400 u² of bright drawing, and the most shards in the simulation, 86 in all waves together, cover **19 %** of the playfield if they are all inside it. That is below the limit of 25 %, and is the reason why shards are not filled. The recording that [interactions](../design/interactions.md#validation) asks for is made with walls at level 17.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `warning` | A *Comb* or *Wall* is announced. Not for smaller waves, which would sound without pause | The row of triangles | [Shared](../services/audio.md#recipes) |
| `good` | Disc collected | Plus | Shared |
| `bad` | Life lost, if the run continues | Cross, lives in the HUD | Shared |

There is no cue for a new level: nothing on the screen would accompany it.

## Structure

**Files [19]** in `games/neon_dodge/`: `definition.tres`, `icon.png`, `neon_dodge.tscn`, `neon_dodge.gd` (root, `MiniGame`), `neon_dodge_arena.gd` (drawing), `neon_dodge_rules.gd`, `neon_dodge_tuning.gd`. It has no sound of its own.

```text
NeonDodge              Control, 672 × 960, extends MiniGame; owns rules and GameTouch; draws edge and warnings
└── Arena              Control, 576 × 864 at (48, 48), ignores touches, clips its content; draws the rest in _draw
```

**Step of the view:** keep the previous position of the circle; `rules.step(touch.take_actions())`; read `score`, `lives` and `events`; emit `score_changed`, `status_changed` and `sound_requested` when needed, each cue at most once. In `_process`, while RUNNING, `Arena` receives the interpolation fraction and calls `queue_redraw()`; the front of a wave between two steps is calculated from its speed. The status is also emitted once in `_ready`, with 3 lives.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `next_wave` | `int` | Time |
| `x`, `y`, `goal_x`, `goal_y` | `int` | Centre and goal, in subunits of the playfield |
| `lives`, `score`, `streak`, `best_streak`, `discs`, `disc_points` | `int` | State and totals |
| `first_leg` | `int` | The leg to which the first entry of `stops` belongs: the current one |
| `stops` | `Array[PackedInt32Array]` | Column and row of each planned stop; at most 7 |
| `disc_list` | `Array[PackedInt32Array]` | Column, row, `until`; at most 2 |
| `waves` | `Array[PackedInt32Array]` | In order of making: side, `enter`, speed, pattern, then its lanes in rising order |
| `is_over` | `bool` | End |
| `events` | `PackedInt32Array` | What happened in the last step, `kind × 1024 + place`: kind 0 disc collected with `row × 16 + column` as place, 1 life lost, 2 large wave announced, both with place 0. Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns all of them except `events`, with `rng.state` in place of `rng`. The rules offer `front(wave) -> int` in subunits; collision and drawing both use it, so they cannot disagree.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when a mark is drawn. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `neon_dodge`, Neon Dodge |
| `scene_path` | `res://games/neon_dodge/neon_dodge.tscn` |
| `sound_cues` | `warning`, `good`, `bad` |
| `icon` | The circle with its core in `cyan`; one shard from each of three sides pointing at it, in `danger`; the edge of the arena in `line` |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `NEON_DODGE_GENRE` | Esquiva | Dodging |
| `NEON_DODGE_GOAL` | Resiste con 3 vidas en la arena y recoge los discos. | Hold out in the arena with 3 lives and collect the discs. |
| `NEON_DODGE_CONTROLS` | Arrastra el dedo para mover el círculo; solo su centro puede ser golpeado. | Drag your finger to move the circle; only its centre can be hit. |
| `NEON_DODGE_LIVES` | Vidas | Lives |
| `NEON_DODGE_TIME` | Tiempo | Time |
| `NEON_DODGE_DISCS` | Discos | Discs |
| `NEON_DODGE_BEST_STREAK` | Mejor racha | Best streak |

**Performance [21].** `Arena` redraws in every frame. The simulation had at most 9 waves with 86 shards, so fewer than 400 rectangles and triangles; a wave is drawn as one list of polygons if DV-04 asks for it. A step compares the core with the shards of those waves only whose front is near it. Making a wave follows its flight for at most 259 steps, at most 2.5 times in a second; if that is measured above 2 ms on the reference device, the steps in which the shard cannot reach the guide's square are skipped by division.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| Drag far beyond the edge, then back | The goal stops at the limit; the way back begins with the first movement back |
| Drag faster than `MAX_STEP` | The circle follows at 1,800 u/s and arrives; nothing of the movement is lost |
| Second finger | Ignored until all fingers are lifted |
| Finger lifted | The circle completes its way to the goal and stays |
| Two shards touched in one step | One life; the first in the order of the waves clears all |
| Shard and disc touched in one step, lives left | The life first, streak 0; then the disc counts with 20 points |
| The same with the last life | Over; the disc does not count |
| Disc touched in the step in which its time ends | Collected |
| Circle already on a disc when it appears | Collected in the next step |
| Two discs present, the later one collected first | Both count; if the earlier one then ends, the streak becomes 0 |
| A wave is due in the step of a lost life | It is not made; `next_wave` was replaced |
| Several waves in one lane | Allowed; a later, faster one may pass through an earlier one |
| Level rises while a wave crosses | It keeps its speed |
| *Block* without three neighbouring permitted lanes | *Single* |
| Guide on the way, wave in the same direction | The square is followed step by step, so all lanes that it crosses meanwhile are forbidden |
| Score at the maximum | It stays at 9,999,999; the run continues |
| Several ticks in one frame | The first receives the drag; the circle continues towards the goal in the others |
| A run without any touch | Ends by *Aimed* waves: median 16 s, at most 35 s in 2,000 runs |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`. Where waves or discs are named, the test replaces `waves` and `disc_list` before the first step and sets `next_wave` to 1,000,000; the results then hold for **every** seed. "Top 5" is a single shard in lane 5 from the top with `enter` 0 and speed 210. The circle rests at (336, 480) unless stated.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| ND-01 | New rules, 200 seeds | 61 steps | In S(60) one wave, *Single* or *Aimed*, one lane; `enter` 132, or 162 from the bottom; `next_wave` 144 |
| ND-02 | No waves, no discs | DRAG (+100, 0) in S(0) | x = 366, 396, 426, 436 after S(0) to S(3), then unchanged |
| ND-03 | As ND-02 | DRAG (−600, 0) in S(0), DRAG (+10, 0) in S(20) | x = 76 after S(8); 86 after S(20) |
| ND-04 | Top 5; in other runs top 4, 6, 7 | No drag | 5 and 6: life lost in S(121), `waves` empty, `next_wave` 181. 4 and 7: no hit |
| ND-05 | Lane 5 from the bottom; lane 8 from the right; lane 8 from the left | No drag | Life lost in S(121), S(79), S(79) |
| ND-06 | Lane 0 from the top; lane 0 from the left | No drag | The wave is removed in S(259); in S(176) |
| ND-07 | A disc at the circle, `until` 180 | One step | 20 points, streak 1, no disc |
| ND-08 | A disc at column 1, row 1, `until` 180 | No drag | Present after S(179); gone after S(180), streak 0 |
| ND-09 | 200 seeds, the core moved with the guide | 36,000 steps | 3 lives, no disc missed; at least 6 permitted lanes in every wave |
| ND-10 | As ND-09 | 1,200 steps | 10 discs, score 639 |
| ND-11 | Values at levels 0, 9, 10, 11, 12, 16, 17, 1,017 | Read the functions | Interval 84, 39, 34, 29, 24, 24, 24, 24; speed 210, 390, 410, 430, 450, 530, 540, 540; warning 72, 45, 42, 42, 42, 42, 42, 42 |
| ND-12 | 200 seeds, levels 0 to 20 | Every wave made | `enter` − step of making ≥ 42, from the bottom ≥ 72; no lane forbidden; the number of lanes fits the pattern |
| ND-13 | Two waves top 5 and top 6 | No drag | One life lost in S(121), not two |
| ND-14 | One life, top 5, a disc that is reached in S(121) | Run | Over in S(121); the disc does not count |
| ND-15 | 5,075 ticks, 33 discs, best streak 12 | Build the details | `84 s`, `33`, `12` |
| ND-16 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once; no `bad` for the last life |
| ND-17 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots |
| ND-18 | The scene, finger held, goal not reached | Pause for 300 frames, move the finger, resume | The circle reaches the old goal; the moved finger does nothing until it is pressed again |

**Driver** for the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769 and drags recorded from a run in which the circle follows the guide until step 1,200, with the finger lifted for the first 60 ticks of every leg, followed by no drags. The run ends by itself. The recorded file is made when the game exists, because the stops depend on the generator of the engine.

## Originality

Avoiding things that come from all sides is a general idea with many examples. What is defined here by this project: the guide that makes every wave passable, discs that mark the safe place, a circle whose visible core alone can be hit, lanes with announced shards, the clearing after a mistake, the look and all numbers. There is no heart in a box, no rotation of the arena, no rhythm of music, no space ship and no shooting. Against the [checklist](../design/visual-system.md#originality-checklist): every element is drawn for the project from basic shapes, no known title is imitated, nothing addresses children.

**The name is already in use.** A search on 2026-12-23 found other small games called *Neon Dodge*, among them [one on itch.io](https://bakytkg.itch.io/neon-dodge) and [*Neon Dodge: Endless Arcade*](https://appgoblin.info/apps/com.hamzafurkanatmaca.neondodge) for Android. Only the titles were seen, not the games. Here the name is that of an entry in the library, not of the app. Whether it stays is the owner's decision ([Q-013](../specification/unresolved-questions.md)); a change touches the title in the definition and the texts, not the ID. The question to an outside person stays open until there is something to show (RV-07).

## Simulation

**Calculated, 2026-12-23,** by throwaway programs outside the repository that follow these rules, with another random generator than Godot.

**Fairness.** In 200 runs of 36,000 steps (10 minutes each) a core that followed the guide was never hit and missed no disc. The most waves at once were 9, the most shards 86, the fewest permitted lanes 6.

**Away from the guide.** From random free places in the arena, a way through all waves then known was searched, at 360 u/s. Without a way were 0 of 2,897 places at level 0, 0 of 2,782 at level 5, 135 of 2,605 (5 %) at level 10 and 220 of 2,595 (8 %) at level 20. So late in a run a player who ignores the discs can be caught without a way out. This costs one life and clears the arena. Accepted (H).

**Players.** 40 runs for each kind, ended after 600 s; median, and in brackets the lowest and highest tenth.

| Player | Sees a mark after | Error of position | Overlooked waves | Duration | Discs | Score |
| --- | --- | --- | --- | --- | --- | --- |
| Weak | 500 ms | 14 u | 10 % | 100 s (72 to 133) | 50 | 3,321 (2,408 to 4,500) |
| Average | 400 ms | 9 u | 5 % | 185 s (124 to 295) | 93 | 6,320 (4,226 to 10,178) |
| Good | 300 ms | 6 u | 2 % | 358 s (192 to over 600) | 180 | 12,408 (6,598 to over 20,800) |
| Very good | 250 ms | 4 u | 0.5 % | Over 600 s | Over 300 | Over 20,800 |
| No touch | | | | 16 s (12 to 22) | | |

The players are invented and **plan better than people:** they know the whole arena at every moment and calculate the best way for up to 3 s. Real runs are probably much shorter. Walls and aimed shards cost most lives.

**To decide with real players:** the length of a level, the speed of the drag, whether the core is understood, whether a hand hides the marks at the bottom, and whether very good players need a harder limit. A change before release is free ([rule](common-rules.md#difficulty)), with ND-09 run again.
