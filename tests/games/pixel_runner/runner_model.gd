class_name PixelRunnerModel
extends RefCounted
## The passability model of docs/games/pixel-runner.md#passability: the runner alone
## inside one section, in whole steps at one speed. It gives the set of runner states
## from which a section can be passed, step by step, and a policy for the driver.

const T := preload("res://games/pixel_runner/pixel_runner_tuning.gd")

## Runner states reachable from the floor, as encoded keys.
static var _all: Array[int] = []
## (pattern, level, first) → Array of Dictionary[int, bool]: the good states at each step.
static var _good: Dictionary = {}
## (pattern, level, first) → Dictionary[int, Array[bool]]: memoized safe actions.
static var _safe: Dictionary = {}


static func encode(state: int, height: int, rise: int, air: int, queued: bool) -> int:
	return ((((state * 2 + int(queued)) * 128 + air) * 4096 + rise + 2048) * 65536) + height


static func decode(key: int) -> PackedInt32Array:
	var height := key % 65536
	var rest := key / 65536
	var rise := rest % 4096 - 2048
	rest /= 4096
	var air := rest % 128
	rest /= 128
	return PackedInt32Array([rest / 2, height, rise, air, rest % 2])


static func from_snapshot(snapshot: Dictionary) -> int:
	return encode(
		snapshot["state"], snapshot["height"], snapshot["rise"], snapshot["air"], snapshot["queued"]
	)


## The runner after one step with [param presses] presses (a bool is 0 or 1), as in
## the rules.
static func move(key: int, presses: int) -> int:
	var v := decode(key)
	var state := v[0]
	var height := v[1]
	var rise := v[2]
	var air := v[3]
	var queued := v[4] == 1
	for i in presses:
		match state:
			PixelRunnerRules.State.FLOOR:
				state = PixelRunnerRules.State.JUMP
				rise = T.JUMP_SPEED
				air = 0
				queued = false
			PixelRunnerRules.State.JUMP:
				if rise < 0 and height <= T.QUEUE_HEIGHT:
					queued = true
				elif air >= T.MIN_AIR:
					state = PixelRunnerRules.State.DROP
					rise = 0
			PixelRunnerRules.State.DROP:
				queued = true
	if state == PixelRunnerRules.State.JUMP:
		rise -= T.GRAVITY_STEP
		height += rise
		air += 1
	elif state == PixelRunnerRules.State.DROP:
		height -= T.DROP_SPEED
		air += 1
	if state != PixelRunnerRules.State.FLOOR and height <= 0:
		height = 0
		if queued:
			state = PixelRunnerRules.State.JUMP
			rise = T.JUMP_SPEED
			air = 0
			queued = false
		else:
			state = PixelRunnerRules.State.FLOOR
			rise = 0
			air = 0
	return encode(state, height, rise, air, queued)


static func all_states() -> Array[int]:
	if not _all.is_empty():
		return _all
	var floor_key := encode(PixelRunnerRules.State.FLOOR, 0, 0, 0, false)
	var seen: Dictionary[int, bool] = {floor_key: true}
	var queue: Array[int] = [floor_key]
	while not queue.is_empty():
		var key: int = queue.pop_back()
		for presses in 3:
			var next := move(key, presses)
			if not seen.has(next):
				seen[next] = true
				queue.append(next)
	_all.assign(seen.keys())
	return _all


static func lead_of(level: int, first: bool) -> int:
	return T.FIRST_LEAD if first else T.lead(level)


static func length_of(pattern: int, level: int, first: bool) -> int:
	return lead_of(level, first) + int(T.PATTERNS[pattern][T.BODY])


## True if the runner state [param key] touches an obstacle after local step [param k].
static func collides(pattern: int, level: int, first: bool, k: int, key: int) -> bool:
	var speed := T.speed(level)
	var lead := lead_of(level, first)
	var height := decode(key)[1]
	for obstacle: Array in T.PATTERNS[pattern][T.OBSTACLES]:
		var box := T.obstacle_box(obstacle[0], obstacle[1])
		var left := T.RUNNER_RIGHT + (lead + int(obstacle[2])) * speed - (k + 1) * speed
		if (
			left < T.RUNNER_RIGHT
			and T.RUNNER_LEFT < left + box[0] * T.SUB
			and box[1] * T.SUB < height + T.RUNNER_TOP
			and height + T.RUNNER_BOTTOM < box[2] * T.SUB
		):
			return true
	return false


## good[k]: the states before local step k from which the rest can be passed.
static func good(pattern: int, level: int, first: bool) -> Array:
	var id := (pattern * 1000 + level) * 2 + int(first)
	if _good.has(id):
		return _good[id]
	var length := length_of(pattern, level, first)
	var table: Array = []
	table.resize(length + 1)
	var last: Dictionary[int, bool] = {}
	for key in all_states():
		last[key] = true
	table[length] = last
	for k in range(length - 1, -1, -1):
		var here: Dictionary[int, bool] = {}
		var after: Dictionary = table[k + 1]
		for key in all_states():
			for presses in 2:
				var next := move(key, presses)
				if after.has(next) and not collides(pattern, level, first, k, next):
					here[key] = true
					break
		table[k] = here
	_good[id] = table
	return table


## The actions from [param key] before local step [param k] that keep the section
## passable: false for no press, true for a press.
static func safe_actions(pattern: int, level: int, first: bool, k: int, key: int) -> Array[bool]:
	var id := (pattern * 1000 + level) * 2 + int(first)
	if not _safe.has(id):
		_safe[id] = {}
	var memo: Dictionary = _safe[id]
	var memo_key := key * 256 + k
	if memo.has(memo_key):
		return memo[memo_key]
	var table := good(pattern, level, first)
	var found: Array[bool] = []
	memo[memo_key] = found
	if k + 1 >= table.size():
		found.assign([false, true])
		return found
	for presses in 2:
		var next := move(key, presses)
		if table[k + 1].has(next) and not collides(pattern, level, first, k, next):
			found.append(presses == 1)
	return found


## The section of a snapshot that the runner is in, and the local step:
## [pattern, level, first, k].
static func where(snapshot: Dictionary) -> PackedInt32Array:
	var section: PackedInt32Array = snapshot["sections"][0]
	var speed := T.speed(section[PixelRunnerRules.LEVEL])
	var k: int = (snapshot["distance"] - snapshot["section_from"]) / speed
	var first: bool = snapshot["section_from"] == 0
	return PackedInt32Array(
		[section[PixelRunnerRules.PATTERN], section[PixelRunnerRules.LEVEL], int(first), k]
	)
