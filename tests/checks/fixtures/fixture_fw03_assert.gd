extends GutTest
## FW-03: an unexpected failed assert in tested code fails the run.


func test_unexpected_assert() -> void:
	_check(1)
	assert_true(true)


func _check(value: int) -> void:
	assert(value == 2, "fails on purpose")
