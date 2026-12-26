class_name FakeContractGameRules
extends RefCounted
## The rules of the fake contract game: a cursor must reach a target cell of a 4 × 6
## grid. A PRESS puts the cursor where it lands; a DRAG moves it; a RELEASE lets go.
## They follow docs/games/common-rules.md, so the contract suite and the replay
## runner can be tested before a real game exists.

const COLUMNS := 4
const ROWS := 6
const CELL := Vector2i(168, 160)
const FIELD := Vector2i(672, 960)
## The run is over at this tick, or after HITS_TO_WIN hits.
const END_TICK := 1200
const HITS_TO_WIN := 24
## One level each 300 ticks (5 s); the last is reached at tick 600.
const LEVEL_TICKS := 300
const MAX_LEVEL := 2
const POINTS_PER_LEVEL := 10

var score := 0
var hits := 0
var level := 0
var is_over := false
## True if the last step hit the target.
var hit_now := false

var _rng := RandomNumberGenerator.new()
var _tick := 0
var _cursor := FIELD / 2
var _held := false
var _target := 0


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	_target = _rng.randi_range(0, COLUMNS * ROWS - 1)


## Exactly one tick: the actions in order, then time.
func step(actions: PackedInt32Array) -> void:
	hit_now = false
	if is_over:
		return
	for action in actions:
		_apply(action)
	if _cell_of(_cursor) == _target:
		hit_now = true
		hits += 1
		score = mini(score + POINTS_PER_LEVEL * (level + 1), GameResult.MAX_SCORE)
		_target = _rng.randi_range(0, COLUMNS * ROWS - 1)
	_tick += 1
	level = mini(_tick / LEVEL_TICKS, MAX_LEVEL)
	is_over = _tick >= END_TICK or hits >= HITS_TO_WIN


func snapshot() -> Dictionary:
	return {
		"tick": _tick,
		"score": score,
		"hits": hits,
		"level": level,
		"over": is_over,
		"cursor_x": _cursor.x,
		"cursor_y": _cursor.y,
		"held": _held,
		"target": _target,
	}


## The centre of the target cell, in u.
func target_centre() -> Vector2i:
	return centre_of(_target)


static func centre_of(cell: int) -> Vector2i:
	return Vector2i(cell % COLUMNS * CELL.x + CELL.x / 2, cell / COLUMNS * CELL.y + CELL.y / 2)


func _apply(action: int) -> void:
	match GameTouch.kind_of(action):
		GameTouch.Kind.PRESS:
			_cursor = Vector2i(GameTouch.a_of(action), GameTouch.b_of(action))
		GameTouch.Kind.DRAG:
			_held = true
			var moved := Vector2i(
				GameTouch.a_of(action) - GameTouch.DRAG_OFFSET,
				GameTouch.b_of(action) - GameTouch.DRAG_OFFSET
			)
			_cursor = (_cursor + moved).clamp(Vector2i.ZERO, FIELD - Vector2i.ONE)
		GameTouch.Kind.RELEASE:
			_held = false


static func _cell_of(at: Vector2i) -> int:
	return at.y / CELL.y * COLUMNS + at.x / CELL.x
