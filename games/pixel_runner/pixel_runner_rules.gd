class_name PixelRunnerRules
extends RefCounted
## The rules of Pixel Runner (docs/games/pixel-runner.md#rules). Integers only and one
## generator, so the same seed and actions give the same run (common rules).

enum State { FLOOR, JUMP, DROP, OVER }
enum Event { JUMP, DROP, DISC, LIFE_LOST }

## Fields of a section.
const PATTERN := 0
const LEVEL := 1
const HAS_DISC := 2
const CLEARED := 3
## Fields of an object.
const KIND := 0
const CONTACT := 1
const WIDTH := 2
const LOWEST := 3
const HIGHEST := 4
const SECTION := 5
const PRESS := 1

var tick := 0
var distance := 0
var state := State.FLOOR
var height := 0
var rise := 0
var air := 0
var queued := false
var lives := PixelRunnerTuning.LIVES
var score := 0
var streak := 0
var best_streak := 0
var discs := 0
var disc_points := 0
var sections: Array[PackedInt32Array] = []
var section_from := 0
var is_over := false
var events := PackedInt32Array()
## Left edge and lowest height, in subunits, of the disc collected in the last step;
## empty if none. For the drawing only, like events.
var collected_at := PackedInt32Array()

var _rng := RandomNumberGenerator.new()


func _init(run_seed: int) -> void:
	_rng.seed = run_seed
	_make_sections()


## Exactly one tick (docs/games/pixel-runner.md#order-of-a-step).
func step(actions: PackedInt32Array) -> void:
	if is_over:
		return
	events = PackedInt32Array()
	collected_at = PackedInt32Array()
	for action in actions:
		if action >> 22 == PRESS:
			_press()
	_move()
	var items := objects()
	if _hit(items):
		_lose_life()
		if is_over:
			_score()
			return
		items = objects()
	_discs(items)
	_score()
	if distance == section_to(0):
		section_from = section_to(0)
		sections.remove_at(0)
	_make_sections()
	tick += 1


func snapshot() -> Dictionary:
	var copied: Array[PackedInt32Array] = []
	for section in sections:
		copied.append(section.duplicate())
	return {
		"tick": tick,
		"distance": distance,
		"state": state,
		"height": height,
		"rise": rise,
		"air": air,
		"queued": queued,
		"lives": lives,
		"score": score,
		"streak": streak,
		"best_streak": best_streak,
		"discs": discs,
		"disc_points": disc_points,
		"sections": copied,
		"section_from": section_from,
		"is_over": is_over,
		"rng_state": _rng.state,
	}


## Restores a snapshot, so that a test or a driver can look ahead.
func restore(snapshot_data: Dictionary) -> void:
	tick = snapshot_data["tick"]
	distance = snapshot_data["distance"]
	state = snapshot_data["state"]
	height = snapshot_data["height"]
	rise = snapshot_data["rise"]
	air = snapshot_data["air"]
	queued = snapshot_data["queued"]
	lives = snapshot_data["lives"]
	score = snapshot_data["score"]
	streak = snapshot_data["streak"]
	best_streak = snapshot_data["best_streak"]
	discs = snapshot_data["discs"]
	disc_points = snapshot_data["disc_points"]
	sections = []
	for section: PackedInt32Array in snapshot_data["sections"]:
		sections.append(section.duplicate())
	section_from = snapshot_data["section_from"]
	is_over = snapshot_data["is_over"]
	_rng.state = snapshot_data["rng_state"]


## Lead of section [param index], in steps.
func section_lead(index: int) -> int:
	if index == 0 and section_from == 0:
		return PixelRunnerTuning.FIRST_LEAD
	return PixelRunnerTuning.lead(sections[index][LEVEL])


func section_start(index: int) -> int:
	var from := section_from
	for i in index:
		from = section_to(i)
	return from


func section_to(index: int) -> int:
	var from := section_from
	var to := from
	for i in index + 1:
		var section := sections[i]
		var body: int = PixelRunnerTuning.PATTERNS[section[PATTERN]][PixelRunnerTuning.BODY]
		to = from + (section_lead(i) + body) * PixelRunnerTuning.speed(section[LEVEL])
		from = to
	return to


