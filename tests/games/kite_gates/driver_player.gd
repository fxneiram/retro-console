class_name KiteGatesDriverPlayer
extends RefCounted
## The careful player of the driver and of KG-10 (docs/games/kite-gates.md#driver).

const AIM := 24 * KiteGatesTuning.SUB


## True if the player presses now: lower than 24 u below the centre of the first gate
## not yet passed (480 u without one) and not rising, while the score is below the
## limit; a negative limit means none.
static func wants_press(snapshot: Dictionary, score_limit: int) -> bool:
	if snapshot["phase"] != KiteGatesRules.Phase.FLYING:
		return false
	if score_limit >= 0 and snapshot["score"] >= score_limit:
		return false
	var target := KiteGatesTuning.FIRST_CENTRE
	for gate: PackedInt32Array in snapshot["gates"]:
		if gate[KiteGatesRules.PASSED] == 0:
			target = gate[KiteGatesRules.CENTRE]
			break
	return snapshot["y"] > target + AIM and snapshot["speed"] >= 0
