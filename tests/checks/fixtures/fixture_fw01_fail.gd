extends GutTest
## FW-01: run alone, the run ends with exit code 1 and a JUnit file.


func test_passes() -> void:
	assert_true(true)


func test_fails() -> void:
	assert_true(false, "fails on purpose")
