class_name PlayView
extends Control
## SC-05: HUD and playfield (docs/architecture/scene-architecture.md#playfield-placement).
## So far only the placement of the playfield, from docs/design/screens.md#playfield;
## the view itself comes with GameSession (#49).

const PLAYFIELD_SIZE := Vector2(672.0, 960.0)
const HUD_HEIGHT := 112.0
## The gap below the HUD and the margin above the bottom of the safe area.
const PLAYFIELD_MARGIN := 16.0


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
