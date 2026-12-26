extends GameDriver
## Driver of the press variant of the fake contract game: every 30 ticks a tap on the
## centre of the target.

const RULES := "res://tests/fakes/fake_contract_game/fake_contract_game_rules.gd"
const EVERY_TICKS := 30


func _init() -> void:
	gesture = GameTouch.Gesture.PRESS
	report_release = false
	rules_path = RULES
	max_ticks = 2000


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	var at := FakeContractGameRules.centre_of(snapshot["target"])
	if tick % EVERY_TICKS == 0:
		found.append(event(Step.PRESS, 0, at))
	elif tick % EVERY_TICKS == 1:
		found.append(event(Step.RELEASE, 0, at))
	return found
