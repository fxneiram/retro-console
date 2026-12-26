extends GutTest
## TC-CHK-15 (the export presets) and the removal lines of the export plugin
## (docs/android/configuration.md#validation, docs/android/permissions.md#removed).

const PRESETS_PATH := "res://export_presets.cfg"
const PERMISSIONS_DOC := "res://docs/android/permissions.md"
const PLUGIN_PATH := "res://addons/app_export/app_export_plugin.gd"
const AppExportPlugin := preload(PLUGIN_PATH)
const EXCLUDE_A := "tests/*, addons/gut/*, addons/app_export/*"
const INCLUDE_C := "shell/credits/*.txt"
const BG := Color("#0B0E1A")

## The table of docs/android/configuration.md#environments, one row per preset.
const ENVIRONMENTS := {
	"dev":
	{
		"id": "com.faxavi.retroconsole.dev",
		"name": "FRE Dev",
		"format": 0,
		"armeabi": false,
		"features": "",
		"exclude": EXCLUDE_A,
		"include": INCLUDE_C,
	},
	"device_tests":
	{
		"id": "com.faxavi.retroconsole.tests",
		"name": "FRE Tests",
		"format": 0,
		"armeabi": false,
		"features": "device_tests",
		"exclude": "addons/app_export/*",
		"include": INCLUDE_C + ", *.json",
	},
	"release_check":
	{
		"id": "com.faxavi.retroconsole",
		"name": "Faxavi Retro Experience",
		"format": 0,
		"armeabi": false,
		"features": "",
		"exclude": EXCLUDE_A,
		"include": INCLUDE_C,
	},
	"closed_test":
	{
		"id": "com.faxavi.retroconsole",
		"name": "Faxavi Retro Experience",
		"format": 1,
		"armeabi": true,
		"features": "",
		"exclude": EXCLUDE_A,
		"include": INCLUDE_C,
	},
	"store":
	{
		"id": "com.faxavi.retroconsole",
		"name": "Faxavi Retro Experience",
		"format": 1,
		"armeabi": true,
		"features": "live_ads",
		"exclude": EXCLUDE_A,
		"include": INCLUDE_C,
	},
}

## The table of docs/android/configuration.md#common-values, equal in every preset.
const COMMON := {
	"gradle_build/use_gradle_build": true,
	"gradle_build/min_sdk": "24",
	"gradle_build/target_sdk": "36",
	"gradle_build/compress_native_libraries": false,
	"architectures/arm64-v8a": true,
	"architectures/x86": false,
	"architectures/x86_64": false,
	"package/app_category": 2,
	"package/retain_data_on_uninstall": false,
	"package/show_as_launcher_app": false,
	"package/show_in_android_tv": false,
	"package/exclude_from_recents": false,
	"package/show_in_app_library": true,
	"user_data_backup/allow": false,
	"screen/immersive_mode": true,
	"screen/edge_to_edge": true,
	"screen/background_color": BG,
	"splash_screen/background_color": BG,
	"splash_screen/disable_godot_boot_splash": false,
	"screen/support_small": true,
	"screen/support_normal": true,
	"screen/support_large": true,
	"screen/support_xlarge": true,
	"launcher_icons/main_192x192": "res://shared/icons/app/launcher_192.png",
	"launcher_icons/adaptive_foreground_432x432":
	"res://shared/icons/app/launcher_foreground_432.png",
	"launcher_icons/adaptive_background_432x432":
	"res://shared/icons/app/launcher_background_432.png",
	"launcher_icons/adaptive_monochrome_432x432":
	"res://shared/icons/app/launcher_monochrome_432.png",
	"permissions/internet": true,
	"permissions/access_network_state": true,
	"version/name": "",
	"xr_features/xr_mode": 0,
	"shader_baker/enabled": false,
}

var _config: ConfigFile


func before_all() -> void:
	_config = ConfigFile.new()
	assert_eq(_config.load(PRESETS_PATH), OK, "export_presets.cfg is readable")


func _sections() -> Dictionary:
	var result := {}
	for section in _config.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options"):
			result[_config.get_value(section, "name", "")] = section
	return result


func test_the_five_presets_exist_for_android() -> void:
	var sections := _sections()
	assert_eq_deep(sections.keys(), ENVIRONMENTS.keys())
	for preset_name: String in sections:
		var section: String = sections[preset_name]
		assert_eq(_config.get_value(section, "platform"), "Android", preset_name)
		assert_eq(_config.get_value(section, "export_filter"), "all_resources", preset_name)