## Every present object: kind, left contact, width, lowest and highest height (subunits),
## section index. Obstacles of cleared sections and absent discs are left out.
func objects() -> Array[PackedInt32Array]:
	var found: Array[PackedInt32Array] = []
	var from := section_from
	for index in sections.size():
		var section := sections[index]
		var pattern: Array = PixelRunnerTuning.PATTERNS[section[PATTERN]]
		var speed := PixelRunnerTuning.speed(section[LEVEL])
		var lead := section_lead(index)
		if section[CLEARED] == 0:
			for obstacle: Array in pattern[PixelRunnerTuning.OBSTACLES]:
				var box := PixelRunnerTuning.obstacle_box(obstacle[0], obstacle[1])
				(
					found
					. append(
						PackedInt32Array(
							[
								obstacle[0],
								from + (lead + int(obstacle[2])) * speed,
								box[0] * PixelRunnerTuning.SUB,
								box[1] * PixelRunnerTuning.SUB,
								box[2] * PixelRunnerTuning.SUB,
								index,
							]
						)
					)
				)
			if section[HAS_DISC] == 1:
				var bottom: int = pattern[PixelRunnerTuning.DISC_HEIGHT] * PixelRunnerTuning.SUB
				(
					found
					. append(
						PackedInt32Array(
							[
								PixelRunnerTuning.Kind.DISC,
								from + (lead + int(pattern[PixelRunnerTuning.DISC_OFFSET])) * speed,
								PixelRunnerTuning.DISC_SIZE,
								bottom,
								bottom + PixelRunnerTuning.DISC_SIZE,
								index,
							]
						)
					)
				)
		from += (lead + int(pattern[PixelRunnerTuning.BODY])) * speed
	return found


## The left edge of an object in subunits of the playfield.
func left_of(item: PackedInt32Array) -> int:
	return PixelRunnerTuning.RUNNER_RIGHT + item[CONTACT] - distance


## The details of the result, in order (docs/games/pixel-runner.md#score).
func details() -> Array[ResultDetail]:
	return [
		ResultDetail.new(&"PIXEL_RUNNER_DISTANCE", "%d m" % (distance / 3600)),
		ResultDetail.new(&"PIXEL_RUNNER_DISCS", str(discs)),
		ResultDetail.new(&"PIXEL_RUNNER_BEST_STREAK", str(best_streak)),
	]


func _press() -> void:
	match state:
		State.FLOOR:
			_jump()
		State.JUMP:
			if rise < 0 and height <= PixelRunnerTuning.QUEUE_HEIGHT:
				queued = true
			elif air >= PixelRunnerTuning.MIN_AIR:
				state = State.DROP
				rise = 0
				events.append(Event.DROP)
		State.DROP:
			queued = true


func _jump() -> void:
	state = State.JUMP
	rise = PixelRunnerTuning.JUMP_SPEED
	air = 0
	queued = false
	events.append(Event.JUMP)


func _move() -> void:
	distance += PixelRunnerTuning.speed(sections[0][LEVEL])
	if state == State.JUMP:
		rise -= PixelRunnerTuning.GRAVITY_STEP
		height += rise
		air += 1
	elif state == State.DROP:
		height -= PixelRunnerTuning.DROP_SPEED
		air += 1
	else:
		return
	if height <= 0:
		height = 0
		if queued:
			_jump()
		else:
			state = State.FLOOR
			rise = 0
			air = 0


func _touches(item: PackedInt32Array) -> bool:
	var left := left_of(item)
	return (
		left < PixelRunnerTuning.RUNNER_RIGHT
		and PixelRunnerTuning.RUNNER_LEFT < left + item[WIDTH]
		and item[LOWEST] < height + PixelRunnerTuning.RUNNER_TOP
		and height + PixelRunnerTuning.RUNNER_BOTTOM < item[HIGHEST]
	)


## True if an obstacle is touched; its section is cleared at once.
func _hit(items: Array[PackedInt32Array]) -> bool:
	for item in items:
		if item[KIND] != PixelRunnerTuning.Kind.DISC and _touches(item):
			sections[item[SECTION]][CLEARED] = 1
			return true
	return false


func _lose_life() -> void:
	lives -= 1
	streak = 0
	events.append(Event.LIFE_LOST)
	if lives <= 0:
		state = State.OVER
		is_over = true


func _discs(items: Array[PackedInt32Array]) -> void:
	for item in items:
		if item[KIND] != PixelRunnerTuning.Kind.DISC:
			continue
		if _touches(item):
			sections[item[SECTION]][HAS_DISC] = 0
			collected_at = PackedInt32Array([left_of(item), item[LOWEST]])
			streak += 1
			best_streak = maxi(best_streak, streak)
			discs += 1
			disc_points += PixelRunnerTuning.disc_points(streak)
			events.append(Event.DISC)
		elif left_of(item) + item[WIDTH] <= PixelRunnerTuning.RUNNER_LEFT:
			sections[item[SECTION]][HAS_DISC] = 0
			streak = 0


func _score() -> void:
	score = mini(distance / 3600 + disc_points, GameResult.MAX_SCORE)


## Two draws for each new section (docs/games/pixel-runner.md#random-generation).
func _make_sections() -> void:
	while (
		sections.is_empty()
		or section_to(sections.size() - 1) < distance + PixelRunnerTuning.VIEW_AHEAD
	):
		var level_now := PixelRunnerTuning.level(tick)
		var pattern := _rng.randi_range(0, PixelRunnerTuning.patterns(level_now) - 1)
		var disc := _rng.randi_range(0, 1)
		sections.append(PackedInt32Array([pattern, level_now, disc, 0]))
