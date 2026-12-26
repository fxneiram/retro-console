extends GutTest
## TC-VIS-03: the levels of the screen effects (docs/design/visual-system.md#levels).

const SCENE := "res://shell/effect_layer.tscn"


func after_each() -> void:
	TestSupport.set_window_size(get_tree(), Vector2i(720, 1280))


func _layer(settings: Settings) -> EffectLayer:
	var layer: EffectLayer = (load(SCENE) as PackedScene).instantiate()
	layer.setup(settings)
	add_child_autofree(layer)
	return layer


func _parameter(layer: EffectLayer, parameter: StringName) -> Variant:
	var rect := layer.get_node(^"EffectRect") as ColorRect
	return (rect.material as ShaderMaterial).get_shader_parameter(parameter)


func test_levels_show_hide_and_set_their_values() -> void:
	var settings := Settings.new(FakeLocalStore.new(), Languages.ACTIVE)
	var layer := _layer(settings)
	assert_true(layer.visible, "Full is the default")
	assert_eq(layer.layer, 1)
	assert_almost_eq(float(_parameter(layer, &"line_factor")), 0.84, 0.0001)
	assert_almost_eq(_parameter(layer, &"lift"), Vector3(6, 8, 12) / 255.0, Vector3.ONE * 1e-6)
	settings.screen_effects = Settings.ScreenEffects.REDUCED
	assert_true(layer.visible)
	assert_almost_eq(float(_parameter(layer, &"line_factor")), 0.92, 0.0001)
	assert_almost_eq(_parameter(layer, &"lift"), Vector3(3, 4, 6) / 255.0, Vector3.ONE * 1e-6)
	settings.screen_effects = Settings.ScreenEffects.OFF
	assert_false(layer.visible, "Off draws nothing")
	settings.screen_effects = Settings.ScreenEffects.FULL
	assert_true(layer.visible)
	assert_almost_eq(float(_parameter(layer, &"line_factor")), 0.84, 0.0001)


func test_display_inputs_follow_the_window() -> void:
	var layer := _layer(Settings.new(FakeLocalStore.new(), Languages.ACTIVE))
	TestSupport.set_window_size(get_tree(), Vector2i(1080, 2400))
	await wait_process_frames(2)
	assert_eq(_parameter(layer, &"display_u"), Vector2(720, 1600))
	assert_eq(_parameter(layer, &"period_px"), 6)
	assert_eq(_parameter(layer, &"dark_px"), 2)


func test_effect_rect_covers_the_display_and_ignores_touches() -> void:
	var layer := _layer(Settings.new(FakeLocalStore.new(), Languages.ACTIVE))
	var rect := layer.get_node(^"EffectRect") as ColorRect
	await wait_process_frames(1)
	assert_eq(rect.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(rect.color.a, 0.0, "a faulty shader draws nothing visible")
	assert_eq(rect.get_global_rect(), Rect2(Vector2.ZERO, rect.get_viewport_rect().size))
