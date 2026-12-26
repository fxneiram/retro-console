class_name NeonDodgeRules
extends RefCounted
## The rules of Neon Dodge (docs/games/neon-dodge.md#rules). Integers only and one
## generator, so the same seed and actions give the same run (common rules).

enum Event { DISC, LIFE_LOST, LARGE_WAVE }

## Encoding of an event: kind × EVENT_BASE + place.
const EVENT_BASE := 1024
const DRAG := 3
const DRAG_OFFSET := 1024
## Fields of a wave; its lanes follow.
const SIDE := 0
const ENTER := 1
const SPEED := 2
const PATTERN := 3
const LANES := 4
## Fields of a disc.
const COLUMN := 0
const ROW := 1
const UNTIL := 2

var tick := 0
var next_wave := NeonDodgeTuning.FIRST_WAVE
var x := NeonDodgeTuning.START_X
var y := NeonDodgeTuning.START_Y
var goal_x := NeonDodgeTuning.START_X
var goal_y := NeonDodgeTuning.START_Y
var lives := NeonDodgeTuning.LIVES
var score := 0
var streak := 0
var best_streak := 0
var discs := 0
var disc_points := 0
var first_leg := 0
var stops: Array[PackedInt32Array] = []
var disc_list: Array[PackedInt32Array] = []
var waves: Array[PackedInt32Array] = []
var is_over := false
## What happened in the last step, kind × 1024 + place; emptied at each step.
var events := PackedInt32Array()
## For tests and drawing only, like events: the place of the last collected disc
## and the number of permitted lanes of the last wave made.
var collected_at := PackedInt32Array()
var permitted_count := 0

var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	stops.append(
		PackedInt32Array([NeonDodgeTuning.FIRST_STOP_COLUMN, NeonDodgeTuning.FIRST_STOP_ROW])
	)
	_plan_stops()
	disc_list.append(PackedInt32Array([stops[1][0], stops[1][1], NeonDodgeTuning.DISC_TICKS]))


## Exactly one tick (docs/games/neon-dodge.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	collected_at = PackedInt32Array()
	for action in actions:
		if action >> 22 == DRAG:
			_drag(((action >> 11) & 2047) - DRAG_OFFSET, (action & 2047) - DRAG_OFFSET)
	x += clampi(goal_x - x, -NeonDodgeTuning.MAX_STEP, NeonDodgeTuning.MAX_STEP)
	y += clampi(goal_y - y, -NeonDodgeTuning.MAX_STEP, NeonDodgeTuning.MAX_STEP)
	if _hit():
		_lose_life()
		if is_over:
			_score()
			return
	_discs()
	_score()
	_upkeep()
	tick += 1


