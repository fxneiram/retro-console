extends GutTest
## FW-03: an unexpected script or engine error in tested code fails the run.


func test_unexpected_engine_error() -> void:
	var node := Node.new()
	add_child_autofree(node)
	node.get_node("missing")
	assert_true(true)
