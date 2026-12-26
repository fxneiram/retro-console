extends GutTest
## The value types of contract/ (docs/architecture/data-models.md).


func test_game_context_takes_fields_in_order() -> void:
	var context := GameContext.new(4_294_967_295, true)
	assert_eq(context.run_seed, 4_294_967_295)
	assert_true(context.reduced_motion)


func test_game_result_defaults_to_no_details() -> void:
	var result := GameResult.new(120)
	assert_eq(result.score, 120)
	assert_eq(result.details.size(), 0)
	assert_eq(GameResult.MAX_SCORE, 9_999_999)


func test_game_result_keeps_details() -> void:
	var details: Array[ResultDetail] = [ResultDetail.new(&"rg_best_streak", "12")]
	var result := GameResult.new(5, details)
	assert_eq(result.details[0].label_key, &"rg_best_streak")
	assert_eq(result.details[0].value, "12")


func test_game_error_cuts_long_messages() -> void:
	var error := GameError.new(&"load_failed", "x".repeat(250))
	assert_eq(error.code, &"load_failed")
	assert_eq(error.message.length(), GameError.MAX_MESSAGE_LENGTH)
	assert_eq(GameError.new(&"contract").message, "")


func test_game_definition_defaults() -> void:
	var definition := GameDefinition.new()
	assert_eq(definition.sound_cues.size(), 0)
	assert_eq(definition.scene_path, "")


func test_mini_game_base_methods_do_nothing() -> void:
	var game := _EmptyGame.new()
	game.on_pause()
	game.on_resume()
	assert_eq(game.debug_snapshot(), {})
	game.free()


class _EmptyGame:
	extends MiniGame

	func setup(_context: GameContext) -> void:
		pass

	func start() -> void:
		pass
