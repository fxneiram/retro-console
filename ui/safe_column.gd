class_name SafeColumn
extends Control
## Places screens and dialogs inside the safe area and the 720 u content column
## (docs/architecture/scene-architecture.md#safecolumn, docs/design/screens.md#safe-area).
## It sets its own rectangle; the parent covers the whole display.

## Android delivers its insets late: a safe area of size zero is read again in
## the next frame, at most this many times.
const RETRY_FRAMES := 30
const COLUMN_WIDTH := 720.0

## Returns the safe area in window pixels. Replaced by tests.
var safe_area_reader: Callable = DisplayServer.get_display_safe_area

var _margins := Margins.new()
var _retries_left := 0
var _waiting := false


## The rectangle of the column, in units, for a visible area and margins in units.
static func column_rect(visible_u: Vector2, side_margins: Margins) -> Rect2:
	var side := maxf(0.0, (visible_u.x - COLUMN_WIDTH) / 2.0)
	var left := maxf(side, side_margins.left)
	var right := maxf(side, side_margins.right)
	return Rect2(
		left,
		side_margins.top,
		visible_u.x - left - right,
		visible_u.y - side_margins.top - side_margins.bottom,
	)


## The margins in units of a safe area in window pixels. A safe area of size
## zero, which Android gives before its insets exist, gives zero margins.
static func margins_from_safe_area(
	safe: Rect2i, window_px: Vector2i, visible_u: Vector2
) -> Margins:
	var result := Margins.new()
	if safe.size.x <= 0 or safe.size.y <= 0 or window_px.x <= 0:
		return result
	var units_per_px := visible_u.x / window_px.x
	result.left = maxf(0.0, safe.position.x) * units_per_px
	result.top = maxf(0.0, safe.position.y) * units_per_px
	result.right = maxf(0.0, window_px.x - safe.end.x) * units_per_px
	result.bottom = maxf(0.0, window_px.y - safe.end.y) * units_per_px
	return result


func _ready() -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	get_tree().root.size_changed.connect(refresh)
	refresh()


## Reads the safe area again and places the column. Called on size changes and
## when the app regains the foreground.
func refresh() -> void:
	_retries_left = RETRY_FRAMES
	_read()


## The margins in use, in units.
func margins() -> Margins:
	return _margins.copy()


func _read() -> void:
	var safe: Rect2i = safe_area_reader.call()
	var visible_u := get_viewport_rect().size
	_margins = margins_from_safe_area(safe, get_window().size, visible_u)
	var rect := column_rect(visible_u, _margins)
	position = rect.position
	size = rect.size
	var empty := safe.size.x <= 0 or safe.size.y <= 0
	if empty and _retries_left > 0 and not _waiting:
		_retries_left -= 1
		_waiting = true
		_read_next_frame.call_deferred()


## A one-shot connection rather than await: it disappears if the column is freed
## first, while a suspended function would resume into a freed instance.
func _read_next_frame() -> void:
	if is_inside_tree():
		get_tree().process_frame.connect(_on_next_frame, CONNECT_ONE_SHOT)
	else:
		_waiting = false


func _on_next_frame() -> void:
	_waiting = false
	if is_inside_tree():
		_read()


## Margins of the four sides, in units.
class Margins:
	extends RefCounted

	var left := 0.0
	var top := 0.0
	var right := 0.0
	var bottom := 0.0

	func _init(
		left_u: float = 0.0, top_u: float = 0.0, right_u: float = 0.0, bottom_u: float = 0.0
	) -> void:
		left = left_u
		top = top_u
		right = right_u
		bottom = bottom_u

	func copy() -> Margins:
		return Margins.new(left, top, right, bottom)
