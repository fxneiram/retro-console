class_name DoubleSlideDriverPlayer
extends RefCounted
## The player of the driver (docs/games/double-slide.md#driver): the first direction of
## down, left, right, up that would change the board.

const ORDER: Array[int] = [
	GameTouch.Direction.DOWN,
	GameTouch.Direction.LEFT,
	GameTouch.Direction.RIGHT,
	GameTouch.Direction.UP,
]


## The direction to swipe, or -1 if none changes the board.
static func choice(rules: DoubleSlideRules) -> int:
	for direction in ORDER:
		if rules.can_move(direction):
			return direction
	return -1
