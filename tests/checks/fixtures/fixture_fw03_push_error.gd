extends GutTest
## FW-03: an unexpected push_error in tested code fails the run.


func test_unexpected_push_error() -> void:
	push_error("not expected")
	assert_true(true)
