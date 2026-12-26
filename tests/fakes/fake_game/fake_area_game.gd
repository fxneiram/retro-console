extends FakeGame
## The fake game of TC-SES-13: when it starts, two overlapping Area2D meet, and it
## emits finished inside area_entered.


func start() -> void:
	super()
	var first := _area(Vector2(100, 100))
	first.area_entered.connect(_on_area_entered)
	add_child(first)
	add_child(_area(Vector2(110, 100)))


func _area(at: Vector2) -> Area2D:
	var area := Area2D.new()
	area.position = at
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 20.0
	shape.shape = circle
	area.add_child(shape)
	return area


func _on_area_entered(_other: Area2D) -> void:
	set_score(5)
	finish(5)
