class_name FuelLaneRoad
extends Control
## Draws the road, the cars and the cans of Fuel Lane
## (docs/games/fuel-lane.md#presentation), between the last two steps. It ignores
## touches and clips its content.

const SUB := float(FuelLaneTuning.SUB)
const EDGE := 8.0
const LEFT_EDGE := 92.0
const RIGHT_EDGE := 576.0
const DASH := Vector2(8, 48)
const DASH_EVERY := 96.0
const CAR := Vector2(56, 88)
const PLAYER_LINE := 4.0
const CAR_LINE := 8.0
const SCREEN := Vector2(40, 8)
const SIGNAL := 16.0
const LIGHT := 12.0
const CAN := 40.0
const PLUS := 20.0
const RING := 4.0
const RING_GAP := 6.0
const PLUS_LINE := 4.0
const CROSS := 72.0
const COLLECTED_TICKS := 12
const CRASH_TICKS := 30

var _rules: FuelLaneRules
var _reduced := false
var _previous_x := 0
var _previous_tick := 0
var _previous_distance := 0
var _fraction := 1.0
## Places of collected cans: x and y in units, and ticks left.
var _collected: Array[Vector3] = []
var _crash_ticks := 0


func show_rules(rules: FuelLaneRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	keep_previous()
	queue_redraw()


## Called before each step, so cans that the step collects can still be found.
func keep_previous() -> void:
	_previous_x = _rules.x
	_previous_tick = _rules.tick
	_previous_distance = _rules.distance


func advance(reduced_motion: bool, stopped: bool) -> void:
	_reduced = reduced_motion
	var events := _rules.events
	if events.has(FuelLaneRules.Event.CAN) or events.has(FuelLaneRules.Event.BONUS_CAN):
		var player := Vector2(_rules.x / SUB, FuelLaneTuning.PLAYER_Y / SUB)
		_collected.append(Vector3(player.x, player.y - CAR.y / 2.0, COLLECTED_TICKS))
	if events.has(FuelLaneRules.Event.CRASH):
		_crash_ticks = CRASH_TICKS
	elif _crash_ticks > 0:
		_crash_ticks -= 1
	var kept: Array[Vector3] = []
	for mark in _collected:
		if mark.z > 1.0:
			kept.append(Vector3(mark.x, mark.y, mark.z - 1.0))
	_collected = kept
	if stopped:
		keep_previous()
		_fraction = 1.0
	queue_redraw()


func interpolate(fraction: float) -> void:
	_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


## Lane marks move with the road and are not drawn with reduced motion.
func shows_lane_marks() -> bool:
	return not _reduced


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	if _rules == null:
		return
	var line := _colour(&"line")
	draw_rect(Rect2(LEFT_EDGE - EDGE / 2.0, 0, EDGE, size.y), line)
	draw_rect(Rect2(RIGHT_EDGE, 0, EDGE, size.y), line)
	if shows_lane_marks():
		var travelled := lerpf(_previous_distance, _rules.distance, _fraction) / SUB
		for lane in range(1, FuelLaneTuning.LANES):
			var x := (FuelLaneTuning.ROAD_LEFT + FuelLaneTuning.LANE_WIDTH * lane) / SUB
			var y := fmod(travelled, DASH_EVERY) - DASH_EVERY
			while y < size.y:
				draw_rect(Rect2(Vector2(x - DASH.x / 2.0, y), DASH), line)
				y += DASH_EVERY
	for can in _rules.can_list:
		var can_x := FuelLaneTuning.lane_x(can[FuelLaneRules.CAN_LANE]) / SUB
		var y := lerpf(
			FuelLaneRules.can_y(can, _previous_tick - 1),
			FuelLaneRules.can_y(can, _rules.tick - 1),
			_fraction
		)
		_can(Vector2(can_x, y / SUB), can[FuelLaneRules.BONUS] == 1)
	for car in _rules.cars:
		var before := FuelLaneRules.car_position(car, _previous_tick - 1)
		var after := FuelLaneRules.car_position(car, _rules.tick - 1)
		var at := Vector2(
			lerpf(before[0], after[0], _fraction), lerpf(before[1], after[1], _fraction)
		)
		_car(car, at / SUB)
	var player := Vector2(
		lerpf(_previous_x, _rules.x, _fraction) / SUB, FuelLaneTuning.PLAYER_Y / SUB
	)
	_player(player)
	for mark in _collected:
		var fade := 1.0 if _reduced else mark.z / COLLECTED_TICKS
		var colour := _colour(&"good")
		colour.a *= fade
		_plus(Vector2(mark.x, mark.y), CAN, colour)
	if _crash_ticks > 0:
		var half := CROSS / 2.0
		var danger := _colour(&"danger")
		draw_line(player + Vector2(-half, -half), player + Vector2(half, half), danger, CAR_LINE)
		draw_line(player + Vector2(-half, half), player + Vector2(half, -half), danger, CAR_LINE)


func _player(centre: Vector2) -> void:
	var box := Rect2(centre - CAR / 2.0, CAR)
	draw_rect(box, _colour(&"cyan"))
	draw_rect(box.grow(-PLAYER_LINE / 2.0), _colour(&"ink"), false, PLAYER_LINE)
	draw_rect(
		Rect2(centre + Vector2(-SCREEN.x / 2.0, -CAR.y / 2.0 + 12.0), SCREEN), _colour(&"ink")
	)


func _car(car: PackedInt32Array, centre: Vector2) -> void:
	var box := Rect2(centre - CAR / 2.0, CAR)
	draw_rect(box, _colour(&"surface"))
	draw_rect(box.grow(-CAR_LINE / 2.0), _colour(&"danger"), false, CAR_LINE)
	draw_rect(
		Rect2(centre + Vector2(-SCREEN.x / 2.0, CAR.y / 2.0 - 12.0 - SCREEN.y), SCREEN),
		_colour(&"danger")
	)
	var amber := _colour(&"amber")
	match car[FuelLaneRules.KIND]:
		FuelLaneRules.Kind.SWITCHER:
			var side := float(car[FuelLaneRules.SIDE])
			var tip := centre + Vector2(side * (CAR.x / 2.0 + SIGNAL), 0)
			var base := centre + Vector2(side * CAR.x / 2.0, 0)
			draw_colored_polygon(
				PackedVector2Array(
					[tip, base + Vector2(0, -SIGNAL / 2.0), base + Vector2(0, SIGNAL / 2.0)]
				),
				amber
			)
		FuelLaneRules.Kind.BRAKER:
			if centre.y * SUB >= FuelLaneTuning.BRAKE_LIGHTS_Y:
				var top := centre.y - CAR.y / 2.0 + CAR_LINE
				draw_rect(Rect2(centre.x - CAR.x / 2.0 + CAR_LINE, top, LIGHT, LIGHT), amber)
				draw_rect(
					Rect2(centre.x + CAR.x / 2.0 - CAR_LINE - LIGHT, top, LIGHT, LIGHT), amber
				)
		FuelLaneRules.Kind.WEAVER:
			for side: float in [-1.0, 1.0]:
				var tip := centre + Vector2(side * 14.0, -6.0)
				var back := centre + Vector2(side * 4.0, -6.0)
				draw_polyline(
					PackedVector2Array([back + Vector2(0, -8.0), tip, back + Vector2(0, 8.0)]),
					amber,
					PLUS_LINE
				)


func _can(centre: Vector2, bonus: bool) -> void:
	var good := _colour(&"good")
	draw_circle(centre, CAN / 2.0, good)
	_plus(centre, PLUS, _colour(&"ink"))
	if bonus:
		draw_arc(centre, CAN / 2.0 + RING_GAP + RING / 2.0, 0.0, TAU, 32, good, RING)


func _plus(centre: Vector2, length: float, colour: Color) -> void:
	var half := length / 2.0
	draw_line(centre + Vector2(-half, 0), centre + Vector2(half, 0), colour, PLUS_LINE)
	draw_line(centre + Vector2(0, -half), centre + Vector2(0, half), colour, PLUS_LINE)
