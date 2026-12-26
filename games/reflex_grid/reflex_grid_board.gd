class_name ReflexGridBoard
extends Control
## Draws the cells, items and marks of Reflex Grid (docs/games/reflex-grid.md#presentation).
## It ignores touches and redraws only when the picture changes.

const CELL := Vector2(ReflexGridTuning.CELL_WIDTH, ReflexGridTuning.CELL_HEIGHT)
const DOT := 8.0
const TARGET_MAX := 120
const TARGET_SHRINK := 8
const TARGET_STEPS := 8
const DECOY_SIZE := 120.0
const LINE := 8.0
const HIT_SIZE := 64.0
const EMPTY_SIZE := 40.0
const LOST_SIZE := 104.0
const SHORT_MARK_TICKS := 12
const LOST_MARK_TICKS := 30

var _rules: ReflexGridRules
var _reduced := false
## Per cell: [kind, age in ticks] of its mark, or absent.
var _marks: Dictionary[int, PackedInt32Array] = {}
var _picture: Array = []


func show_rules(rules: ReflexGridRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	queue_redraw()


## A new mark replaces an earlier one in its cell, which also prolongs a repeated
## empty tap. The age starts at -1, because advance follows in the same tick.
func add_marks(events: PackedInt32Array) -> void:
	for event in events:
		var kind := event / ReflexGridRules.MARK_BASE
		_marks[event % ReflexGridRules.MARK_BASE] = PackedInt32Array([kind, -1])


## One tick of decoration: marks age, and Board redraws if the picture changed.
func advance(reduced_motion: bool) -> void:
	_reduced = reduced_motion
	for cell: int in _marks.keys():
		var mark := _marks[cell]
		mark[1] += 1
		var limit := (
			LOST_MARK_TICKS if mark[0] == ReflexGridRules.Mark.LIFE_LOST else SHORT_MARK_TICKS
		)
		if mark[1] >= limit:
			_marks.erase(cell)
		else:
			_marks[cell] = mark
	var picture := _current_picture()
	if picture != _picture:
		_picture = picture
		queue_redraw()


## The size of a target of [param age] ticks with [param lifetime], in units.
static func target_side(age: int, lifetime: int) -> int:
	return TARGET_MAX - TARGET_SHRINK * (TARGET_STEPS * age / lifetime)


## What is drawn, as values: items with their sizes, and marks with their opacity.
func _current_picture() -> Array:
	var picture: Array = []
	if _rules == null:
		return picture
	for item in _rules.items:
		var age := _rules.tick - item[ReflexGridRules.BORN]
		picture.append(
			[
				item[ReflexGridRules.CELL],
				item[ReflexGridRules.KIND],
				target_side(age, item[ReflexGridRules.LIFETIME])
			]
		)
	for cell: int in _marks:
		picture.append([cell, -1, _marks[cell][0], _mark_alpha(_marks[cell])])
	return picture


func _mark_alpha(mark: PackedInt32Array) -> float:
	if mark[0] == ReflexGridRules.Mark.LIFE_LOST or _reduced:
		return 1.0
	return 1.0 - float(maxi(mark[1], 0)) / SHORT_MARK_TICKS


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	if _rules == null:
		return
	var occupied: Dictionary[int, bool] = {}
	for item in _rules.items:
		occupied[item[ReflexGridRules.CELL]] = true
	for cell in ReflexGridTuning.CELLS:
		if not occupied.has(cell):
			_square(_centre(cell), DOT, _colour(&"line"))
	for item in _rules.items:
		var centre := _centre(item[ReflexGridRules.CELL])
		if item[ReflexGridRules.KIND] == ReflexGridRules.Kind.TARGET:
			var age := _rules.tick - item[ReflexGridRules.BORN]
			var side := float(target_side(age, item[ReflexGridRules.LIFETIME]))
			_square(centre, side, _colour(&"amber"))
			_square(centre, side / 3.0, _colour(&"ink"))
		else:
			_triangle(centre, _colour(&"danger"))
	for cell: int in _marks:
		var mark := _marks[cell]
		var centre := _centre(cell)
		var alpha := _mark_alpha(mark)
		match mark[0]:
			ReflexGridRules.Mark.HIT:
				_plus(centre, HIT_SIZE, Color(_colour(&"good"), alpha))
			ReflexGridRules.Mark.EMPTY_TAP:
				_cross(centre, EMPTY_SIZE, Color(_colour(&"line"), alpha))
			ReflexGridRules.Mark.LIFE_LOST:
				_cross(centre, LOST_SIZE, _colour(&"danger"))


func _centre(cell: int) -> Vector2:
	var column := cell % ReflexGridTuning.COLUMNS
	var row := cell / ReflexGridTuning.COLUMNS
	return Vector2(column + 0.5, row + 0.5) * CELL


func _square(centre: Vector2, side: float, colour: Color) -> void:
	draw_rect(Rect2(centre - Vector2(side, side) / 2.0, Vector2(side, side)), colour)


## Outline of a triangle pointing up, DECOY_SIZE wide and high, line of LINE.
func _triangle(centre: Vector2, colour: Color) -> void:
	var half := DECOY_SIZE / 2.0
	var points := PackedVector2Array(
		[
			centre + Vector2(0, -half),
			centre + Vector2(half, half),
			centre + Vector2(-half, half),
			centre + Vector2(0, -half),
		]
	)
	draw_polyline(points, colour, LINE, false)


func _plus(centre: Vector2, extent: float, colour: Color) -> void:
	var half := extent / 2.0
	draw_rect(Rect2(centre - Vector2(half, LINE / 2.0), Vector2(extent, LINE)), colour)
	draw_rect(Rect2(centre - Vector2(LINE / 2.0, half), Vector2(LINE, extent)), colour)


func _cross(centre: Vector2, extent: float, colour: Color) -> void:
	var half := extent / 2.0
	draw_line(centre + Vector2(-half, -half), centre + Vector2(half, half), colour, LINE)
	draw_line(centre + Vector2(-half, half), centre + Vector2(half, -half), colour, LINE)