func test_the_values_of_each_environment() -> void:
	var sections := _sections()
	for preset_name: String in ENVIRONMENTS:
		if not sections.has(preset_name):
			continue
		var expected: Dictionary = ENVIRONMENTS[preset_name]
		var section: String = sections[preset_name]
		var options := section + ".options"
		assert_eq(_config.get_value(options, "package/unique_name"), expected.id, preset_name)
		assert_eq(_config.get_value(options, "package/name"), expected.name, preset_name)
		assert_eq(_config.get_value(options, "gradle_build/export_format"), expected.format)
		assert_eq(
			_config.get_value(options, "architectures/armeabi-v7a"), expected.armeabi, preset_name
		)
		assert_eq(_config.get_value(section, "custom_features"), expected.features, preset_name)
		assert_eq(_config.get_value(section, "exclude_filter"), expected.exclude, preset_name)
		assert_eq(_config.get_value(section, "include_filter"), expected.include, preset_name)


func test_the_common_values_in_every_preset() -> void:
	for section: String in _sections().values():
		var options := section + ".options"
		for key: String in COMMON:
			var value: Variant = _config.get_value(options, key)
			if COMMON[key] is Color and value is Color:
				assert_true((value as Color).is_equal_approx(BG), "%s %s" % [section, key])
			else:
				assert_eq(value, COMMON[key], "%s %s" % [section, key])


func test_live_ads_only_in_store() -> void:
	var sections := _sections()
	for preset_name: String in sections:
		var features := str(_config.get_value(sections[preset_name], "custom_features", ""))
		assert_eq(features.contains("live_ads"), preset_name == "store", preset_name)


func test_one_version_code_for_all() -> void:
	var codes := {}
	for section: String in _sections().values():
		codes[_config.get_value(section + ".options", "version/code")] = true
	assert_eq(codes.size(), 1, "the same version/code in every preset")
	var code: Variant = codes.keys()[0]
	assert_true(code is int and code >= 1, "version/code is a positive integer")


func test_no_password_or_key_path() -> void:
	for section: String in _config.get_sections():
		for key in _config.get_section_keys(section):
			var value := str(_config.get_value(section, key))
			if key.begins_with("keystore/"):
				assert_eq(value, "", "%s %s is empty" % [section, key])
			assert_false(value.contains(".keystore") or value.contains(".jks"), key)
			assert_false(key.contains("password") and value != "", key)


func test_the_launcher_files_exist() -> void:
	for key: String in COMMON:
		if key.begins_with("launcher_icons/"):
			assert_true(ResourceLoader.exists(COMMON[key]), COMMON[key])
	var splash: String = ProjectSettings.get_setting("application/boot_splash/image", "")
	assert_eq(splash, "res://shared/icons/app/boot_splash.png")
	assert_true(ResourceLoader.exists(splash), "the boot splash exists")
	assert_true(
		ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false),
		"the engine exports to Android only with ETC2 and ASTC"
	)


func test_the_export_plugin_removes_the_documented_permissions() -> void:
	var expected := _removed_in_document()
	assert_gt(expected.size(), 5, "permissions read from the document")
	# EditorExportPlugin can be instantiated only by the editor, so the static source of the
	# lines is read, and the method of the manifest is checked to return it unchanged.
	var lines: String = AppExportPlugin.removal_lines()
	var found: Array[String] = []
	var line := RegEx.create_from_string(
		'<uses-permission android:name="([\\w.]+)" tools:node="remove" />'
	)
	for result in line.search_all(lines):
		found.append(result.get_string(1))
	assert_eq_deep(found, expected)
	assert_eq(lines.count("<"), expected.size(), "nothing else is added")
	var source := FileAccess.get_file_as_string(PLUGIN_PATH)
	# The body of the method ends at the first empty line.
	var method := source.get_slice("func _get_android_manifest_element_contents(", 1)
	var body := method.get_slice("\n\n", 0).get_slice("-> String:", 1).strip_edges()
	assert_eq(body, "return removal_lines()", "the same lines in debug and release")
	assert_true(source.contains("return platform is EditorExportPlatformAndroid"), "Android only")


func _removed_in_document() -> Array[String]:
	var text := FileAccess.get_file_as_string(PERMISSIONS_DOC)
	var section := text.get_slice("## Removed", 1).get_slice("\n## ", 0)
	var result: Array[String] = []
	var token := RegEx.create_from_string("`([A-Za-z_][\\w.]*)`")
	for row in section.split("\n"):
		if not row.begins_with("| `"):
			continue
		var first_cell := row.get_slice("|", 1)
		for found in token.search_all(first_cell):
			var permission := found.get_string(1)
			if not permission.contains("."):
				permission = "android.permission." + permission
			result.append(permission)
	return result
