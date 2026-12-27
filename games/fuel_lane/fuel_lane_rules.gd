class_name FuelLaneRules
extends RefCounted
## The rules of Fuel Lane (docs/games/fuel-lane.md#rules). Integers only and one
## generator, so the same seed and actions give the same run (common rules).

enum Kind { CRUISER, SWITCHER, BRAKER, WEAVER }
enum Event { STEER, CAN, BONUS_CAN, CRASH, LOW_FUEL }

## Fields of a car.
const KIND := 0
const MADE := 1
const CLOSING := 2
const LANE := 3
const SIDE := 4
## Fields of a can.
const CAN_MADE := 0
const CAN_CLOSING := 1
const CAN_LANE := 2
const BONUS := 3

const PRESS := 1

var tick := 0
var next_car := FuelLaneTuning.FIRST_CAR
var next_can := FuelLaneTuning.FIRST_CAN
var x := FuelLaneTuning.lane_x(FuelLaneTuning.START_LANE)
var target := FuelLaneTuning.START_LANE
var fuel := FuelLaneTuning.FUEL_MAX
var distance := 0
var score := 0
var cans := 0
var bonus_cans := 0
var crashes := 0
var low_fuel := false
var first_leg := 0
var stops := PackedInt32Array([FuelLaneTuning.START_LANE])
var cars: Array[PackedInt32Array] = []
var can_list: Array[PackedInt32Array] = []
var is_over := false
var events := PackedInt32Array()

var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	_plan()


## Exactly one tick (docs/games/fuel-lane.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	var before := target
	for action in actions:
		if action >> 22 != PRESS:
			continue
		if (action >> 11) & GameTouch.FIELD_MASK < FuelLaneTuning.HALF_SCREEN:
			target = maxi(target - 1, 0)
		else:
			target = mini(target + 1, FuelLaneTuning.LANES - 1)
	if target != before:
		events.append(Event.STEER)
	var level_now := FuelLaneTuning.level(tick)
	var aim := FuelLaneTuning.lane_x(target)
	x += clampi(aim - x, -FuelLaneTuning.STEER, FuelLaneTuning.STEER)
	distance += FuelLaneTuning.road_speed(level_now)
	fuel -= FuelLaneTuning.drain(level_now)
	if _hit():
		crashes += 1
		fuel -= FuelLaneTuning.CRASH_FUEL
		cars.clear()
		next_car = tick + FuelLaneTuning.BREAK_AFTER_CRASH
		events.append(Event.CRASH)
	_collect()
	if fuel <= 0:
		is_over = true
		return
	if fuel < FuelLaneTuning.LOW_FUEL:
		if not low_fuel:
			low_fuel = true
			events.append(Event.LOW_FUEL)
	else:
		low_fuel = false
	_upkeep(level_now)
	score = mini(
		(
			distance / FuelLaneTuning.METRE
			+ FuelLaneTuning.CAN_POINTS * cans
			+ FuelLaneTuning.BONUS_POINTS * bonus_cans
		),
		GameResult.MAX_SCORE
	)
	tick += 1


