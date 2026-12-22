extends GutHookScript
## Makes the command-line run exit non-zero when a test script couldn't be
## loaded. GUT only warns and skips such scripts (for example on a parse
## error), so without this a broken test file would still exit 0.


func run() -> void:
	var skipped: Array = gut.logger.get_warnings().filter(
		func(entry: String) -> bool: return entry.begins_with("Ignoring script ")
	)
	if not skipped.is_empty() or gut.get_test_count() == 0:
		gut.logger.error("Failing the run: a test script was skipped or no tests ran.")
		set_exit_code(1)
