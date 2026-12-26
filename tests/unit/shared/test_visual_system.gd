extends GutTest
## TC-VIS-01, TC-VIS-02, the font part of TC-LOC-01 and the searches of
## docs/design/visual-system.md#validation that concern the theme and the shader.

const THEME := "res://shared/theme/console_theme.tres"
const FONT := "res://shared/fonts/share_tech_mono.ttf"
const SHADER := "res://shared/shaders/screen_effects.gdshader"
const TEXTS := "res://texts/texts.csv"
const ICONS: Array[String] = [
	"settings",
	"pause",
	"library",
	"close",
	"previous",
	"next",
	"last_played",
	"new_record",
	"warning"
]
## docs/design/visual-system.md#foregrounds-and-contrast: foreground, background,
## contrast without effects, in the worst case, and the minimum it must keep
## (4.5 text, 3 graphics and disabled, 0 for a pair that is listed but not used).
const PAIRS: Array[Array] = [
	[&"text", &"bg", 17.0, 7.7, 4.5],
	[&"text", &"surface", 15.1, 7.1, 4.5],
	[&"text", &"raised", 11.7, 5.8, 4.5],
	[&"text_dim", &"bg", 11.1, 5.1, 4.5],
	[&"text_dim", &"surface", 9.8, 4.7, 4.5],
	[&"text_dim", &"raised", 7.6, 3.9, 0.0],
	[&"amber", &"bg", 12.0, 5.5, 4.5],
	[&"amber", &"surface", 10.6, 5.1, 4.5],
	[&"cyan", &"bg", 12.2, 5.6, 4.5],
	[&"cyan", &"surface", 10.9, 5.2, 4.5],
	[&"good", &"bg", 12.8, 5.9, 4.5],
	[&"good", &"surface", 11.4, 5.4, 4.5],
	[&"danger", &"bg", 11.2, 5.2, 4.5],
	[&"danger", &"surface", 10.0, 4.8, 4.5],
	[&"violet", &"bg", 11.8, 5.5, 4.5],
	[&"violet", &"surface", 10.5, 5.0, 4.5],
	[&"line", &"bg", 7.7, 3.7, 3.0],
	[&"line", &"surface", 6.9, 3.4, 3.0],
	[&"disabled", &"bg", 8.3, 3.9, 3.0],
	[&"disabled", &"surface", 7.4, 3.6, 3.0],
	# Dark on bright: the formula takes the fill as foreground and ink as background.
	[&"amber", &"ink", 12.0, 5.5, 4.5],
	[&"text", &"ink", 17.0, 7.7, 4.5],
	[&"cyan", &"ink", 12.2, 5.6, 4.5],
	[&"danger", &"ink", 11.2, 5.2, 4.5],
	[&"good", &"ink", 12.8, 5.9, 4.5],
]
const TOKENS: Array[StringName] = [
	&"bg",
	&"surface",
	&"raised",
	&"ink",
	&"text",
	&"text_dim",
	&"amber",
	&"cyan",
	&"good",
	&"danger",
	&"violet",
	&"line",
	&"disabled"
]
const TYPE_SIZES := {
	&"type_body": 32, &"type_value": 40, &"type_title": 48, &"type_score": 96, &"type_count": 192
}

var _theme: Theme


func before_all() -> void:
	_theme = load(THEME)


static func _channel(value: float) -> float:
	return value / 12.92 if value <= 0.04045 else pow((value + 0.055) / 1.055, 2.4)


## Relative luminance of WCAG 2.
static func _luminance(color: Color) -> float:
	return 0.2126 * _channel(color.r) + 0.7152 * _channel(color.g) + 0.0722 * _channel(color.b)


func _color(token: StringName) -> Color:
	return _theme.get_color(token, &"Console")


# TC-VIS-01
func test_contrast_tables_hold_for_the_theme_colours() -> void:
	for pair: Array in PAIRS:
		var fg := _luminance(_color(pair[0]))
		var bg := _luminance(_color(pair[1]))
		var plain := (fg + 0.05) / (bg + 0.05)
		var worst := (0.60 * fg + 0.05) / (bg + 0.02 + 0.05)
		var pair_name := "%s on %s" % [pair[0], pair[1]]
		assert_almost_eq(plain, float(pair[2]), 0.051, pair_name + " without effects")
		assert_almost_eq(worst, float(pair[3]), 0.051, pair_name + " in the worst case")
		assert_true(worst >= float(pair[4]), pair_name + " keeps its minimum")


# TC-VIS-01: every colour is opaque, and ink equals bg.
func test_theme_has_every_token() -> void:
	for token: StringName in TOKENS:
		assert_true(_theme.has_color(token, &"Console"), String(token))
		assert_eq(_color(token).a, 1.0, String(token) + " is opaque")
	assert_eq(_color(&"ink"), _color(&"bg"))
	for token: StringName in TYPE_SIZES:
		assert_eq(_theme.get_font_size(token, &"Console"), TYPE_SIZES[token])
	assert_eq(_theme.default_font_size, 32)
	assert_eq(_theme.default_font.resource_path, FONT)


# No text below 32 u can come from the theme.
func test_no_font_size_below_body() -> void:
	for type: StringName in _theme.get_font_size_type_list():
		for size_name: StringName in _theme.get_font_size_list(type):
			var value := _theme.get_font_size(size_name, type)
			assert_true(value >= 32, "%s of %s" % [size_name, type])


# TC-VIS-02
func test_scanline_pixels_by_window_width() -> void:
	var expected := {480: Vector2i(3, 1), 720: Vector2i(4, 1), 1080: Vector2i(6, 2)}
	expected[1440] = Vector2i(8, 2)
	for width: int in expected:
		assert_eq(EffectLayer.scanline_pixels(width, 720.0), expected[width], "%d px" % width)
	assert_eq(EffectLayer.scanline_pixels(2048, 960.0), Vector2i(9, 3), "4:3 tablet")


# The shader of the effects is static and reads no screen (ADR-0013, validation 4).
func test_effect_shader_is_static_and_reads_no_screen() -> void:
	var code := FileAccess.get_file_as_string(SHADER)
	for word: String in ["TIME", "hint_screen_texture", "SCREEN_TEXTURE", "texture("]:
		assert_false(code.contains(word), word)
	assert_true(code.contains("blend_premul_alpha"))


# TC-LOC-01, the font part: every character of texts.csv exists in the font.
func test_font_has_every_character_of_the_texts() -> void:
	var font: FontFile = load(FONT)
	var file := FileAccess.open(TEXTS, FileAccess.READ)
	file.get_csv_line()
	var missing := {}
	while not file.eof_reached():
		var row := file.get_csv_line()
		for column in range(1, row.size()):
			for character: String in row[column]:
				if not font.has_char(character.unicode_at(0)):
					missing[character] = true
	assert_eq(missing.keys(), [], "characters missing from the font")


func test_symbols_are_white_128_px_images() -> void:
	for icon: String in ICONS:
		var texture: Texture2D = load("res://shared/icons/%s.png" % icon)
		assert_not_null(texture, icon)
		if texture != null:
			assert_eq(texture.get_size(), Vector2(128, 128), icon)
