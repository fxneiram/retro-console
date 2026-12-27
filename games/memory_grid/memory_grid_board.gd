class_name MemoryGridBoard
extends Control
## Draws the cards of Memory Grid (docs/games/memory-grid.md#presentation). It ignores
## touches and redraws only when the picture changes.

const OUTLINE := 4.0
const DOT := 16.0
const CORNER := 24.0
const PLUS := 24.0
const PLUS_ARM := 8.0
const MATCH_TICKS := 24
const MATCH_HOLD := 12
const SYMBOL_CELLS := 16

## symbols.png, set in the scene: a game loads nothing from code (CT-18, TC-CHK-06).
@export var symbols: Texture2D

var _rules: MemoryGridRules
var _reduced := false
## Card → age in ticks of its match look.
var _matches: Dictionary[int, int] = {}
var _picture: Array = []


func show_rules(rules: MemoryGridRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	queue_redraw()


func add_events(events: PackedInt32Array) -> void:
	for event in events:
		var kind := event / MemoryGridRules.EVENT_BASE
		if kind == MemoryGridRules.Event.MATCH:
			_matches[event % MemoryGridRules.EVENT_BASE] = -1
		elif kind == MemoryGridRules.Event.DEALT:
			_matches.clear()


## One tick of decoration: matches age, and Board redraws if the picture changed.
func advance(reduced_motion: bool) -> void:
	_reduced = reduced_motion
	for card: int in _matches.keys():
		_matches[card] += 1
		if _matches[card] >= MATCH_TICKS:
			_matches.erase(card)
	var picture := _current_picture()
	if picture != _picture:
		_picture = picture
		queue_redraw()


## 1 for the full match look, 0 for the found look.
func match_weight(card: int) -> float:
	if not _matches.has(card):
		return 0.0
	var age := maxi(_matches[card], 0)
	if _reduced or age < MATCH_HOLD:
		return 1.0
	return 1.0 - float(age - MATCH_HOLD) / (MATCH_TICKS - MATCH_HOLD)


func _current_picture() -> Array:
	if _rules == null:
		return []
	var weights: Array[float] = []
	for card: int in _matches:
		weights.append(match_weight(card))
	return [
		_rules.level,
		_rules.card_states.duplicate(),
		_rules.phase,
		_rules.first,
		_rules.second,
		_matches.keys(),
		weights,
	]


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	if _rules == null:
		return
	var shape := MemoryGridTuning.board(_rules.level)
	var side := float(shape[MemoryGridTuning.SIDE])
	var pitch := side + MemoryGridTuning.GAP
	var missed := (
		_rules.phase == MemoryGridRules.Phase.COMPARE
		or (_rules.phase == MemoryGridRules.Phase.OVER and _rules.second >= 0)
	)
	for card in _rules.cards.size():
		var column := card % shape[MemoryGridTuning.COLUMNS]
		var row := card / shape[MemoryGridTuning.COLUMNS]
		var origin := Vector2(
			shape[MemoryGridTuning.X0] + column * pitch, shape[MemoryGridTuning.Y0] + row * pitch
		)
		var rect := Rect2(origin, Vector2(side, side))
		var symbol := _rules.cards[card]
		match _rules.card_states[card]:
			MemoryGridRules.CardState.CLOSED:
				draw_rect(rect, _colour(&"raised"))
				draw_rect(rect.grow(-OUTLINE / 2.0), _colour(&"line"), false, OUTLINE)
				var centre := rect.get_center()
				draw_rect(
					Rect2(centre - Vector2(DOT, DOT) / 2.0, Vector2(DOT, DOT)), _colour(&"text_dim")
				)
			MemoryGridRules.CardState.OPEN:
				draw_rect(rect, _colour(&"surface"))
				draw_rect(rect.grow(-OUTLINE / 2.0), _colour(&"amber"), false, OUTLINE)
				_symbol(rect, symbol, shape, _colour(&"amber"))
				if missed and (card == _rules.first or card == _rules.second):
					_corners(rect, _colour(&"danger"))
			MemoryGridRules.CardState.FOUND:
				var weight := match_weight(card)
				if weight > 0.0:
					draw_rect(rect, Color(_colour(&"good"), weight))
					var plus_at := rect.position + Vector2(side - OUTLINE - PLUS, OUTLINE)
					_plus(plus_at, Color(_colour(&"ink"), weight))
				_symbol(rect, symbol, shape, _colour(&"line").lerp(_colour(&"ink"), weight))


func _symbol(rect: Rect2, symbol: int, shape: PackedInt32Array, colour: Color) -> void:
	var extent := float(shape[MemoryGridTuning.SYMBOL_CELL] * SYMBOL_CELLS)
	var target := Rect2(rect.get_center() - Vector2(extent, extent) / 2.0, Vector2(extent, extent))
	var source := Rect2(
		(symbol / 2) * SYMBOL_CELLS, (symbol % 2) * SYMBOL_CELLS, SYMBOL_CELLS, SYMBOL_CELLS
	)
	draw_texture_rect_region(symbols, target, source, colour)


## A right triangle with sides of CORNER in each corner.
func _corners(rect: Rect2, colour: Color) -> void:
	var a := rect.position
	var b := rect.position + Vector2(rect.size.x, 0)
	var c := rect.end
	var d := rect.position + Vector2(0, rect.size.y)
	var triangles: Array[PackedVector2Array] = [
		PackedVector2Array([a, a + Vector2(CORNER, 0), a + Vector2(0, CORNER)]),
		PackedVector2Array([b, b + Vector2(0, CORNER), b - Vector2(CORNER, 0)]),
		PackedVector2Array([c, c - Vector2(CORNER, 0), c - Vector2(0, CORNER)]),
		PackedVector2Array([d, d - Vector2(0, CORNER), d + Vector2(CORNER, 0)]),
	]
	for points in triangles:
		draw_colored_polygon(points, colour)


func _plus(at: Vector2, colour: Color) -> void:
	var middle := (PLUS - PLUS_ARM) / 2.0
	draw_rect(Rect2(at + Vector2(0, middle), Vector2(PLUS, PLUS_ARM)), colour)
	draw_rect(Rect2(at + Vector2(middle, 0), Vector2(PLUS_ARM, PLUS)), colour)
