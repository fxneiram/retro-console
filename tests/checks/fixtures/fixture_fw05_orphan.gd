extends GutTest
## FW-05: a lost node makes assert_no_new_orphans fail.

var _lost: Node


func test_lost_node() -> void:
	_lost = Node.new()
	assert_no_new_orphans()


func after_all() -> void:
	_lost.free()
