class_name SeedSource
extends RefCounted
## One seed for each run (docs/games/common-rules.md#source-of-seeds). Its own
## generator, initialized with randomize(), so that seeds are unrelated.

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()


## 0 to 4,294,967,295.
func next_seed() -> int:
	return _rng.randi()
