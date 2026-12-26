class_name PixelRunnerTrack
extends Control
## Draws the corridor of Pixel Runner (docs/games/pixel-runner.md#presentation),
## between the last two steps. It ignores touches and clips its content.

const SUB := float(PixelRunnerTuning.SUB)
const FLOOR_Y := 640.0
const CEILING_Y := 320.0
const LINE := 4.0
const MARK := 8.0
const MARK_EVERY := 192
const RUNNER_X := 104.0
const RUNNER := 48.0
const CUT := 8.0
const NOTCH := 8.0
const NOTCH_TURN := 48
const OUTLINE := 8.0
const TOOTH_WIDTH := 48.0
const TOOTH_HEIGHT := 12.0
const DISC_DRAWN := 32.0
const DISC_PLUS := 16.0
const COLLECTED_PLUS := 40.0
const CROSS := 72.0
const SHORT_MARK_TICKS := 12
const LOST_MARK_TICKS := 30

var _rules: PixelRunnerRules
var _reduced := false
var _previous_distance := 0
var _previous_height := 0
var _fraction := 1.0
## [x, y, age] of the last collected disc, in u, or empty.
var _collected: Array[float] = []
var _lost_age := -1


func show_rules(rules: PixelRunnerRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	_previous_distance = rules.distance
	_previous_height = rules.height
	queue_redraw()


func keep_previous() -> void:
	_previous_distance = _rules.distance
	_previous_height = _rules.height


## A new mark replaces an earlier one of the same kind.
func add_events(events: PackedInt32Array, collected_at: PackedInt32Array) -> void:
	if events.has(PixelRunnerRules.Event.DISC) and not collected_at.is_empty():
		var half := PixelRunnerTuning.DISC_SIZE / 2.0 / SUB
		var x := collected_at[0] / SUB + half
		var y := FLOOR_Y - collected_at[1] / SUB - half
		_collected = [x, y, -1.0]
	if events.has(PixelRunnerRules.Event.LIFE_LOST):
		_lost_age = -1


## One tick of decoration; at the end the corridor stops.
func advance(reduced_motion: bool, stopped: bool) -> void:
	_reduced = reduced_motion
	if not _collected.is_empty():
		_collected[2] += 1.0
		if _collected[2] >= SHORT_MARK_TICKS:
			_collected = []
	if _rules.events.has(PixelRunnerRules.Event.LIFE_LOST) or _lost_age >= 0:
		_lost_age += 1
		if _lost_age >= LOST_MARK_TICKS and not _rules.is_over:
			_lost_age = -1
	if stopped:
		_previous_distance = _rules.distance
		_previous_height = _rules.height
		_fraction = 1.0
	queue_redraw()


func interpolate(fraction: float) -> void:
	_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


## Opacity of the collected mark: it fades with full motion, stays with reduced.
func collected_alpha() -> float:
	if _collected.is_empty():
		return 0.0
	if _reduced:
		return 1.0
	return 1.0 - maxf(_collected[2], 0.0) / SHORT_MARK_TICKS


## The quarter turn of the notch: right, bottom, left, top; still with reduced motion.
func notch_turn(distance: float) -> int:
	return 0 if _reduced else int(distance / SUB) / NOTCH_TURN % 4


## Floor marks move with the corridor and are not drawn with reduced motion.
func shows_floor_marks() -> bool:
	return not _reduced


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	if _rules == null:
		return
	var distance := lerpf(_previous_distance, _rules.distance, _fraction)
	var height := lerpf(_previous_height, _rules.height, _fraction) / SUB
	var line := _colour(&"line")
	draw_rect(Rect2(0, FLOOR_Y, size.x, LINE), line)
	draw_rect(Rect2(0, CEILING_Y - LINE, size.x, LINE), line)
	if shows_floor_marks():
		var every := MARK_EVERY * SUB
		var first := ceilf(distance / every) * every
		var mark := first
		while (mark - distance) / SUB < size.x + MARK:
			var x := (mark - distance) / SUB
			draw_rect(Rect2(x, FLOOR_Y + MARK, MARK, MARK), line)
			mark += every
	for item in _rules.objects():
		var left := (
			(PixelRunnerTuning.RUNNER_RIGHT + item[PixelRunnerRules.CONTACT] - distance) / SUB
		)
		if item[PixelRunnerRules.KIND] == PixelRunnerTuning.Kind.DISC:
			_disc(left, item[PixelRunnerRules.LOWEST] / SUB)
		else:
			_obstacle(item, left)
	var bottom := FLOOR_Y - height
	_runner(bottom, distance)
	if not _collected.is_empty():
		var alpha := collected_alpha()
		_plus(
			Vector2(_collected[0], _collected[1]),
			COLLECTED_PLUS,
			OUTLINE,
			Color(_colour(&"good"), alpha)
		)
	if _lost_age >= 0:
		var centre := Vector2(RUNNER_X + RUNNER / 2.0, bottom - RUNNER / 2.0)
		var half := CROSS / 2.0
		var danger := _colour(&"danger")
		draw_line(centre + Vector2(-half, -half), centre + Vector2(half, half), danger, OUTLINE)
		draw_line(centre + Vector2(-half, half), centre + Vector2(half, -half), danger, OUTLINE)


func _runner(bottom: float, distance: float) -> void:
	var rect := Rect2(RUNNER_X, bottom - RUNNER, RUNNER, RUNNER)
	draw_colored_polygon(_octagon(rect), _colour(&"cyan"))
	var inner := _octagon(rect.grow(-LINE / 2.0))
	inner.append(inner[0])
	draw_polyline(inner, _colour(&"text"), LINE)
	var turn := notch_turn(distance)
	var centre := rect.get_center()
	var reach := RUNNER / 2.0 - NOTCH - NOTCH / 2.0
	var offsets: Array[Vector2] = [
		Vector2(reach, 0), Vector2(0, reach), Vector2(-reach, 0), Vector2(0, -reach)
	]
	var notch := centre + offsets[turn]
	draw_rect(Rect2(notch - Vector2(NOTCH, NOTCH) / 2.0, Vector2(NOTCH, NOTCH)), _colour(&"ink"))


func _octagon(rect: Rect2) -> PackedVector2Array:
	var p := rect.position
	var e := rect.end
	return PackedVector2Array(
		[
			Vector2(p.x + CUT, p.y),
			Vector2(e.x - CUT, p.y),
			Vector2(e.x, p.y + CUT),
			Vector2(e.x, e.y - CUT),
			Vector2(e.x - CUT, e.y),
			Vector2(p.x + CUT, e.y),
			Vector2(p.x, e.y - CUT),
			Vector2(p.x, p.y + CUT),
		]
	)


## A box 4 u wider than the hit area on both sides, with n teeth.
func _obstacle(item: PackedInt32Array, left: float) -> void:
	var width := item[PixelRunnerRules.WIDTH] / SUB + 8.0
	var x := left - 4.0
	var teeth := roundi(width / TOOTH_WIDTH)
	var box: Rect2
	var tooth_base: float
	var tooth_tip: float
	if item[PixelRunnerRules.KIND] == PixelRunnerTuning.Kind.HANGING:
		var lowest := FLOOR_Y - 68.0
		box = Rect2(x, CEILING_Y, width, lowest - CEILING_Y)
		tooth_base = lowest
		tooth_tip = lowest + TOOTH_HEIGHT
	else:
		var top := 100.0 if item[PixelRunnerRules.KIND] == PixelRunnerTuning.Kind.TALL else 52.0
		box = Rect2(x, FLOOR_Y - top, width, top)
		tooth_base = FLOOR_Y - top
		tooth_tip = tooth_base - TOOTH_HEIGHT
	var danger := _colour(&"danger")
	draw_rect(box, _colour(&"surface"))
	draw_rect(box.grow(-OUTLINE / 2.0), danger, false, OUTLINE)
	for index in teeth:
		var a := x + index * TOOTH_WIDTH
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(a, tooth_base),
					Vector2(a + TOOTH_WIDTH, tooth_base),
					Vector2(a + TOOTH_WIDTH / 2.0, tooth_tip),
				]
			),
			danger
		)


func _disc(left: float, lowest: float) -> void:
	var half := PixelRunnerTuning.DISC_SIZE / 2.0 / SUB
	var centre := Vector2(left + half, FLOOR_Y - lowest - half)
	draw_circle(centre, DISC_DRAWN / 2.0, _colour(&"good"))
	_plus(centre, DISC_PLUS, 4.0, _colour(&"ink"))


func _plus(centre: Vector2, extent: float, arm: float, colour: Color) -> void:
	var half := extent / 2.0
	draw_rect(Rect2(centre - Vector2(half, arm / 2.0), Vector2(extent, arm)), colour)
	draw_rect(Rect2(centre - Vector2(arm / 2.0, half), Vector2(arm, extent)), colour)
