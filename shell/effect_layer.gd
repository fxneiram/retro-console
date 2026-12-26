class_name EffectLayer
extends CanvasLayer
## Draws the screen effects over everything (docs/architecture/scene-architecture.md#effectlayer,
## docs/design/visual-system.md#screen-effects, ADR-0013). It sets its visibility and
## the shader inputs, nothing else.

## Inputs of the Full and Reduced levels; the others are equal in both.
const LINE_FACTOR := {Settings.ScreenEffects.FULL: 0.84, Settings.ScreenEffects.REDUCED: 0.92}
const LIFT := {
	Settings.ScreenEffects.FULL: Vector3(6.0, 8.0, 12.0) / 255.0,
	Settings.ScreenEffects.REDUCED: Vector3(3.0, 4.0, 6.0) / 255.0,
}

var _settings: Settings

@onready var _rect: ColorRect = $EffectRect


## The scanline period and dark rows in whole pixels, for a window width in
## pixels and the visible width in units. Returns Vector2i(period_px, dark_px).
static func scanline_pixels(window_width_px: int, visible_width_u: float) -> Vector2i:
	var px_per_u := window_width_px / visible_width_u
	var period := maxi(3, roundi(4.0 * px_per_u))
	return Vector2i(period, maxi(1, period / 3))


func setup(settings: Settings) -> void:
	_settings = settings


func _ready() -> void:
	assert(_settings != null, "EffectLayer needs setup() before add_child")
	_settings.changed.connect(_on_settings_changed)
	get_tree().root.size_changed.connect(_apply)
	_apply()


func _on_settings_changed(field: StringName) -> void:
	if field == &"screen_effects":
		_apply()


func _apply() -> void:
	var level := _settings.screen_effects
	visible = level != Settings.ScreenEffects.OFF
	if not visible:
		return
	var material := _rect.material as ShaderMaterial
	var display_u := _rect.get_viewport_rect().size
	var lines := scanline_pixels(get_tree().root.size.x, display_u.x)
	material.set_shader_parameter(&"line_factor", LINE_FACTOR[level])
	material.set_shader_parameter(&"lift", LIFT[level])
	material.set_shader_parameter(&"display_u", display_u)
	material.set_shader_parameter(&"period_px", lines.x)
	material.set_shader_parameter(&"dark_px", lines.y)
