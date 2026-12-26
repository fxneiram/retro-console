class_name NumberMergeBoard
extends Control
## Draws the cells, numbers and marks of Number Merge
## (docs/games/number-merge.md#presentation). It ignores touches and redraws only when
## the picture changes.

const SIDE := float(NumberMergeTuning.CELL_SIDE)
const PITCH := float(NumberMergeTuning.PITCH)
const ORIGIN := Vector2(NumberMergeTuning.X0, NumberMergeTuning.Y0)
const DOT := 8.0
const ANGLE := 16.0
const THIN := 4.0
const THICK := 8.0
const BAR := Vector2(40, 8)
const BIG_DIGIT := 72
const SMALL_DIGIT := 40
const MERGE_PLUS := 24.0
const MERGE_ARM := 8.0
const MERGE_INSET := 12.0
const SEVEN_PLUS := 64.0
const SEVEN_ARM := 16.0
const MERGE_TICKS := 12
const SEVEN_TICKS := 20

var _rules: NumberMergeRules
var _reduced := false
## Awake numbers at the last press, kept until the phase leaves PULL.
var _awake := PackedInt32Array()
## Cell → [kind, age] of a mark.
var _marks: Dictionary[int, PackedInt32Array] = {}
var _picture: Array = []


func show_rules(rules: NumberMergeRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	_awake = NumberMergeRules.awake_in(rules.cells)
	queue_redraw()


func add_events(events: PackedInt32Array) -> void:
	for event in events:
		_marks[event % NumberMergeRules.EVENT_BASE] = PackedInt32Array(
			[event / NumberMergeRules.EVENT_BASE, -1]
		)


## One tick of decoration: marks age, looks change at the end of a move, and Board
## redraws if the picture changed.
func advance(reduced_motion: bool) -> void:
	_reduced = reduced_motion
	for cell: int in _marks.keys():
		var mark := _marks[cell]
		mark[1] += 1
		var limit := SEVEN_TICKS if mark[0] == NumberMergeRules.Event.SEVEN else MERGE_TICKS
		if mark[1] >= limit:
			_marks.erase(cell)
		else:
			_marks[cell] = mark
	if _rules.phase != NumberMergeRules.Phase.PULL:
		_awake = NumberMergeRules.awake_in(_rules.cells)
	var picture := _current_picture()
	if picture != _picture:
		_picture = picture
		queue_redraw()


## Where a pulled number is drawn, as a share of its way to the target: 0 with reduced
## motion, else age / PULL_TICKS.
func pull_share() -> float:
	if _reduced or _rules.phase != NumberMergeRules.Phase.PULL:
		return 0.0
	return float(_rules.tick - _rules.since) / NumberMergeTuning.PULL_TICKS


## Opacity of the mark in [param cell].
func mark_alpha(cell: int) -> float:
	if not _marks.has(cell):
		return 0.0
	var mark := _marks[cell]
	if _reduced:
		return 1.0
	var limit := SEVEN_TICKS if mark[0] == NumberMergeRules.Event.SEVEN else MERGE_TICKS
	return 1.0 - float(maxi(mark[1], 0)) / limit


func _current_picture() -> Array:
	var alphas: Array[float] = []
	for cell: int in _marks:
		alphas.append(mark_alpha(cell))
	return [
		_rules.cells.duplicate(),
		_rules.arrivals.duplicate(),
		_awake.duplicate(),
		_rules.pulled.duplicate(),
		pull_share(),
		_marks.keys(),
		alphas,
	]


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _cell_rect(cell: int) -> Rect2:
	var at := ORIGIN + Vector2(cell % NumberMergeTuning.SIZE, cell / NumberMergeTuning.SIZE) * PITCH
	return Rect2(at, Vector2(SIDE, SIDE))


func _draw() -> void:
	if _rules == null:
		return
	var pulling := _rules.phase == NumberMergeRules.Phase.PULL
	for cell in NumberMergeTuning.CELLS:
		var rect := _cell_rect(cell)
		var value := _rules.cells[cell]
		if value == 0 or (pulling and _rules.pulled.has(cell) and not _reduced):
			if _rules.arrivals[cell] != 0:
				_arrival(rect, _rules.arrivals[cell])
			else:
				var centre := rect.get_center()
				draw_rect(
					Rect2(centre - Vector2(DOT, DOT) / 2.0, Vector2(DOT, DOT)), _colour(&"line")
				)
	if pulling and not _reduced:
		var to := _cell_rect(_rules.target).position
		for cell in _rules.pulled:
			var from := _cell_rect(cell).position
			var rect := Rect2(from.lerp(to, pull_share()), Vector2(SIDE, SIDE))
			_number(rect, _rules.cells[cell], _awake.has(cell))
	for cell in NumberMergeTuning.CELLS:
		var value := _rules.cells[cell]
		if value != 0 and not (pulling and _rules.pulled.has(cell) and not _reduced):
			_number(_cell_rect(cell), value, _awake.has(cell))
	for cell: int in _marks:
		var rect := _cell_rect(cell)
		var good := Color(_colour(&"good"), mark_alpha(cell))
		if _marks[cell][0] == NumberMergeRules.Event.SEVEN:
			_plus(rect.get_center(), SEVEN_PLUS, SEVEN_ARM, good)
		else:
			var centre := (
				rect.position
				+ Vector2(SIDE - MERGE_INSET - MERGE_PLUS / 2.0, MERGE_INSET + MERGE_PLUS / 2.0)
			)
			_plus(centre, MERGE_PLUS, MERGE_ARM, good)


func _number(rect: Rect2, value: int, awake: bool) -> void:
	draw_rect(rect, _colour(&"surface"))
	var edge := THICK if awake else THIN
	var colour := _colour(&"amber") if awake else _colour(&"line")
	draw_rect(rect.grow(-edge / 2.0), colour, false, edge)
	var digit := _colour(&"amber") if awake else _colour(&"text_dim")
	_digit(rect.get_center(), str(value), BIG_DIGIT, digit)
	if awake:
		var bar_at := Vector2(rect.get_center().x - BAR.x / 2.0, rect.end.y - THICK - 8.0 - BAR.y)
		draw_rect(Rect2(bar_at, BAR), colour)


func _arrival(rect: Rect2, value: int) -> void:
	_digit(rect.get_center(), str(value), SMALL_DIGIT, _colour(&"text_dim"))
	var line := _colour(&"line")
	var corners: Array[Vector2] = [
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y)
	]
	var directions: Array[Vector2] = [
		Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)
	]
	for index in 4:
		var corner := corners[index]
		var d := directions[index]
		draw_rect(
			Rect2(
				corner + Vector2(minf(d.x, 0) * ANGLE, minf(d.y, 0) * THIN), Vector2(ANGLE, THIN)
			),
			line
		)
		draw_rect(
			Rect2(
				corner + Vector2(minf(d.x, 0) * THIN, minf(d.y, 0) * ANGLE), Vector2(THIN, ANGLE)
			),
			line
		)


func _digit(centre: Vector2, text: String, font_size: int, colour: Color) -> void:
	var font := get_theme_default_font()
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var ascent := font.get_ascent(font_size)
	var descent := font.get_descent(font_size)
	var at := Vector2(centre.x - extent.x / 2.0, centre.y + (ascent - descent) / 2.0)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)


func _plus(centre: Vector2, extent: float, arm: float, colour: Color) -> void:
	var half := extent / 2.0
	draw_rect(Rect2(centre - Vector2(half, arm / 2.0), Vector2(extent, arm)), colour)
	draw_rect(Rect2(centre - Vector2(arm / 2.0, half), Vector2(arm, extent)), colour)
