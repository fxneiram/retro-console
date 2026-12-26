extends GutTest
## TC-SES-17 and the validity of a result (docs/architecture/game-lifecycle.md,
## docs/architecture/contracts.md#values).

const S := GameSession.State


# TC-SES-17
func test_keeps_screen_on_only_while_playing_or_counting() -> void:
	for state: int in S.values():
		assert_eq(
			GameSession.keeps_screen_on(state),
			state == S.PLAYING or state == S.COUNTDOWN,
			"state %s" % S.keys()[state]
		)


func test_result_validity() -> void:
	var detail := ResultDetail.new(&"UI_BEST", "12")
	assert_true(GameSession.is_valid_result(GameResult.new(0)))
	assert_true(GameSession.is_valid_result(GameResult.new(GameResult.MAX_SCORE)))
	assert_true(GameSession.is_valid_result(GameResult.new(5, [detail, detail, detail])))
	assert_false(GameSession.is_valid_result(null))
	assert_false(GameSession.is_valid_result(GameResult.new(-1)))
	assert_false(GameSession.is_valid_result(GameResult.new(GameResult.MAX_SCORE + 1)))
	assert_false(GameSession.is_valid_result(GameResult.new(5, [detail, detail, detail, detail])))
	assert_false(GameSession.is_valid_result(GameResult.new(5, [null])))
	assert_false(GameSession.is_valid_result(GameResult.new(5, [ResultDetail.new(&"", "1")])))
	assert_false(GameSession.is_valid_result(GameResult.new(5, [ResultDetail.new(&"UI_BEST", "")])))
