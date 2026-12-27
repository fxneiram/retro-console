# Fuel Lane

- **Issue:** #85
- **Follows:** [common rules](common-rules.md), [contracts](../architecture/contracts.md), [interactions](../design/interactions.md#limits-for-games), [visual system](../design/visual-system.md)
- **Requirements:** FR-GAME-001, FR-GAME-002, FR-GAME-008, FR-GAME-009, NFR-ACC-002 to NFR-ACC-007
- **ID:** `fuel_lane` (working title, open for the owner like [Q-013](../specification/unresolved-questions.md))
- **Owner decision, 2026-12-26:** a top-down road race with **fuel** that runs down and cans to collect, **and** cars of different behaviour.

Numbers in brackets refer to the 23 points that the charter asks of each game. **(H)** marks a project hypothesis. All values were tried only in a [simulation](#simulation), never by a person.

## Objective and loop

**Objective [1].** Drive as far as possible on a four-lane road before the fuel runs out.

**Loop [2].** The car drives by itself; the player changes lanes with a tap on the left or right half of the screen. Slower cars come towards the player, some of them changing lanes, braking or weaving, each with its own warning. Fuel runs down all the time; cans on the road fill it up, and a crash costs a large part of it.

**Win and loss [11] [12].** The game cannot be won. The run ends when the fuel is empty, and only then. Fuel is the only resource: there are no lives.

## Rules

**Road [3].** The playfield is 672 × 960 u. The road reaches from x = 96 to 576 u: **four lanes** of 120 u, numbered 0 to 3 from the left, whose centres are at 156, 276, 396 and 516 u. Everything is drawn from above. Positions are in [subunits](common-rules.md#numbers) (1 u = 60).

### The player's car

| Name | Value |
| --- | --- |
| Hit area | 48 × 80 u around its centre |
| Height | The centre stays at y = 800 u |
| Start | Lane 1 |
| `STEER` | 15 u for each step towards the centre of its target lane: a change of one lane takes **8 steps** |

**A press** on the left half of the playfield (x < 336 u) makes the target lane one lower, on the right half one higher, never beyond lane 0 or 3. A press during a change counts from the target, so two quick presses cross two lanes.

### Objects on the road

All other objects move down the screen at the **closing speed** `closing(L)` of the level at which they were made, until they leave at the bottom. They appear with their centre at y = −60 u.

| Kind | From level | Hit area | Behaviour |
| --- | --- | --- | --- |
| **Cruiser** | 0 | 48 × 80 u | Stays in its lane |
| **Switcher** | 6 | 48 × 80 u | Shows its turn signal from the start; when its centre reaches y = 320 u it moves 5 u per step to the neighbour lane on the signalled side (24 steps) |
| **Braker** | 12 | 48 × 80 u | Shows its brake lights from y = 120 u; from y = 240 u it closes 180 u/s faster |
| **Weaver** | 15 | 48 × 80 u | Moves between its lane and a neighbour: in every period of 60 steps of its age it is on one side, alternating, moving 5 u per step |
| **Can** | 0 | 40 × 40 u | Collected on touch |
| **Bonus can** | 0 | 40 × 40 u | Collected on touch; more points |

**Crash.** The hit areas of the player's car and a car overlap ([rectangles](common-rules.md#numbers); edges that only touch do not). A crash costs `CRASH_FUEL`; **every car** on the road disappears, cans stay, and the next car is made 60 steps later. At most one crash counts in a step.

**Fuel.** It is between 0 and `FUEL_MAX` = 7,200 units. In every step it falls by `drain(L)`. A can adds `CAN_FUEL` = 3,000 units, never above the maximum. When it is 0 or less after a step, the run is over. The HUD shows it as a percentage.

### The guide: why there is always a way

As in [Neon Dodge](neon-dodge.md#the-guide-why-there-is-always-a-way), the rules move an invisible **guide lane** along the road. It goes from stop to stop; each **leg** lasts 90 steps: 82 in its lane, then 8 in which it moves to the next stop at 15 u per step, exactly as fast as the player's car. A stop is the same lane or a neighbour, drawn at random.

**No car may touch the guide's area.** That area is 48 × 80 u around (guide x, 800 u), widened by `MARGIN` = 24 u on each side. When a car is made, its whole way is calculated in advance with its behaviour. A lane, and for a switcher or weaver a side, is **permitted** if the car never touches that area. The ordinary cans are put where the guide will be when they arrive.

- **Fair by construction:** a player who follows the guide, pressing at the beginning of each of its moves, is never hit and collects every ordinary can.
- **The way is shown:** the cans lie on the guide. Who follows them follows the guide.
- **There is always a permitted lane:** the guide occupies at most two lanes at once, and only while it moves. A cruiser in either of the farthest lanes is always permitted; see [random generation](#random-generation) for the case when the drawn kind has no permitted lane.
- **Fuel runs out late, sooner for the careful:** up to level 14 the ordinary cans bring more fuel than the drain uses; after it they come further apart and no longer do (see [difficulty](#difficulty)). The guide still keeps every car avoidable; what ends a careful run is the tank, and the bonus cans away from the guide buy time.

### Order of a step

`tick` is the number of steps already done; `S(n)` is the step made when `tick` = *n*.

1. **Presses,** in the order given, change the target lane.
2. **Movement** of the player's car towards its target; `distance` + `road_speed(L)`; fuel − `drain(L)`.
3. **Crash** check against all cars; if one is hit, the crash happens.
4. **Cans:** collected, or removed when they have left.
5. **End:** if the fuel is 0 or less, the run is over: stop.
6. **Upkeep:** remove cars that have left; plan the guide's stops; make a car if `tick` = `next_car`; make a can if `tick` = `next_can`, then `next_can` = `tick` + `can_every(L)`; make a bonus can when `tick mod 600` = 300.
7. **Score;** `tick` + 1.

The first car is made in step 60, the first can in step 75.

## States and transitions

**Phases of the rules [4] [5]**

| From | Event | To | Effect |
| --- | --- | --- | --- |
| (none) | `_init(run_seed)` | DRIVING | Lane 1, full tank, score 0, first stops planned |
| DRIVING | Press | DRIVING | Target lane changes |
| DRIVING | `tick` = `next_car` | DRIVING | A car is made; `next_car` = `tick` + `interval(L)` |
| DRIVING | Crash, fuel left | DRIVING | Cars gone, fuel − 2,400, `next_car` = `tick` + 60 |
| DRIVING | Can touched | DRIVING | Fuel + 3,000 at most to the maximum; points |
| DRIVING | Fuel 0 or less | OVER | `is_over` |
| OVER | Any call of `step` | OVER | Nothing changes, not even `tick` |

**States of a car:** ON ROAD from its making; (removed) when its top is more than 40 u below the playfield (centre below 1,040 u), or at a crash. A can is removed when its top is below 1,000 u.

**Phases of the view**

| From | Event | To |
| --- | --- | --- |
| STILL | `start()` | RUNNING |
| RUNNING | `rules.is_over` after a step | ENDING, for 30 ticks |
| ENDING | 30 ticks counted | DONE: emit `finished` once, then nothing |

## Controls

**[6]** Gesture *press*, without release: `GameTouch.new(GameTouch.Gesture.PRESS)`. Only the side of the press counts. Every finger counts, so both thumbs can be used. No other gesture exists.

**Not Neon Dodge again.** Neon Dodge moves freely in two dimensions and dodges straight shards. Here the car has four places, every change takes time, the dangers have intentions that are announced (signal, brake lights, weaving), and fuel forces a choice between a safe lane and a can. The skill is reading the other cars, not reacting to lines.

## Score

**[7]**

```text
metres = distance / 3600                        1 m = 60 u
score  = metres + 25 × cans + 50 × bonus cans   limited as in every game
```

A crash takes no points; the fuel is the price.

**Result.** Three details, in this order:

| Key | Value | Rule |
| --- | --- | --- |
| `FUEL_LANE_DISTANCE` | `1204 m` | `metres` and `m`, without a separator, as [data models](../architecture/data-models.md#gameresult-and-resultdetail-refcounted) ask |
| `FUEL_LANE_CANS` | `31` | Cans of both kinds |
| `FUEL_LANE_CRASHES` | `2` | Crashes |

The status shows `FUEL_LANE_FUEL` with the fuel as a whole percentage, `fuel × 100 / 7200`, never below 0.

## Difficulty

**[8]** `L = tick / 600`: one level each 10 s. An object keeps the values of the level at which it was made. Owner decision after the device test, 2026-12-27 (#96): the run has **three phases**.

1. **Speed, levels 0 to 12 (2 min).** The speed starts as before and rises a little every 10 s, until the road moves twice as fast. Fuel is plentiful. Only cruisers at first; switchers from level 6 (1 min).
2. **Character and scarcity, from level 12.** The speed stays at its top. Brakers join at level 12, weavers at 15, and cars with character become more frequent. Ordinary cans come further apart.
3. **Not enough fuel, from about level 15.** The ordinary cans no longer cover the drain. A player who only follows the guide runs dry after about 3 min 10 s; the bonus cans, away from the guide, are the way to last longer.

| Name | Unit | Level 0 | Rule | Limit | Reached at |
| --- | --- | --- | --- | --- | --- |
| `closing` | u/s | 240 | `min(240 + 20 × L, 480)` | 480 | 12 |
| `road_speed` | u/s | 360 | `min(360 + 30 × L, 720)` | 720 | 12 |
| `interval` | steps | 54 (900 ms) | `max(54 − 2 × L, 24)` | 24 (400 ms) | 15 |
| `drain` | units per step | 8 | `8 + min(L, 8)` | 16 | 8 |
| `kinds` | count | 1 | Kinds with *from level* ≤ L: 1 below 6, 2 below 12, 3 below 15, then 4 | 4 | 15 |
| `extra` | draws | 0 | `clamp(L − 11, 0, 6)`: draws that always give a car with character | 6 | 17 |
| `can_every` | steps | 150 (2.5 s) | 150 up to level 12, then `min(150 + 15 × (L − 12), 300)` | 300 (5 s) | 22 |

| Level | Begins at | Closing | Road | Interval | Drain | Can every | Kinds | Cruisers among cars |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | 0 s | 240 | 360 | 54 | 8 | 150 | 1 | All |
| 6 | 60 s | 360 | 540 | 42 | 14 | 150 | 2 | 1 in 2 |
| 12 | 120 s | 480 | 720 | 30 | 16 | 150 | 3 | 1 in 4 |
| 15 | 150 s | 480 | 720 | 24 | 16 | 195 | 4 | 1 in 8 |
| 17 | 170 s | 480 | 720 | 24 | 16 | 225 | 4 | 1 in 10 |
| 22 and later | 220 s | 480 | 720 | 24 | 16 | 300 | 4 | 1 in 10 |

- **Fuel balance:** an ordinary can brings 3,000 units. Up to level 14 they bring more than the drain uses: at level 12, 20 units a step against 16. At level 15, 15.4 against 16, and at the limit 10. A bonus can adds 5 units a step on average.
- **Shortest time to react,** at the limit: a car is in sight for 1.6 s before it reaches the player's car; a switcher's move begins 0.83 s before, with its signal shown from the start; a braker shows its lights 0.98 s before and speeds up 0.73 s before. A lane change takes 133 ms.
- Constants without a level, in `fuel_lane_tuning.gd` with the tables above: `FUEL_MAX` 7,200, `CAN_FUEL` 3,000, `CRASH_FUEL` 2,400, `FIRST_CAR` 60, `BREAK_AFTER_CRASH` 60, `FIRST_CAN` 75, `CAN_EVERY` 150, `TOP_LEVEL` 12, `CAN_EVERY_STEP` 15, `LATEST_CAN_EVERY` 300, `MAX_EXTRA` 6, `BONUS_EVERY` 600, `LEG` 90, `MOVE` 8, `MARGIN` 24, `PLAN_AHEAD` 600, `END_TICKS` 30, and the values of [the car](#the-players-car) and [the objects](#objects-on-the-road).

## Random generation

**[9]** Three kinds of draws share the one generator, in this order within a step:

1. **Stops,** in `_init` and every upkeep: while (index of the last planned stop + 1) × 90 < `tick` + 600, draw one more among the same lane and its neighbours, in rising order. Stop 0 is lane 1.
2. **Car,** when due: `k = randi_range(0, kinds(L) + extra(L) − 1)`; if `k ≥ kinds(L)` the kind is `1 + (k − kinds(L)) mod (kinds(L) − 1)`, a kind other than the cruiser, otherwise `k`; then one index into its permitted choices, listed by lane, then side (left before right). A cruiser or braker has one choice per lane; a switcher or weaver one per side that exists. If the drawn kind has no permitted choice, the car becomes a cruiser and the index is drawn among the permitted lanes of a cruiser.
3. **Bonus can,** when due: one index into the lanes whose centre is at least 120 u from the guide when it arrives. An ordinary can needs no draw: it goes into the lane nearest to the guide at its arrival.

The arrival of a can is the first step in which its centre is at or below 800 u. The guide never depends on the player; the cars do not either. The same seed and the same presses give the same run.

**Collisions [10].** As above: rectangles, after the movement of the step. In one step the player's car moves at most 15 u sideways, and an object at most 10 u down, so nothing is passed through between two steps.

## Pause, restart and end

- **Pause [13].** No step runs. `on_pause` calls `GameTouch.forget()`. The target lane is kept, so a lane change in progress finishes after the countdown of 2 s.
- **Restart [14].** A new instance with a new seed. Nothing is kept.
- **End.** Everything stops; the road stays for 30 ticks with an empty tank in the HUD, then `finished`.

## Presentation

**Elements [15].** The HUD belongs to the shell; the status shows the fuel. There is no text inside the playfield.

| Element | Drawing | Tokens |
| --- | --- | --- |
| Road edges | Lines of 8 u at x = 92 and 576 u | `line` |
| Lane marks | Dashes of 8 × 48 u between the lanes, 48 u apart, moving with the road | `line` |
| Player's car | Box of 56 × 88 u with an outline of 4 u, a windscreen bar of 40 × 8 u near the top | `cyan`, `ink` |
| Car | Box of 56 × 88 u with an outline of 8 u, empty inside; windscreen bar near the bottom, because it drives the same way and is seen from behind | `danger`, `surface` |
| Turn signal | A filled triangle of 16 u on the signalled side of a switcher, steady | `amber` |
| Brake lights | Two squares of 12 u at the top corners of a braker | `amber` |
| Weaver | Two small chevrons on its roof pointing to both sides | `amber` |
| Can | A drum seen from above: a circle of 40 u with a plus of 20 u inside, the shape of [collected things](../design/visual-system.md) | `good`, `ink` |
| Bonus can | The same with a ring of 4 u at a distance of 6 u around it | `good`, `ink` |
| Crash | A diagonal cross of 72 u with lines of 8 u over the player's car | `danger` |

- Every drawing of a car is larger than its hit area, so contact is never counted where nothing is seen to touch.
- **Without colour [NFR-ACC-004]:** in greyscale the player's car is solid, other cars are empty boxes, warnings are solid marks on them, cans are solid circles with a plus, the bonus can with a ring. The meaning of a warning lies in its shape and place: triangle on a side, squares at the top, chevrons on the roof.

**Animations [16]**

| Event | Full | Reduced motion |
| --- | --- | --- |
| Movement of cars and road | Drawn between the last two steps ([interpolation](common-rules.md#pause-slow-frames-and-other-rates)) | Same; it belongs to the rules |
| Lane marks | Move with the distance driven | Not drawn |
| Can collected | A plus of 40 u at its place that fades out over 12 ticks | It stays for 12 ticks, then a cut |
| Crash | The cars disappear at once; the cross stays for 30 ticks | Same |

No particles, no shake, no blinking: warnings are steady.

**Flashing [NFR-ACC-005], worst case.** Warnings never blink. Lane marks move with the distance driven, so the rising speed is seen; they pass a place 7.5 times a second at the limit, but they are thin and cover less than 2 % of the playfield, and they are not drawn with reduced motion. Cars are outlines, not filled.

**Sound [17]**

| Cue | Trigger | Visible partner | Sound |
| --- | --- | --- | --- |
| `steer` | A press that changes the target lane | The car moves | Own: `sounds/steer.wav`, pulse, 392 × 20, 20 ms |
| `good` | A can collected | Plus, fuel in the HUD | [Shared](../services/audio.md#recipes) |
| `bad` | A crash, if the run continues | Cross, fuel in the HUD | Shared |
| `warning` | The fuel falls below 25 % | Fuel in the HUD | Shared, at most once until it is above 25 % again |

## Structure

**Files [19]** in `games/fuel_lane/`: `definition.tres`, `icon.png`, `fuel_lane.tscn`, `fuel_lane.gd` (root, `MiniGame`), `fuel_lane_road.gd` (drawing), `fuel_lane_rules.gd`, `fuel_lane_tuning.gd`, `sounds/steer.wav`.

```text
FuelLane               Control, 672 × 960, extends MiniGame; owns rules and GameTouch
└── Road               Control, ignores touches, clips its content; draws everything in _draw
```

**Step of the view:** keep the previous positions; `rules.step(touch.take_actions())`; read `score`, `fuel` and `events`; emit `score_changed`, `status_changed` and `sound_requested` when needed, each cue at most once. In `_process`, while RUNNING, `Road` receives the interpolation fraction and calls `queue_redraw()`. The status is also emitted once in `_ready`, with 100 %.

**Data of the rules [18]**

| Field | Type | Meaning |
| --- | --- | --- |
| `tick`, `next_car`, `next_can` | `int` | Time |
| `x`, `target` | `int` | Centre of the player's car in subunits; target lane |
| `fuel`, `distance`, `score`, `cans`, `bonus_cans`, `crashes`, `low_fuel` | `int`, `bool` | State and totals |
| `first_leg`, `stops` | `int`, `PackedInt32Array` | The guide's leg of the first stop; lanes of the planned stops |
| `cars` | `Array[PackedInt32Array]` | In order of making: kind, step of making, closing speed, lane, side (−1, 0, 1) |
| `can_list` | `Array[PackedInt32Array]` | Step of making, closing speed, lane, bonus (0 or 1) |
| `is_over` | `bool` | End |
| `events` | `PackedInt32Array` | What happened in the last step: 0 steer, 1 can, 2 bonus can, 3 crash, 4 low fuel. Emptied at the start of each step |
| `rng` | `RandomNumberGenerator` | The only source of chance |

`snapshot()` returns all of them except `events`, with `rng.state` in place of `rng`. The rules offer `car_position(car, at_tick) -> PackedInt32Array` (x and y in subunits), which collision, the permitted check and drawing all use, so they cannot disagree.

**Contract [23].** Implemented without an exception: `setup` creates rules and touch, `start` begins the steps, `on_pause` forgets touches, `on_resume` does nothing, `debug_snapshot` returns the snapshot. Reduced motion is read when `Road` draws. The game never emits `failed` and has no error code of its own.

| Definition | Value |
| --- | --- |
| `id`, `title` | `fuel_lane`, Fuel Lane |
| `scene_path` | `res://games/fuel_lane/fuel_lane.tscn` |
| `sound_cues` | `steer`, `good`, `bad`, `warning` |
| `icon` | Road edges and a dashed lane line in `line`; the player's car in `cyan`; a can, a circle in `good`, ahead of it; a car in `danger` in the other lane |

| Key | Spanish (MVP) | English |
| --- | --- | --- |
| `FUEL_LANE_GENRE` | Carrera | Racing |
| `FUEL_LANE_GOAL` | Llega lo más lejos posible antes de quedarte sin combustible. | Drive as far as you can before the fuel runs out. |
| `FUEL_LANE_CONTROLS` | Toca a la izquierda o a la derecha para cambiar de carril y recoge los bidones. | Tap left or right to change lanes and collect the cans. |
| `FUEL_LANE_FUEL` | Combustible | Fuel |
| `FUEL_LANE_DISTANCE` | Distancia | Distance |
| `FUEL_LANE_CANS` | Bidones | Cans |
| `FUEL_LANE_CRASHES` | Choques | Crashes |

**Performance [21].** A car lives at most 1,100 / 4 = 275 steps at the lowest closing speed, and one is made at most every 24 steps; the model never had more than 8 cars at once, and FL-12 allows 12. With at most 4 cans that is fewer than 150 rectangles and polygons. Making a car follows the way of at most 6 choices for 275 steps each, at most 2.5 times a second.

## Edge cases

**[20]**

| Case | Result |
| --- | --- |
| Press left in lane 0 | Target stays 0; no `steer` |
| Two presses in one step, left and right | They cancel; no change, no `steer` |
| Crash and can in one step | The crash first, then the can counts |
| Crash with less than 2,400 units | The fuel becomes 0 or less: over in the same step |
| Two cars touched in one step | One crash; all cars are gone |
| A car is due in the step of a crash | It is not made; `next_car` was replaced |
| Fuel exactly 0 after the drain | Over |
| Can that arrives while the guide moves | It goes into the lane nearest to the guide at that step |
| Bonus can with no lane 120 u from the guide | Impossible: the guide occupies at most two neighbouring lanes, so at least one lane is 240 u away |
| Score at the maximum | It stays at 9,999,999; the run continues |
| Several ticks in one frame | The first receives the presses; the picture jumps by at most 75 u |
| A run without any press | The car stays in lane 1; median 15 s, at most 48 s in 200 runs of the model |

## Test scenarios

**[22]** *Rules* scenarios are unit tests that call `step`. Where cars or cans are named, the test replaces `cars` and `can_list` before the step and sets `next_car` and `next_can` to 1,000,000. "A cruiser in lane *l*" is made in step 0 with closing speed 240.

| ID | Precondition | Action | Expected |
| --- | --- | --- | --- |
| FL-01 | New rules, 200 seeds | Read them | Lane 1, fuel 7,200, no car; after 61 steps one car of kind cruiser, made in S(60); after 76 steps one can |
| FL-02 | No cars, no cans | Press right in S(0) | x = 291, 306, 321 … 396 u after S(0) to S(7); target 2 |
| FL-03 | As FL-02 | Press right in S(0) and S(1) | Target 3; x reaches 516 u after S(15) |
| FL-04 | No cars, no cans, also none made | No press | Fuel 7,200 − 8 × 600 after S(599); over in S(866) |
| FL-05 | A cruiser in lane 1 | No press | Crash in S(196): fuel 7,200 − 197 × 8 − 2,400, no car, `next_car` 256 |
| FL-06 | A cruiser in lane 1 | Press right in S(150) | No crash |
| FL-07 | A switcher in lane 2 signalling left | No press | Still in lane 2 in S(94); 5 u to the left in S(95), the step in which its centre reaches 320 u; centred on lane 1 in S(118); crash in S(196) |
| FL-08 | A braker in lane 1 | No press | Its centre is at 240 u in S(75) and moves 7 u per step after it; crash in S(144) |
| FL-09 | A weaver in lane 1 with side right | Read its positions for 200 steps | In lane 1 up to S(59); 5 u to the right in S(60); in lane 2 from S(83) to S(119); 5 u back in S(120); in lane 1 again from S(143) |
| FL-10 | A can in lane 1, made in S(0) with closing 240, fuel 3,000 | No press | Collected in S(201): fuel 3,000 − 202 × 8 + 3,000 = 4,384; 25 points more than without it |
| FL-11 | Values at levels 0, 5, 8, 15, 16, 18, 1,018 | Read the functions | Closing 240, 340, 400, 480, 480, 480, 480; road 360, 510, 600, 720, 720, 720, 720; interval 54, 44, 38, 24, 24, 24, 24; drain 8, 13, 16, 16, 16, 16, 16; kinds 1, 1, 2, 4, 4, 4, 4; extra 0, 0, 0, 4, 5, 6, 6; can every 150, 150, 150, 195, 210, 240, 300 |
| FL-12 | 200 seeds, the [driver's player](#driver) | Until the end | No crash; every car outside the guide's area; at most 12 cars; the run ends by an empty tank, not before S(10,800) (3 min) |
| FL-13 | One crash left: fuel 2,000, a cruiser in lane 1 | No press | Over in S(196), the step of the crash; `tick` stays 196 |
| FL-14 | 1,204 m of distance, 29 cans and 2 bonus cans, 2 crashes | Build the details | `1204 m`, `31`, `2` |
| FL-15 | The scene, with the driver | Run to the end | `finished` 30 ticks after `is_over`, once |
| FL-16 | The scene, reduced motion on and off | Same seed and driver | Equal snapshots; no lane marks with reduced motion |
| FL-17 | The scene, during a lane change | Pause for 300 frames, resume | The same snapshots as without the pause |

### Driver

For the [contract tests](../architecture/contracts.md#contract-tests): the seed 2,654,435,769. The player's target is always the guide's lane, and the lane of its next stop from the first step of each of its moves; it presses towards that lane when its target differs, until step 1,200; then no presses, so the fuel runs out and the run ends by itself. The same player without the limit is the one of FL-12. The recorded file is made when the game exists, because the cars depend on the generator of the engine.

## Originality

Driving up a road and avoiding slower cars, with fuel to collect, is a general idea found in many arcade and mobile games. Nothing that identifies a known game is used: no name, car, road, colours or music of any title. What is defined here by this project: the guide that makes every car avoidable, cans that mark the safe lane, the bonus can that tempts away from it, cars that announce their intention by a shape on the car, fuel as the only resource, every number and the look. Against the [checklist](../design/visual-system.md#originality-checklist): every element is drawn for the project from basic shapes, and nothing addresses children.

**Name check, 2026-12-26**, by web search; a search cannot prove that a name is free. The first working title *Fuel Rush* was dropped: an Android game of that name is an endless highway race in which fuel canisters are collected. For **Fuel Lane** no game was found. Other small games share the idea of collecting fuel (*Out Of Fuel*, *Neon's Racer*) or of cars that signal before changing lanes (*No Brake Cars*); only their store texts were read. The name stays open for the owner like Q-013.

## Simulation

**Calculated, 2026-12-26,** by a throwaway program outside the repository that follows these rules, with another random generator than Godot.

- **Fairness,** with the three phases of #96: the driver's player, without its limit, drove 40 seeds without a crash until its tank was empty, after 11,501 or 11,502 steps (3 min 12 s); every car had at least two permitted choices.
- **No press:** median 15 s, at most 48 s in 200 runs.

**To decide with real players:** the drain at the limit, the length of a lane change, whether the warnings are read in time, and how often the bonus can tempts. A change before release is free ([rule](common-rules.md#difficulty)), with FL-12 run again.
