class_name KiteGatesRules
extends RefCounted
## The rules of Kite Gates (docs/games/kite-gates.md#rules). Integers only and one
## generator, so the same seed and actions give the same run (common rules).

enum Phase { WAITING, FLYING, OVER }
enum Event { FLAP, PASSED }

## Fields of a gate.
const MADE := 0
const CENTRE := 1
const GAP := 2
const SPEED := 3
const PASSED := 4
const PRESS := 1

var tick := 0
var flight := 0
var next_gate := KiteGatesTuning.FIRST_GATE
var phase := Phase.WAITING
var y := KiteGatesTuning.START_Y
var speed := 0
var score := 0
var flaps := 0
var last_centre := KiteGatesTuning.FIRST_CENTRE
var gates: Array[PackedInt32Array] = []
var is_over := false
var events := PackedInt32Array()

var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed


## Exactly one tick (docs/games/kite-gates.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	var flapped := false
	for action in actions:
		if action >> 22 == PRESS:
			flapped = true
	if flapped:
		speed = KiteGatesTuning.FLAP_SPEED
		flaps += 1
		events.append(Event.FLAP)
		phase = Phase.FLYING
	if phase == Phase.WAITING:
		tick += 1
		return
	speed = mini(speed + KiteGatesTuning.GRAVITY_STEP, KiteGatesTuning.MAX_FALL)
	y += speed
	if y < KiteGatesTuning.CEILING_CENTRE:
		y = KiteGatesTuning.CEILING_CENTRE
		speed = maxi(speed, 0)
	if _crashed():
		phase = Phase.OVER
		is_over = true
		return
	for index in gates.size():
		var gate := gates[index]
		if (
			gate[PASSED] == 0
			and gate_left(gate) + KiteGatesTuning.GATE_WIDTH <= KiteGatesTuning.KITE_LEFT
		):
			gates[index][PASSED] = 1
			score = mini(score + 1, GameResult.MAX_SCORE)
			events.append(Event.PASSED)
	_upkeep()
	flight += 1
	tick += 1


func snapshot() -> Dictionary:
	var copied: Array[PackedInt32Array] = []
	for gate in gates:
		copied.append(gate.duplicate())
	return {
		"tick": tick,
		"flight": flight,
		"next_gate": next_gate,
		"phase": phase,
		"y": y,
		"speed": speed,
		"score": score,
		"flaps": flaps,
		"last_centre": last_centre,
		"gates": copied,
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## The left edge of a gate now, in subunits.
func gate_left(gate: PackedInt32Array) -> int:
	return KiteGatesTuning.PLAYFIELD_WIDTH - gate[SPEED] * (flight - gate[MADE])


## The details of the result, in order (docs/games/kite-gates.md#score).
func details() -> Array[ResultDetail]:
	return [
		ResultDetail.new(&"KITE_GATES_TIME", "%d s" % (flight / 60)),
		ResultDetail.new(&"KITE_GATES_FLAPS", str(flaps)),
	]


## Permitted centres for the next gate at [param level_now], rising.
func permitted_centres(level_now: int) -> PackedInt32Array:
	var half_gap := KiteGatesTuning.gap(level_now) / 2
	var lowest := KiteGatesTuning.TOP + half_gap + KiteGatesTuning.MARGIN
	var highest := KiteGatesTuning.GROUND - half_gap - KiteGatesTuning.MARGIN
	var reach := KiteGatesTuning.shift(level_now) / KiteGatesTuning.CENTRE_STEP
	var result := PackedInt32Array()
	for k in range(-reach, reach + 1):
		var centre := last_centre + k * KiteGatesTuning.CENTRE_STEP
		if centre >= lowest and centre <= highest:
			result.append(centre)
	return result


func _crashed() -> bool:
	if y + KiteGatesTuning.HALF >= KiteGatesTuning.GROUND:
		return true
	for gate in gates:
		var left := gate_left(gate)
		if (
			left < KiteGatesTuning.KITE_RIGHT
			and KiteGatesTuning.KITE_LEFT < left + KiteGatesTuning.GATE_WIDTH
		):
			var half_gap := gate[GAP] / 2
			if y - KiteGatesTuning.HALF < gate[CENTRE] - half_gap:
				return true
			if y + KiteGatesTuning.HALF > gate[CENTRE] + half_gap:
				return true
	return false


func _upkeep() -> void:
	var index := 0
	while index < gates.size():
		if gate_left(gates[index]) + KiteGatesTuning.GATE_WIDTH <= 0:
			gates.remove_at(index)
		else:
			index += 1
	if flight == next_gate:
		var level_now := KiteGatesTuning.level(score)
		var options := permitted_centres(level_now)
		var centre := options[_rng.randi_range(0, options.size() - 1)]
		last_centre = centre
		gates.append(
			PackedInt32Array(
				[
					flight,
					centre,
					KiteGatesTuning.gap(level_now),
					KiteGatesTuning.gate_speed(level_now),
					0
				]
			)
		)
		next_gate = flight + KiteGatesTuning.interval(level_now)
