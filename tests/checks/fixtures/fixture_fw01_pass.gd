extends GutTest
## FW-01: run alone, the run ends with exit code 0 and a JUnit file.


func test_passes() -> void:
	assert_true(true)
