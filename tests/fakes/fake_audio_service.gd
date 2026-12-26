class_name FakeAudioService
extends AudioService
## AudioService that only lists the calls (docs/testing/strategy.md#fakes-and-helpers).

var calls: Array[Array] = []


func setup(_p_settings: Settings, _p_call_active: Callable = Callable()) -> void:
	calls.append([&"setup"])


func play_cue(cue: StringName) -> void:
	calls.append([&"play_cue", cue])


func set_music(track: Music, restart: bool = false) -> void:
	calls.append([&"set_music", track, restart])


func open_game(definition: GameDefinition) -> void:
	calls.append([&"open_game", definition.id])


func play_game_cue(cue: StringName) -> void:
	calls.append([&"play_game_cue", cue])


func stop_game_cues() -> void:
	calls.append([&"stop_game_cues"])


func close_game() -> void:
	calls.append([&"close_game"])


func suspend() -> void:
	calls.append([&"suspend"])


func restore() -> void:
	calls.append([&"restore"])


## The cues requested with play_cue, in order.
func cues() -> Array[StringName]:
	var result: Array[StringName] = []
	for entry in calls:
		if entry[0] == &"play_cue":
			result.append(entry[1])
	return result
