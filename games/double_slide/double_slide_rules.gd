class_name DoubleSlideRules
extends RefCounted
## The rules of Double Slide (docs/games/double-slide.md#rules). Integers only and one
## generator, so the same seed and swipes give the same run (common rules).

enum Event { SLIDE, MERGE, GOOD }

const SWIPE := 2

var tick := 0
var moves := 0
var score := 0
var cells := PackedInt32Array()
var best := 0
var is_over := false
## From cell, to cell, 1 if merged there; for each tile of the last swipe that changed
## the board.
var paths := PackedInt32Array()
var new_cell := -1
## The board before the last swipe that changed it, without its new tile.
var before := PackedInt32Array()
var events := PackedInt32Array()

var _gain := 0
var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	cells.resize(DoubleSlideTuning.CELLS)
	cells.fill(0)
	_add_tile()
	_add_tile()


## Exactly one tick (docs/games/double-slide.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	for action in actions:
		if action >> 22 == SWIPE and not is_over:
			_swipe((action >> 11) & GameTouch.FIELD_MASK)
	tick += 1


func snapshot() -> Dictionary:
	return {
		"tick": tick,
		"moves": moves,
		"score": score,
		"cells": cells.duplicate(),
		"best": best,
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## The details of the result, in order (docs/games/double-slide.md#score).
func details() -> Array[ResultDetail]:
	return [
		ResultDetail.new(&"DOUBLE_SLIDE_BEST", str(DoubleSlideTuning.value(best))),
		ResultDetail.new(&"DOUBLE_SLIDE_MOVES", str(moves)),
	]


## The cells of a line of a swipe in [param direction], read from the edge that the
## tiles move towards.
static func line(direction: int, index: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	var last := DoubleSlideTuning.SIZE - 1
	for step_index in DoubleSlideTuning.SIZE:
		match direction:
			GameTouch.Direction.LEFT:
				found.append(index * DoubleSlideTuning.SIZE + step_index)
			GameTouch.Direction.RIGHT:
				found.append(index * DoubleSlideTuning.SIZE + last - step_index)
			GameTouch.Direction.UP:
				found.append(step_index * DoubleSlideTuning.SIZE + index)
			_:
				found.append((last - step_index) * DoubleSlideTuning.SIZE + index)
	return found


## The board that a swipe in [param direction] would give, without changing anything.
func slid(direction: int) -> PackedInt32Array:
	return _slide(direction, PackedInt32Array())


## True if a swipe in [param direction] would change the board.
func can_move(direction: int) -> bool:
	return slid(direction) != cells


## Fills [param found] with the paths, adds the merged values to _gain and returns the
## new board.
func _slide(direction: int, found: PackedInt32Array) -> PackedInt32Array:
	_gain = 0
	var result := PackedInt32Array()
	result.resize(DoubleSlideTuning.CELLS)
	result.fill(0)
	for index in DoubleSlideTuning.SIZE:
		var places := line(direction, index)
		var put := 0
		var last_level := 0
		var last_path := -1
		var can_merge := false
		for place in places:
			var level := cells[place]
			if level == 0:
				continue
			if can_merge and level == last_level:
				result[places[put - 1]] = level + 1
				found[last_path + 2] = 1
				found.append_array(PackedInt32Array([place, places[put - 1], 1]))
				_gain += DoubleSlideTuning.value(level + 1)
				can_merge = false
			else:
				result[places[put]] = level
				last_path = found.size()
				found.append_array(PackedInt32Array([place, places[put], 0]))
				put += 1
				last_level = level
				can_merge = true
	return result


func _swipe(direction: int) -> void:
	var found := PackedInt32Array()
	var after := _slide(direction, found)
	if after == cells:
		return
	score = mini(score + _gain, GameResult.MAX_SCORE)
	before = cells
	cells = after
	paths = found
	moves += 1
	events.append(Event.MERGE if _gain > 0 else Event.SLIDE)
	var highest := 0
	for level in cells:
		highest = maxi(highest, level)
	if highest > best:
		if highest >= DoubleSlideTuning.GOOD_LEVEL and best < DoubleSlideTuning.GOOD_LEVEL:
			events.append(Event.GOOD)
		best = highest
	_add_tile()
	for next_direction in 4:
		if can_move(next_direction):
			return
	is_over = true


func _add_tile() -> void:
	var empty := PackedInt32Array()
	for place in DoubleSlideTuning.CELLS:
		if cells[place] == 0:
			empty.append(place)
	new_cell = empty[_rng.randi_range(0, empty.size() - 1)]
	var four := _rng.randi_range(0, DoubleSlideTuning.FOUR_IN - 1) == 0
	cells[new_cell] = 2 if four else 1
	best = maxi(best, cells[new_cell])
