class_name GameContext
extends RefCounted
## The values a game receives for one run (docs/architecture/contracts.md#values).
## The game reads them and never writes them.

## Source of all randomness of the rules, 0 to 4,294,967,295.
var run_seed: int
## True when screen effects are "reduced" or "off". GameSession may change it only
## while the run is frozen.
var reduced_motion: bool


func _init(p_run_seed: int, p_reduced_motion: bool) -> void:
	run_seed = p_run_seed
	reduced_motion = p_reduced_motion
