extends GutTest
## Source checks of the start-up (docs/testing/test-cases.md#source-checks):
## TC-CHK-03, TC-CHK-05 and TC-CHK-17.

const OWN_FOLDERS: Array[String] = [
	"res://app",
	"res://contract",
	"res://games",
	"res://services",
	"res://session",
	"res://shell",
	"res://ui"
]


func _files(directory: String, extension: String) -> Array[String]:
	var result: Array[String] = []
	for file_name in DirAccess.get_files_at(directory):
		if file_name.get_extension() == extension:
			result.append(directory.path_join(file_name))
	for sub in DirAccess.get_directories_at(directory):
		result.append_array(_files(directory.path_join(sub), extension))
	return result


func _project_scripts() -> Array[String]:
	var result: Array[String] = []
	for folder in OWN_FOLDERS:
		result.append_array(_files(folder, "gd"))
	return result


# TC-CHK-03, the start-up values.
func test_project_settings_of_the_start() -> void:
	var text := FileAccess.get_file_as_string("res://project.godot")
	assert_false(text.contains("[autoload]"), "no Autoload (ADR-0003)")
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://app/app.tscn")
	assert_false(ProjectSettings.get_setting("application/config/quit_on_go_back"))
	assert_false(ProjectSettings.get_setting("display/window/energy_saving/keep_screen_on", true))


# TC-CHK-05
func test_app_services_names_and_the_test_property() -> void:
	var allowed := ["res://app/app.gd", "res://shell/shell.gd", "res://session/game_session.gd"]
	var setter := RegEx.create_from_string("\\.services\\s*=[^=]")
	for path in _project_scripts():
		var text := FileAccess.get_file_as_string(path)
		if path != "res://services/app_services.gd" and text.contains("AppServices"):
			assert_has(allowed, path, "%s names AppServices" % path)
		if path != "res://app/app.gd":
			assert_null(setter.search(text), "%s sets App.services" % path)


# TC-CHK-17
func test_every_script_loads() -> void:
	var scripts := _project_scripts()
	assert_gt(scripts.size(), 40)
	for path in scripts:
		var script := load(path) as Script
		assert_not_null(script, path)
		if script != null:
			assert_true(script.can_instantiate() or script.is_abstract(), path)
