extends GameDriver
## Driver of Memory Grid (docs/games/memory-grid.md#test-scenarios): the first board
## without a miss, one card every 10 ticks; on the second board two different cards
## every 90 ticks until the tries are used up.

const FIRST_EVERY := 10
const SECOND_EVERY := 90


func _init() -> void:
	gesture = GameTouch.Gesture.PRESS
	report_release = false
	max_ticks = 4000
	probe_at = Vector2i(112, 144)


func touches(tick: int, snapshot: Dictionary) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	var level: int = snapshot["level"]
	var cards: PackedInt32Array = snapshot["cards"]
	var states: PackedInt32Array = snapshot["card_states"]
	var closed: Array[int] = []
	for card in cards.size():
		if states[card] == MemoryGridRules.CardState.CLOSED:
			closed.append(card)
	if closed.is_empty():
		return found
	if level == 0 and tick % FIRST_EVERY == 0:
		var card := closed[0]
		if snapshot["phase"] == MemoryGridRules.Phase.SECOND:
			for other in closed:
				if cards[other] == cards[snapshot["first"]]:
					card = other
		_tap(found, 0, level, card)
	elif level == 1 and tick % SECOND_EVERY == 0:
		var a := closed[0]
		for b in closed:
			if cards[b] != cards[a]:
				_tap(found, 0, level, a)
				_tap(found, 1, level, b)
				break
	return found


func _tap(found: Array[InputEvent], finger: int, level: int, card: int) -> void:
	var at := centre_of(level, card)
	found.append(event(Step.PRESS, finger, at))
	found.append(event(Step.RELEASE, finger, at))


static func centre_of(level: int, card: int) -> Vector2i:
	var shape := MemoryGridTuning.board(level)
	var side := shape[MemoryGridTuning.SIDE]
	var pitch := side + MemoryGridTuning.GAP
	var column := card % shape[MemoryGridTuning.COLUMNS]
	var row := card / shape[MemoryGridTuning.COLUMNS]
	return Vector2i(
		shape[MemoryGridTuning.X0] + column * pitch + side / 2,
		shape[MemoryGridTuning.Y0] + row * pitch + side / 2
	)