func snapshot() -> Dictionary:
	var copied_cars: Array[PackedInt32Array] = []
	for car in cars:
		copied_cars.append(car.duplicate())
	var copied_cans: Array[PackedInt32Array] = []
	for can in can_list:
		copied_cans.append(can.duplicate())
	return {
		"tick": tick,
		"next_car": next_car,
		"next_can": next_can,
		"x": x,
		"target": target,
		"fuel": fuel,
		"distance": distance,
		"score": score,
		"cans": cans,
		"bonus_cans": bonus_cans,
		"crashes": crashes,
		"low_fuel": low_fuel,
		"first_leg": first_leg,
		"stops": stops.duplicate(),
		"cars": copied_cars,
		"can_list": copied_cans,
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## The fuel as a whole percentage, never below 0.
func fuel_percent() -> int:
	return maxi(fuel, 0) * 100 / FuelLaneTuning.FUEL_MAX


## The details of the result, in order (docs/games/fuel-lane.md#score).
func details() -> Array[ResultDetail]:
	return [
		ResultDetail.new(&"FUEL_LANE_DISTANCE", "%d m" % (distance / FuelLaneTuning.METRE)),
		ResultDetail.new(&"FUEL_LANE_CANS", str(cans + bonus_cans)),
		ResultDetail.new(&"FUEL_LANE_CRASHES", str(crashes)),
	]


## The centre of [param car] in the step [param at_tick]: x and y in subunits.
## Collision, the permitted check and drawing all use it.
static func car_position(car: PackedInt32Array, at_tick: int) -> PackedInt32Array:
	var moves := at_tick - car[MADE]
	var closing := car[CLOSING]
	var y := FuelLaneTuning.SPAWN_Y + closing * moves
	if car[KIND] == Kind.BRAKER:
		var before := _moves_to(FuelLaneTuning.BRAKE_Y, closing)
		if moves > before:
			y += FuelLaneTuning.BRAKE_EXTRA * (moves - before)
	var home := FuelLaneTuning.lane_x(car[LANE])
	var side := car[SIDE]
	var shift := 0
	if car[KIND] == Kind.SWITCHER:
		var first := _moves_to(FuelLaneTuning.SWITCH_Y, closing)
		if moves >= first:
			shift = _slide(moves - first + 1)
	elif car[KIND] == Kind.WEAVER and moves >= FuelLaneTuning.WEAVE_PERIOD:
		var within := moves % FuelLaneTuning.WEAVE_PERIOD
		var moved := _slide(within + 1)
		if (moves / FuelLaneTuning.WEAVE_PERIOD) % 2 == 1:
			shift = moved
		else:
			shift = FuelLaneTuning.LANE_WIDTH - moved
	return PackedInt32Array([home + side * shift, y])


## The y of a can in the step [param at_tick], in subunits.
static func can_y(can: PackedInt32Array, at_tick: int) -> int:
	return FuelLaneTuning.SPAWN_Y + can[CAN_CLOSING] * (at_tick - can[CAN_MADE])


## The centre of the guide in the step [param at_tick], in subunits. Planned for at
## least PLAN_AHEAD steps after the current one.
func guide_x(at_tick: int) -> int:
	var leg := at_tick / FuelLaneTuning.LEG
	var into := at_tick % FuelLaneTuning.LEG
	var here := FuelLaneTuning.lane_x(stops[leg - first_leg])
	var start := FuelLaneTuning.LEG - FuelLaneTuning.MOVE
	if into < start:
		return here
	var there := FuelLaneTuning.lane_x(stops[leg + 1 - first_leg])
	return here + (there - here) * (into - start) / FuelLaneTuning.MOVE


## The lane of the guide in the step [param at_tick]: its stop, or the next stop
## from the first step of a move.
func guide_lane(at_tick: int) -> int:
	var leg := at_tick / FuelLaneTuning.LEG
	if at_tick % FuelLaneTuning.LEG >= FuelLaneTuning.LEG - FuelLaneTuning.MOVE:
		leg += 1
	return stops[leg - first_leg]


## True if [param car] never touches the guide's widened area.
func is_permitted(car: PackedInt32Array) -> bool:
	var reach_y := 2 * FuelLaneTuning.HALF_HEIGHT + FuelLaneTuning.MARGIN
	var reach_x := 2 * FuelLaneTuning.HALF_WIDTH + FuelLaneTuning.MARGIN
	var at := car[MADE] + 1
	var position := car_position(car, at)
	while position[1] < FuelLaneTuning.PLAYER_Y + reach_y:
		if (
			absi(position[1] - FuelLaneTuning.PLAYER_Y) < reach_y
			and absi(position[0] - guide_x(at)) < reach_x
		):
			return false
		at += 1
		position = car_position(car, at)
	return true


## The permitted choices for a car of [param kind] made now, as [lane, side], listed
## by lane, then side (left before right).
func permitted_choices(kind: int, closing: int) -> Array[PackedInt32Array]:
	var found: Array[PackedInt32Array] = []
	for lane in FuelLaneTuning.LANES:
		var sides := PackedInt32Array([0])
		if kind == Kind.SWITCHER or kind == Kind.WEAVER:
			sides = PackedInt32Array()
			for side: int in [-1, 1]:
				if lane + side >= 0 and lane + side < FuelLaneTuning.LANES:
					sides.append(side)
		for side in sides:
			var car := PackedInt32Array([kind, tick, closing, lane, side])
			if is_permitted(car):
				found.append(PackedInt32Array([lane, side]))
	return found


static func _moves_to(line: int, closing: int) -> int:
	return (line - FuelLaneTuning.SPAWN_Y + closing - 1) / closing


static func _slide(moves: int) -> int:
	return mini(FuelLaneTuning.SIDE_SPEED * moves, FuelLaneTuning.LANE_WIDTH)


func _hit() -> bool:
	for car in cars:
		var position := car_position(car, tick)
		if (
			absi(position[1] - FuelLaneTuning.PLAYER_Y) < 2 * FuelLaneTuning.HALF_HEIGHT
			and absi(position[0] - x) < 2 * FuelLaneTuning.HALF_WIDTH
		):
			return true
	return false


func _collect() -> void:
	var index := 0
	while index < can_list.size():
		var can := can_list[index]
		var y := can_y(can, tick)
		var can_x := FuelLaneTuning.lane_x(can[CAN_LANE])
		if (
			absi(y - FuelLaneTuning.PLAYER_Y) < FuelLaneTuning.HALF_HEIGHT + FuelLaneTuning.CAN_HALF
			and absi(can_x - x) < FuelLaneTuning.HALF_WIDTH + FuelLaneTuning.CAN_HALF
		):
			fuel = mini(fuel + FuelLaneTuning.CAN_FUEL, FuelLaneTuning.FUEL_MAX)
			if can[BONUS] == 1:
				bonus_cans += 1
				events.append(Event.BONUS_CAN)
			else:
				cans += 1
				events.append(Event.CAN)
			can_list.remove_at(index)
		elif y - FuelLaneTuning.CAN_HALF > FuelLaneTuning.CAN_GONE_Y:
			can_list.remove_at(index)
		else:
			index += 1


func _plan() -> void:
	while (first_leg + stops.size()) * FuelLaneTuning.LEG < tick + FuelLaneTuning.PLAN_AHEAD:
		var last := stops[stops.size() - 1]
		var options := PackedInt32Array()
		for lane in range(last - 1, last + 2):
			if lane >= 0 and lane < FuelLaneTuning.LANES:
				options.append(lane)
		stops.append(options[_rng.randi_range(0, options.size() - 1)])


func _upkeep(level_now: int) -> void:
	var index := 0
	while index < cars.size():
		if car_position(cars[index], tick)[1] > FuelLaneTuning.CAR_GONE_Y:
			cars.remove_at(index)
		else:
			index += 1
	while first_leg < tick / FuelLaneTuning.LEG:
		stops.remove_at(0)
		first_leg += 1
	_plan()
	if tick == next_car:
		_make_car(level_now)
		next_car = tick + FuelLaneTuning.interval(level_now)
	if tick == next_can:
		_make_can(level_now, false)
		next_can = tick + FuelLaneTuning.can_every(level_now)
	if tick % FuelLaneTuning.BONUS_EVERY == FuelLaneTuning.BONUS_EVERY / 2:
		_make_can(level_now, true)


func _make_car(level_now: int) -> void:
	var closing := FuelLaneTuning.closing(level_now)
	var kinds := FuelLaneTuning.kinds(level_now)
	var kind := _rng.randi_range(0, kinds + FuelLaneTuning.extra(level_now) - 1)
	if kind >= kinds:
		kind = 1 + (kind - kinds) % (kinds - 1)
	var choices := permitted_choices(kind, closing)
	if choices.is_empty():
		kind = Kind.CRUISER
		choices = permitted_choices(kind, closing)
	var chosen := choices[_rng.randi_range(0, choices.size() - 1)]
	cars.append(PackedInt32Array([kind, tick, closing, chosen[0], chosen[1]]))


func _make_can(level_now: int, bonus: bool) -> void:
	var closing := FuelLaneTuning.closing(level_now)
	var arrive := tick + _moves_to(FuelLaneTuning.PLAYER_Y, closing)
	var guide := guide_x(arrive)
	var lane := 0
	if bonus:
		var far := PackedInt32Array()
		for candidate in FuelLaneTuning.LANES:
			if absi(FuelLaneTuning.lane_x(candidate) - guide) >= FuelLaneTuning.LANE_WIDTH:
				far.append(candidate)
		lane = far[_rng.randi_range(0, far.size() - 1)]
	else:
		for candidate in FuelLaneTuning.LANES:
			var distance_now := absi(FuelLaneTuning.lane_x(candidate) - guide)
			if distance_now < absi(FuelLaneTuning.lane_x(lane) - guide):
				lane = candidate
	can_list.append(PackedInt32Array([tick, closing, lane, 1 if bonus else 0]))
