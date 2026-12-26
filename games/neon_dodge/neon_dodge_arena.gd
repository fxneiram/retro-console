class_name NeonDodgeArena
extends Control
## Draws discs, shards, the circle and the marks of Neon Dodge
## (docs/games/neon-dodge.md#presentation), between the last two steps. It ignores
## touches and clips its content; its origin is the arena's corner at (48, 48).

const SUB := float(NeonDodgeTuning.SUB)
const ORIGIN := Vector2(48, 48)
const CIRCLE := 56.0
const LINE := 4.0
const CORE := 24.0
const SHARD_DRAWN := 44.0
const SHARD_LINE := 8.0
const TOOTH_WIDTH := 22.0
const TOOTH_HEIGHT := 10.0
const DISC := 32.0
const DISC_PLUS := 16.0
const COLLECTED_PLUS := 40.0
const CROSS := 72.0
const SHORT_MARK_TICKS := 12
const LOST_MARK_TICKS := 30

var _rules: NeonDodgeRules
var _reduced := false
var _previous := Vector2.ZERO
var _fraction := 1.0
## [x, y, age] of the last collected disc in arena units, or empty.
var _collected: Array[float] = []
var _lost_age := -1


func show_rules(rules: NeonDodgeRules, reduced_motion: bool) -> void:
	_rules = rules
	_reduced = reduced_motion
	_previous = _centre_now()
	queue_redraw()


func keep_previous() -> void:
	_previous = _centre_now()


func add_events(events: PackedInt32Array, collected_at: PackedInt32Array) -> void:
	for event in events:
		var kind := event / NeonDodgeRules.EVENT_BASE
		if kind == NeonDodgeRules.Event.DISC and not collected_at.is_empty():
			_collected = [collected_at[0] / SUB - ORIGIN.x, collected_at[1] / SUB - ORIGIN.y, -1.0]
		elif kind == NeonDodgeRules.Event.LIFE_LOST:
			_lost_age = -1


## One tick of decoration; at the end everything stops.
func advance(reduced_motion: bool, stopped: bool) -> void:
	_reduced = reduced_motion
	if not _collected.is_empty():
		_collected[2] += 1.0
		if _collected[2] >= SHORT_MARK_TICKS:
			_collected = []
	var lost_now := _rules.events.has(NeonDodgeRules.Event.LIFE_LOST * NeonDodgeRules.EVENT_BASE)
	if lost_now or _lost_age >= 0:
		_lost_age += 1
		if _lost_age >= LOST_MARK_TICKS and not _rules.is_over:
			_lost_age = -1
	if stopped:
		_previous = _centre_now()
		_fraction = 1.0
	queue_redraw()


func interpolate(fraction: float) -> void:
	_fraction = clampf(fraction, 0.0, 1.0)
	queue_redraw()


## Opacity of the collected mark: it fades with full motion, stays with reduced.
func collected_alpha() -> float:
	if _collected.is_empty():
		return 0.0
	if _reduced:
		return 1.0
	return 1.0 - maxf(_collected[2], 0.0) / SHORT_MARK_TICKS


func _centre_now() -> Vector2:
	return Vector2(_rules.x, _rules.y) / SUB - ORIGIN


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	if _rules == null:
		return
	var good := _colour(&"good")
	var ink := _colour(&"ink")
	for disc in _rules.disc_list:
		var at := NeonDodgeTuning.stop_position(
			disc[NeonDodgeRules.COLUMN], disc[NeonDodgeRules.ROW]
		)
		var place := Vector2(at[0], at[1]) / SUB - ORIGIN
		draw_circle(place, DISC / 2.0, good)
		_plus(place, DISC_PLUS, 4.0, ink)
	var drawn_tick := (
		float(_rules.tick - 1) + _fraction if not _rules.is_over else float(_rules.tick)
	)
	for wave in _rules.waves:
		if drawn_tick <= wave[NeonDodgeRules.ENTER]:
			continue
		var depth := int(wave[NeonDodgeRules.SPEED] * (drawn_tick - wave[NeonDodgeRules.ENTER]))
		for index in range(NeonDodgeRules.LANES, wave.size()):
			var box := NeonDodgeRules.shard_box(wave[NeonDodgeRules.SIDE], wave[index], depth)
			_shard(box, wave[NeonDodgeRules.SIDE])
	var centre := _previous.lerp(_centre_now(), _fraction)
	draw_circle(centre, CIRCLE / 2.0, _colour(&"cyan"))
	draw_arc(centre, CIRCLE / 2.0 - LINE / 2.0, 0.0, TAU, 32, _colour(&"text"), LINE)
	draw_rect(Rect2(centre - Vector2(CORE, CORE) / 2.0, Vector2(CORE, CORE)), ink)
	if not _collected.is_empty():
		var alpha := collected_alpha()
		_plus(Vector2(_collected[0], _collected[1]), COLLECTED_PLUS, 8.0, Color(good, alpha))
	if _lost_age >= 0:
		var half := CROSS / 2.0
		var danger := _colour(&"danger")
		draw_line(centre + Vector2(-half, -half), centre + Vector2(half, half), danger, 8.0)
		draw_line(centre + Vector2(-half, half), centre + Vector2(half, -half), danger, 8.0)


## A box of 44 u around the hit area, with two teeth on its front.
func _shard(box: PackedInt32Array, side: int) -> void:
	var rect := Rect2(
		Vector2(box[0], box[1]) / SUB - ORIGIN, Vector2(box[2] - box[0], box[3] - box[1]) / SUB
	)
	rect = rect.grow((SHARD_DRAWN - rect.size.x) / 2.0)
	var danger := _colour(&"danger")
	draw_rect(rect, _colour(&"surface"))
	draw_rect(rect.grow(-SHARD_LINE / 2.0), danger, false, SHARD_LINE)
	for tooth in 2:
		var a: Vector2
		var b: Vector2
		var tip: Vector2
		match side:
			NeonDodgeTuning.Side.TOP:
				a = Vector2(rect.position.x + tooth * TOOTH_WIDTH, rect.end.y)
				b = a + Vector2(TOOTH_WIDTH, 0)
				tip = a + Vector2(TOOTH_WIDTH / 2.0, TOOTH_HEIGHT)
			NeonDodgeTuning.Side.BOTTOM:
				a = Vector2(rect.position.x + tooth * TOOTH_WIDTH, rect.position.y)
				b = a + Vector2(TOOTH_WIDTH, 0)
				tip = a + Vector2(TOOTH_WIDTH / 2.0, -TOOTH_HEIGHT)
			NeonDodgeTuning.Side.LEFT:
				a = Vector2(rect.end.x, rect.position.y + tooth * TOOTH_WIDTH)
				b = a + Vector2(0, TOOTH_WIDTH)
				tip = a + Vector2(TOOTH_HEIGHT, TOOTH_WIDTH / 2.0)
			_:
				a = Vector2(rect.position.x, rect.position.y + tooth * TOOTH_WIDTH)
				b = a + Vector2(0, TOOTH_WIDTH)
				tip = a + Vector2(-TOOTH_HEIGHT, TOOTH_WIDTH / 2.0)
		draw_colored_polygon(PackedVector2Array([a, b, tip]), danger)


func _plus(centre: Vector2, extent: float, arm: float, colour: Color) -> void:
	var half := extent / 2.0
	draw_rect(Rect2(centre - Vector2(half, arm / 2.0), Vector2(extent, arm)), colour)
	draw_rect(Rect2(centre - Vector2(arm / 2.0, half), Vector2(arm, extent)), colour)
