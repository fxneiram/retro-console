class_name FakeDiagnostics
extends Diagnostics
## Diagnostics that only lists the calls (docs/testing/strategy.md#fakes-and-helpers).

var calls: Array[Array] = []


func _init() -> void:
	super(FakeLocalStore.new(), "test", func() -> int: return 0, func() -> int: return 0)


func set_foreground(active: bool) -> void:
	calls.append([&"set_foreground", active])


func run_ended(game_id: StringName, outcome: RunOutcome) -> void:
	calls.append([&"run_ended", game_id, outcome])


func replay_chosen(game_id: StringName) -> void:
	calls.append([&"replay_chosen", game_id])


func ad_event(event: AdEvent) -> void:
	calls.append([&"ad_event", event])


func record_error(code: StringName, message: String) -> void:
	calls.append([&"record_error", code, message])


## The codes recorded with record_error, in order.
func error_codes() -> Array[StringName]:
	var result: Array[StringName] = []
	for entry in calls:
		if entry[0] == &"record_error":
			result.append(entry[1])
	return result


## The outcomes given to run_ended, in order.
func outcomes() -> Array[int]:
	var result: Array[int] = []
	for entry in calls:
		if entry[0] == &"run_ended":
			result.append(entry[2])
	return result
