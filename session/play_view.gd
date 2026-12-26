class_name PlayView
extends Control
## SC-05: HUD and playfield (docs/architecture/scene-architecture.md#playfield-placement).
## It places the playfield from docs/design/screens.md#playfield, and the countdown and
## the run-over card over it, and draws the 4 u edge of the playfield.

const PLAYFIELD_SIZE := Vector2(672.0, 960.0)
const HUD_HEIGHT := 112.0
## The gap below the HUD and the margin above the bottom of the safe area.
const PLAYFIELD_MARGIN := 16.0
const EDGE_WIDTH := 4.0

@onready var _playfield: Control = $Playfield
@onready var _over_playfield: Array[Control] = [$CountdownView, $RunOverView]


## The transform from playfield coordinates to the coordinates of a view of
## [param view_size]: centred between the HUD and the bottom, scaled down
## uniformly when space is short, never scaled up.
static func playfield_transform(view_size: Vector2) -> Transform2D:
	var space := Vector2(view_size.x, view_size.y - HUD_HEIGHT - 2.0 * PLAYFIELD_MARGIN)
	var factor := minf(1.0, minf(space.x / PLAYFIELD_SIZE.x, space.y / PLAYFIELD_SIZE.y))
	var placed := PLAYFIELD_SIZE * factor
	var origin := Vector2(
		(view_size.x - placed.x) / 2.0,
		HUD_HEIGHT + PLAYFIELD_MARGIN + (space.y - placed.y) / 2.0,
	)
	return Transform2D(0.0, Vector2(factor, factor), 0.0, origin)


func _ready() -> void:
	resized.connect(_place)
	_place()


## The rectangle of the playfield in the coordinates of this view.
func playfield_rect() -> Rect2:
	var to_view := playfield_transform(size)
	return Rect2(to_view.origin, PLAYFIELD_SIZE * to_view.get_scale())


func _place() -> void:
	var to_view := playfield_transform(size)
	_playfield.size = PLAYFIELD_SIZE
	_playfield.position = to_view.origin
	_playfield.scale = to_view.get_scale()
	var rect := playfield_rect()
	for view in _over_playfield:
		view.position = rect.position
		view.size = rect.size
	queue_redraw()


func _draw() -> void:
	var rect := playfield_rect().grow(EDGE_WIDTH / 2.0)
	draw_rect(rect, get_theme_color(&"line", &"Console"), false, EDGE_WIDTH)
