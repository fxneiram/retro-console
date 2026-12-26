extends GutHookScript
## Runs before every test run (docs/testing/strategy.md#running-the-tests).

const TEST_DIR := "user://tests"
const WINDOW_SIZE := Vector2i(720, 1280)


func run() -> void:
	gut.process_mode = Node.PROCESS_MODE_ALWAYS
	TestSupport.set_window_size(gut.get_tree(), WINDOW_SIZE)
	_recreate_dir(TEST_DIR)


func _recreate_dir(path: String) -> void:
	var absolute := ProjectSettings.globalize_path(path)
	if DirAccess.dir_exists_absolute(absolute):
		_remove_tree(absolute)
	DirAccess.make_dir_recursive_absolute(absolute)


func _remove_tree(absolute: String) -> void:
	for sub in DirAccess.get_directories_at(absolute):
		_remove_tree(absolute.path_join(sub))
	for file in DirAccess.get_files_at(absolute):
		DirAccess.remove_absolute(absolute.path_join(file))
	DirAccess.remove_absolute(absolute)
