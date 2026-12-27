class_name DoubleSlideBoard
extends Control
## Draws the board and the tiles of Double Slide
## (docs/games/double-slide.md#presentation), with the last swipe shown over
## SLIDE_TICKS and the new tile growing after it. It ignores touches and clips.

const FRAME := Rect2(8, 152, 656, 656)
const FRAME_LINE := 4.0
const CELL := 144.0
const GAP := 16.0
const CELL_LINE := 2.0
const TILE_LINE := 8.0
const GROW := 1.1
const START_SCALE := 0.5
const MERGE_TICKS := 2
## Outline or fill of the levels 1 to 6, repeated above.
const LEVEL_TOKENS: Array[StringName] = [&"line", &"cyan", &"good", &"amber", &"violet", &"danger"]

var _rules: DoubleSlideRules
var _reduced := false
## Ticks since the last swipe that changed the board.
var _age := 2 * DoubleSlideTuning.SLIDE_TICKS
var _fraction := 1.0


func show_rules(rules: DoubleSlideRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	queue_redraw()


func advance(reduced_motion: bool, swiped: bool) -> void:
	_reduced = reduced_motion
	if swiped:
		_age = 0
	else:
		_age = mini(_age + 1, 2 * DoubleSlideTuning.SLIDE_TICKS)
	_fraction = 0.0
	queue_redraw()


func interpolate(fraction: float) -> void:
	_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


## True while the last swipe is still being shown; never with reduced motion.
func is_animating() -> bool:
	return not _reduced and _age < 2 * DoubleSlideTuning.SLIDE_TICKS


## The top left corner of [param cell].
static func cell_corner(cell: int) -> Vector2:
	var column := cell % DoubleSlideTuning.SIZE
	var row := cell / DoubleSlideTuning.SIZE
	return FRAME.position + Vector2(GAP + column * (CELL + GAP), GAP + row * (CELL + GAP))


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	if _rules == null:
		return
	var line := _colour(&"line")
	draw_rect(FRAME.grow(-FRAME_LINE / 2.0), line, false, FRAME_LINE)
	for cell in DoubleSlideTuning.CELLS:
		var box := Rect2(cell_corner(cell), Vector2(CELL, CELL))
		draw_rect(box.grow(-CELL_LINE / 2.0), line, false, CELL_LINE)
	var moment := float(_age) + _fraction
	var slide_ticks := float(DoubleSlideTuning.SLIDE_TICKS)
	if is_animating() and moment < slide_ticks and not _rules.paths.is_empty():
		_draw_slide(moment / slide_ticks)
		return
	for cell in DoubleSlideTuning.CELLS:
		var level := _rules.cells[cell]
		if level == 0:
			continue
		var scale_now := 1.0
		if is_animating() and cell == _rules.new_cell:
			var grown := clampf((moment - slide_ticks) / slide_ticks, 0.0, 1.0)
			scale_now = lerpf(START_SCALE, 1.0, grown)
		_tile(cell_corner(cell) + Vector2(CELL, CELL) / 2.0, level, scale_now)


func _draw_slide(share: float) -> void:
	var eased := 1.0 - (1.0 - share) * (1.0 - share)
	var late := (
		share * DoubleSlideTuning.SLIDE_TICKS >= (DoubleSlideTuning.SLIDE_TICKS - MERGE_TICKS)
	)
	var paths := _rules.paths
	var drawn := {}
	for index in range(0, paths.size(), 3):
		var from := paths[index]
		var to := paths[index + 1]
		var merged := paths[index + 2] == 1
		var centre_to := cell_corner(to) + Vector2(CELL, CELL) / 2.0
		if merged and late:
			if not drawn.has(to):
				drawn[to] = true
				_tile(centre_to, _rules.before[from] + 1, GROW)
			continue
		var centre_from := cell_corner(from) + Vector2(CELL, CELL) / 2.0
		_tile(centre_from.lerp(centre_to, eased), _rules.before[from], 1.0)


func _tile(centre: Vector2, level: int, scale_now: float) -> void:
	var token: StringName = LEVEL_TOKENS[(level - 1) % LEVEL_TOKENS.size()]
	var colour := _colour(token)
	var size_now := CELL * scale_now
	var box := Rect2(centre - Vector2(size_now, size_now) / 2.0, Vector2(size_now, size_now))
	var filled := level > LEVEL_TOKENS.size()
	if filled:
		draw_rect(box, colour)
	else:
		draw_rect(box, _colour(&"surface"))
		draw_rect(box.grow(-TILE_LINE / 2.0), colour, false, TILE_LINE)
	var text := str(DoubleSlideTuning.value(level))
	var font_size := 64
	if text.length() == 3:
		font_size = 52
	elif text.length() == 4:
		font_size = 40
	elif text.length() > 4:
		font_size = 32
	font_size = int(round(font_size * scale_now))
	_digit(centre, text, font_size, _colour(&"ink" if filled else &"text"))


func _digit(centre: Vector2, text: String, font_size: int, colour: Color) -> void:
	var font := get_theme_default_font()
	var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var ascent := font.get_ascent(font_size)
	var descent := font.get_descent(font_size)
	var at := Vector2(centre.x - extent.x / 2.0, centre.y + (ascent - descent) / 2.0)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, colour)
