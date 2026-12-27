class_name FuelLaneDriverPlayer
extends RefCounted
## The player of the driver and of FL-12 (docs/games/fuel-lane.md#driver): its target
## is always the guide's lane, and the lane of the guide's next stop from the first
## step of each of its moves.


## The side to press before the step that the snapshot is about to run: -1 left,
## 1 right, 0 none.
static func side(snapshot: Dictionary) -> int:
	var tick: int = snapshot["tick"]
	var leg := tick / FuelLaneTuning.LEG
	if tick % FuelLaneTuning.LEG >= FuelLaneTuning.LEG - FuelLaneTuning.MOVE:
		leg += 1
	var stops: PackedInt32Array = snapshot["stops"]
	var wanted := stops[leg - int(snapshot["first_leg"])]
	return signi(wanted - int(snapshot["target"]))