func snapshot() -> Dictionary:
	return {
		"tick": tick,
		"next_wave": next_wave,
		"x": x,
		"y": y,
		"goal_x": goal_x,
		"goal_y": goal_y,
		"lives": lives,
		"score": score,
		"streak": streak,
		"best_streak": best_streak,
		"discs": discs,
		"disc_points": disc_points,
		"first_leg": first_leg,
		"stops": _copy(stops),
		"disc_list": _copy(disc_list),
		"waves": _copy(waves),
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## How far the front of a wave is inside the arena at [param at_tick], in subunits.
static func front(wave: PackedInt32Array, at_tick: int) -> int:
	return maxi(wave[SPEED] * (at_tick - wave[ENTER]), 0)


## The hit area of the shard in [param lane] of a wave whose front is [param depth]
## inside the arena: left, top, right, bottom in subunits of the playfield.
static func shard_box(side: int, lane: int, depth: int) -> PackedInt32Array:
	var across := NeonDodgeTuning.LANE * lane + NeonDodgeTuning.SHARD_INSET
	var size := NeonDodgeTuning.SHARD
	var left := 0
	var top := 0
	match side:
		NeonDodgeTuning.Side.TOP:
			left = NeonDodgeTuning.ARENA_LEFT + across
			top = NeonDodgeTuning.ARENA_TOP + depth - size
		NeonDodgeTuning.Side.BOTTOM:
			left = NeonDodgeTuning.ARENA_LEFT + across
			top = NeonDodgeTuning.ARENA_TOP + NeonDodgeTuning.ARENA_HEIGHT - depth
		NeonDodgeTuning.Side.LEFT:
			left = NeonDodgeTuning.ARENA_LEFT + depth - size
			top = NeonDodgeTuning.ARENA_TOP + across
		_:
			left = NeonDodgeTuning.ARENA_LEFT + NeonDodgeTuning.ARENA_WIDTH - depth
			top = NeonDodgeTuning.ARENA_TOP + across
	return PackedInt32Array([left, top, left + size, top + size])


static func lane_count(side: int) -> int:
	if side == NeonDodgeTuning.Side.TOP or side == NeonDodgeTuning.Side.BOTTOM:
		return NeonDodgeTuning.COLUMNS
	return NeonDodgeTuning.ROWS


## The length of the way of a wave across the arena, in subunits.
static func way(side: int) -> int:
	if side == NeonDodgeTuning.Side.TOP or side == NeonDodgeTuning.Side.BOTTOM:
		return NeonDodgeTuning.ARENA_HEIGHT
	return NeonDodgeTuning.ARENA_WIDTH


## The guide at [param at_tick]: x and y in subunits.
func guide(at_tick: int) -> PackedInt32Array:
	return guide_in(stops, first_leg, at_tick)


## The guide from planned [param planned] stops whose first belongs to [param leg_zero].
static func guide_in(planned: Array, leg_zero: int, at_tick: int) -> PackedInt32Array:
	var leg := at_tick / NeonDodgeTuning.LEG
	var into := at_tick % NeonDodgeTuning.LEG
	var entry: PackedInt32Array = planned[leg - leg_zero]
	var here := NeonDodgeTuning.stop_position(entry[0], entry[1])
	if into < NeonDodgeTuning.REST:
		return here
	var next: PackedInt32Array = planned[leg + 1 - leg_zero]
	var there := NeonDodgeTuning.stop_position(next[0], next[1])
	var share := into - NeonDodgeTuning.REST
	return PackedInt32Array(
		[
			here[0] + (there[0] - here[0]) * share / NeonDodgeTuning.REST,
			here[1] + (there[1] - here[1]) * share / NeonDodgeTuning.REST,
		]
	)


## The details of the result, in order (docs/games/neon-dodge.md#score).
func details() -> Array[ResultDetail]:
	return [
		ResultDetail.new(&"NEON_DODGE_TIME", "%d s" % (tick / 60)),
		ResultDetail.new(&"NEON_DODGE_DISCS", str(discs)),
		ResultDetail.new(&"NEON_DODGE_BEST_STREAK", str(best_streak)),
	]


static func _overlap(box: PackedInt32Array, cx: int, cy: int, half: int) -> bool:
	return box[0] < cx + half and cx - half < box[2] and box[1] < cy + half and cy - half < box[3]


static func _copy(list: Array[PackedInt32Array]) -> Array[PackedInt32Array]:
	var copied: Array[PackedInt32Array] = []
	for item in list:
		copied.append(item.duplicate())
	return copied


func _drag(dx: int, dy: int) -> void:
	goal_x = clampi(goal_x + dx * NeonDodgeTuning.SUB, NeonDodgeTuning.MIN_X, NeonDodgeTuning.MAX_X)
	goal_y = clampi(goal_y + dy * NeonDodgeTuning.SUB, NeonDodgeTuning.MIN_Y, NeonDodgeTuning.MAX_Y)


func _hit() -> bool:
	for wave in waves:
		if tick <= wave[ENTER]:
			continue
		var depth := front(wave, tick)
		for index in range(LANES, wave.size()):
			var box := shard_box(wave[SIDE], wave[index], depth)
			if _overlap(box, x, y, NeonDodgeTuning.CORE_HALF):
				return true
	return false


func _lose_life() -> void:
	lives -= 1
	streak = 0
	events.append(Event.LIFE_LOST * EVENT_BASE)
	if lives <= 0:
		is_over = true
		return
	waves.clear()
	next_wave = tick + NeonDodgeTuning.BREAK_AFTER_LOSS


func _discs() -> void:
	var index := 0
	while index < disc_list.size():
		var disc := disc_list[index]
		var at := NeonDodgeTuning.stop_position(disc[COLUMN], disc[ROW])
		var box := PackedInt32Array(
			[
				at[0] - NeonDodgeTuning.DISC_HALF,
				at[1] - NeonDodgeTuning.DISC_HALF,
				at[0] + NeonDodgeTuning.DISC_HALF,
				at[1] + NeonDodgeTuning.DISC_HALF,
			]
		)
		if _overlap(box, x, y, NeonDodgeTuning.CORE_HALF):
			streak += 1
			best_streak = maxi(best_streak, streak)
			discs += 1
			disc_points += NeonDodgeTuning.disc_points(streak)
			events.append(Event.DISC * EVENT_BASE + disc[ROW] * 16 + disc[COLUMN])
			collected_at = at
			disc_list.remove_at(index)
		elif tick >= disc[UNTIL]:
			streak = 0
			disc_list.remove_at(index)
		else:
			index += 1


func _score() -> void:
	score = mini(tick / 6 + disc_points, GameResult.MAX_SCORE)


func _upkeep() -> void:
	var index := 0
	while index < waves.size():
		var wave := waves[index]
		if front(wave, tick) - NeonDodgeTuning.SHARD >= way(wave[SIDE]):
			waves.remove_at(index)
		else:
			index += 1
	var leg := tick / NeonDodgeTuning.LEG
	while first_leg < leg:
		stops.remove_at(0)
		first_leg += 1
	if tick > 0 and tick % NeonDodgeTuning.LEG == 0:
		var next := stops[1]
		disc_list.append(PackedInt32Array([next[0], next[1], tick + NeonDodgeTuning.DISC_TICKS]))
	_plan_stops()
	if tick == next_wave:
		_make_wave()


## While (index of the last planned stop + 1) × 120 < tick + 600, one more stop.
func _plan_stops() -> void:
	while (first_leg + stops.size()) * NeonDodgeTuning.LEG < tick + NeonDodgeTuning.PLAN_AHEAD:
		var last := stops[stops.size() - 1]
		var options: Array[PackedInt32Array] = []
		for row in range(1, NeonDodgeTuning.ROWS):
			for column in range(1, NeonDodgeTuning.COLUMNS):
				var dc := absi(column - last[0])
				var dr := absi(row - last[1])
				if dc <= NeonDodgeTuning.STOP_REACH and dr <= NeonDodgeTuning.STOP_REACH:
					if maxi(dc, dr) >= NeonDodgeTuning.STOP_MIN_STEP:
						options.append(PackedInt32Array([column, row]))
		stops.append(options[_rng.randi_range(0, options.size() - 1)])


## Draws side, pattern and lanes (docs/games/neon-dodge.md#random-generation).
func _make_wave() -> void:
	var level_now := NeonDodgeTuning.level(tick)
	next_wave = tick + NeonDodgeTuning.wave_interval(level_now)
	var side := _rng.randi_range(0, 3)
	var pattern := _rng.randi_range(0, NeonDodgeTuning.patterns(level_now) - 1)
	var speed := NeonDodgeTuning.shard_speed(level_now)
	var enter := tick + NeonDodgeTuning.warning(level_now)
	if side == NeonDodgeTuning.Side.BOTTOM:
		enter += NeonDodgeTuning.BOTTOM_EXTRA
	var permitted := permitted_lanes(side, enter, speed)
	permitted_count = permitted.size()
	var lanes := _choose_lanes(pattern, side, permitted)
	var wave := PackedInt32Array([side, enter, speed, pattern])
	wave.append_array(lanes)
	waves.append(wave)
	if pattern == NeonDodgeTuning.Pattern.COMB or pattern == NeonDodgeTuning.Pattern.WALL:
		events.append(Event.LARGE_WAVE * EVENT_BASE)


## Lanes in which no shard would touch the guide's square at any step of the flight.
## All shards of a wave share their place along the way, so each step compares that
## place once and then marks the lanes across the square.
func permitted_lanes(side: int, enter: int, speed: int) -> PackedInt32Array:
	var count := lane_count(side)
	var vertical := count == NeonDodgeTuning.COLUMNS
	var forbidden: Array[bool] = []
	forbidden.resize(count)
	forbidden.fill(false)
	var length := way(side)
	var at := enter + 1
	var probe := PackedInt32Array([side, enter, speed, 0])
	var half := NeonDodgeTuning.GUIDE_HALF
	while front(probe, at) - NeonDodgeTuning.SHARD < length:
		var g := guide(at)
		# The shard of lane 0 gives the place along the way of every shard.
		var box := shard_box(side, 0, front(probe, at))
		var along_low := box[1] if vertical else box[0]
		var along_high := box[3] if vertical else box[2]
		var guide_along := g[1] if vertical else g[0]
		if along_low < guide_along + half and guide_along - half < along_high:
			var guide_across := g[0] if vertical else g[1]
			var origin := NeonDodgeTuning.ARENA_LEFT if vertical else NeonDodgeTuning.ARENA_TOP
			for lane in count:
				var low := origin + NeonDodgeTuning.LANE * lane + NeonDodgeTuning.SHARD_INSET
				if low < guide_across + half and guide_across - half < low + NeonDodgeTuning.SHARD:
					forbidden[lane] = true
		at += 1
	var result := PackedInt32Array()
	for lane in count:
		if not forbidden[lane]:
			result.append(lane)
	return result


func _choose_lanes(pattern: int, side: int, permitted: PackedInt32Array) -> PackedInt32Array:
	match pattern:
		NeonDodgeTuning.Pattern.AIMED:
			var across := x if lane_count(side) == NeonDodgeTuning.COLUMNS else y
			var origin := (
				NeonDodgeTuning.ARENA_LEFT
				if lane_count(side) == NeonDodgeTuning.COLUMNS
				else NeonDodgeTuning.ARENA_TOP
			)
			var best := permitted[0]
			var best_distance := -1
			for lane in permitted:
				var centre := origin + NeonDodgeTuning.LANE * lane + NeonDodgeTuning.LANE / 2
				var distance := absi(centre - across)
				if best_distance < 0 or distance < best_distance:
					best = lane
					best_distance = distance
			return PackedInt32Array([best])
		NeonDodgeTuning.Pattern.PAIR:
			var rest := permitted.duplicate()
			var first := rest[_rng.randi_range(0, rest.size() - 1)]
			rest.remove_at(rest.find(first))
			var second := rest[_rng.randi_range(0, rest.size() - 1)]
			return PackedInt32Array([mini(first, second), maxi(first, second)])
		NeonDodgeTuning.Pattern.BLOCK:
			var starts := PackedInt32Array()
			for lane in permitted:
				if permitted.has(lane + 1) and permitted.has(lane + 2):
					starts.append(lane)
			if not starts.is_empty():
				var start := starts[_rng.randi_range(0, starts.size() - 1)]
				return PackedInt32Array([start, start + 1, start + 2])
		NeonDodgeTuning.Pattern.COMB:
			var q := _rng.randi_range(0, 2)
			var comb := PackedInt32Array()
			for lane in permitted:
				if lane % 3 == q:
					comb.append(lane)
			return comb
		NeonDodgeTuning.Pattern.WALL:
			return permitted.duplicate()
	return PackedInt32Array([permitted[_rng.randi_range(0, permitted.size() - 1)]])
