extends GutHookScript
## Fails a run in which a test script did not load or a test is pending.
## GUT skips a script that does not load without failing the run.

const TEST_ROOT := "res://tests"


func run() -> void:
	var prefix := OS.get_environment("TEST_PREFIX")
	if prefix.is_empty():
		prefix = "test_"
	var expected := _count_scripts(TEST_ROOT, prefix)
	var ran: int = gut.get_test_collector().get_ran_script_count()
	var pending: int = gut.get_pending_count()
	if ran < expected:
		gut.logger.error("Only %d of %d test scripts ran." % [ran, expected])
		set_exit_code(1)
	if pending > 0:
		gut.logger.error("%d tests are pending." % pending)
		set_exit_code(1)


func _count_scripts(path: String, prefix: String) -> int:
	var count := 0
	for file in DirAccess.get_files_at(path):
		if file.begins_with(prefix) and file.ends_with(".gd"):
			count += 1
	for sub in DirAccess.get_directories_at(path):
		count += _count_scripts(path.path_join(sub), prefix)
	return count
