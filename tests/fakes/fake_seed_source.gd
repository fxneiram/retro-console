class_name FakeSeedSource
extends SeedSource
## Returns a given list of seeds, then repeats the last one.

var seeds: Array[int] = []
var _next := 0


func _init(p_seeds: Array[int] = [3_406_721_198]) -> void:
	seeds = p_seeds


func next_seed() -> int:
	var value := seeds[mini(_next, seeds.size() - 1)]
	_next += 1
	return value
