class_name KiteGatesSky
extends Control
## Draws the sky, the gates and the kite of Kite Gates
## (docs/games/kite-gates.md#presentation), between the last two steps. It ignores
## touches and clips its content.

const SUB := float(KiteGatesTuning.SUB)
const TOP_Y := 96.0
const GROUND_Y := 864.0
const LINE := 4.0
const MARK := 8.0
const MARK_EVERY := 96.0
const KITE_X := 168.0
const KITE_WIDTH := 48.0
const KITE_HEIGHT := 56.0
const SPAR := 4.0
const TAIL := 8.0
const OUTLINE := 8.0
const BAND := 16.0
const CROSS := 72.0
const MAX_TILT := deg_to_rad(20.0)

var _rules: KiteGatesRules
var _reduced := false
var _previous_y := 0
var _previous_flight := 0
var _fraction := 1.0
var _crashed := false


func show_rules(rules: KiteGatesRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	keep_previous()
	queue_redraw()


func keep_previous() -> void:
	_previous_y = _rules.y
	_previous_flight = _rules.flight


func advance(reduced_motion: bool, stopped: bool) -> void:
	_reduced = reduced_motion
	_crashed = _rules.is_over
	if stopped:
		keep_previous()
		_fraction = 1.0
	queue_redraw()


func interpolate(fraction: float) -> void:
	_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


## The tilt of the kite in radians; none with reduced motion.
func tilt() -> float:
	if _reduced:
		return 0.0
	return clampf(float(_rules.speed) / KiteGatesTuning.MAX_FALL, -1.0, 1.0) * MAX_TILT


## Ground marks move with the gates and are not drawn with reduced motion.
func shows_ground_marks() -> bool:
	return not _reduced


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	if _rules == null:
		return
	var line := _colour(&"line")
	draw_rect(Rect2(0, TOP_Y - LINE, size.x, LINE), line)
	draw_rect(Rect2(0, GROUND_Y, size.x, LINE), line)
	var flight := lerpf(_previous_flight, _rules.flight, _fraction)
	if shows_ground_marks():
		var travelled := flight * KiteGatesTuning.gate_speed(0) / SUB
		var x := -fmod(travelled, MARK_EVERY)
		while x < size.x:
			draw_rect(Rect2(x, GROUND_Y + MARK, MARK, MARK), line)
			x += MARK_EVERY
	for gate in _rules.gates:
		var left := (
			(
				KiteGatesTuning.PLAYFIELD_WIDTH
				- gate[KiteGatesRules.SPEED] * (flight - gate[KiteGatesRules.MADE])
			)
			/ SUB
		)
		_gate(left, gate[KiteGatesRules.CENTRE] / SUB, gate[KiteGatesRules.GAP] / SUB)
	var centre := Vector2(KITE_X, lerpf(_previous_y, _rules.y, _fraction) / SUB)
	_kite(centre, flight)
	if _crashed:
		var half := CROSS / 2.0
		var danger := _colour(&"danger")
		draw_line(centre + Vector2(-half, -half), centre + Vector2(half, half), danger, OUTLINE)
		draw_line(centre + Vector2(-half, half), centre + Vector2(half, -half), danger, OUTLINE)


func _gate(left: float, centre: float, gap: float) -> void:
	var width := KiteGatesTuning.GATE_WIDTH / SUB
	var upper := Rect2(left, TOP_Y, width, centre - gap / 2.0 - TOP_Y)
	var lower := Rect2(left, centre + gap / 2.0, width, GROUND_Y - centre - gap / 2.0)
	for block: Rect2 in [upper, lower]:
		draw_rect(block, _colour(&"surface"))
		draw_rect(block.grow(-OUTLINE / 2.0), _colour(&"danger"), false, OUTLINE)
	draw_rect(Rect2(left, upper.end.y - BAND, width, BAND), _colour(&"amber"))
	draw_rect(Rect2(left, lower.position.y, width, BAND), _colour(&"amber"))


func _kite(centre: Vector2, flight: float) -> void:
	draw_set_transform(centre, tilt())
	var hw := KITE_WIDTH / 2.0
	var hh := KITE_HEIGHT / 2.0
	var body := PackedVector2Array(
		[Vector2(0, -hh), Vector2(hw, 0), Vector2(0, hh), Vector2(-hw, 0)]
	)
	draw_colored_polygon(body, _colour(&"cyan"))
	var ink := _colour(&"ink")
	draw_rect(Rect2(-SPAR / 2.0, -hh + 4.0, SPAR, KITE_HEIGHT - 8.0), ink)
	draw_rect(Rect2(-hw + 4.0, -SPAR / 2.0, KITE_WIDTH - 8.0, SPAR), ink)
	var swing := 0.0 if _reduced else sin(flight / 8.0) * 4.0
	for index in 3:
		var at := Vector2(-12.0 - index * 12.0 + swing * (index % 2), hh + 4.0 + index * 10.0)
		draw_rect(Rect2(at - Vector2(TAIL, TAIL) / 2.0, Vector2(TAIL, TAIL)), _colour(&"text"))
	draw_set_transform(Vector2.ZERO, 0.0)
