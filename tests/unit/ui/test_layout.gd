extends GutTest
## TC-LAY-04 and TC-LAY-05 (docs/architecture/scene-architecture.md#safecolumn,
## docs/design/screens.md#playfield).

## The four sizes of docs/design/screens.md#validation, in units.
const SIZES: Array[Vector2] = [
	Vector2(720, 1120), Vector2(720, 1280), Vector2(720, 1680), Vector2(960, 1280)
]


# TC-LAY-04: the formula without margins, with margins, and the side space.
func test_column_rect_follows_the_formula() -> void:
	var none := SafeColumn.Margins.new()
	assert_eq(SafeColumn.column_rect(Vector2(720, 1120), none), Rect2(0, 0, 720, 1120))
	assert_eq(SafeColumn.column_rect(Vector2(720, 1680), none), Rect2(0, 0, 720, 1680))
	assert_eq(SafeColumn.column_rect(Vector2(960, 1280), none), Rect2(120, 0, 720, 1280))
	var margins := SafeColumn.Margins.new(30, 100, 10, 60)
	assert_eq(SafeColumn.column_rect(Vector2(720, 1280), margins), Rect2(30, 100, 680, 1120))
	assert_eq(
		SafeColumn.column_rect(Vector2(960, 1280), margins),
		Rect2(120, 100, 720, 1120),
		"side margins smaller than the side space are absorbed"
	)
	var wide := SafeColumn.Margins.new(150, 0, 0, 0)
	assert_eq(
		SafeColumn.column_rect(Vector2(960, 1280), wide),
		Rect2(150, 0, 690, 1280),
		"a larger margin narrows the column"
	)


# TC-LAY-04: margins from a safe area in pixels; a safe area of size zero.
func test_margins_from_safe_area() -> void:
	var margins := SafeColumn.margins_from_safe_area(
		Rect2i(0, 150, 1080, 2400 - 150 - 90), Vector2i(1080, 2400), Vector2(720, 1600)
	)
	assert_eq([margins.left, margins.top, margins.right, margins.bottom], [0.0, 100.0, 0.0, 60.0])
	var negative := SafeColumn.margins_from_safe_area(
		Rect2i(-10, -10, 1100, 2420), Vector2i(1080, 2400), Vector2(720, 1600)
	)
	assert_eq([negative.left, negative.top, negative.right, negative.bottom], [0.0, 0.0, 0.0, 0.0])
	for size: Vector2 in SIZES:
		var empty := SafeColumn.margins_from_safe_area(Rect2i(), Vector2i(1080, 2400), size)
		assert_eq([empty.left, empty.top, empty.right, empty.bottom], [0.0, 0.0, 0.0, 0.0])


# TC-LAY-05: at every size the playfield stays 672 × 960 u inside the game.
func test_playfield_is_the_same_at_every_size() -> void:
	for size: Vector2 in SIZES:
		var column := SafeColumn.column_rect(size, SafeColumn.Margins.new()).size
		var to_view := PlayView.playfield_transform(column)
		var to_game := to_view.affine_inverse()
		var corners: Array[Vector2] = [Vector2.ZERO, PlayView.PLAYFIELD_SIZE]
		for corner: Vector2 in corners:
			assert_almost_eq(to_game * (to_view * corner), corner, Vector2(0.001, 0.001))
		assert_eq(to_view.get_scale(), Vector2.ONE, "never scaled at %s" % size)
		var placed := Rect2(to_view.origin, PlayView.PLAYFIELD_SIZE)
		assert_true(Rect2(Vector2.ZERO, column).encloses(placed), "inside at %s" % size)
		assert_almost_eq(placed.get_center().x, column.x / 2.0, 0.001, "centred at %s" % size)
		assert_true(placed.position.y >= 112.0 + 16.0, "below the HUD and its gap")
		assert_true(placed.end.y <= column.y - 16.0, "above the bottom margin")


# TC-LAY-05: less space scales the playfield down uniformly; coordinates stay equal.
func test_playfield_scales_down_when_space_is_short() -> void:
	var to_view := PlayView.playfield_transform(Vector2(600, 1000))
	var factor := minf(600.0 / 672.0, (1000.0 - 144.0) / 960.0)
	assert_almost_eq(to_view.get_scale(), Vector2(factor, factor), Vector2(0.0001, 0.0001))
	var centre := PlayView.PLAYFIELD_SIZE / 2.0
	assert_almost_eq(to_view.affine_inverse() * (to_view * centre), centre, Vector2(0.001, 0.001))
