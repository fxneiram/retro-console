class_name NeonDodge
extends MiniGame
## The view of Neon Dodge (docs/games/neon-dodge.md#structure): turns drags into
## actions, steps the rules once per tick, emits the contract signals, draws the edge
## and the warnings, and hands the rest to Arena. It decides nothing about the rules.

const LIVES_KEY := &"NEON_DODGE_LIVES"
const SUB := float(NeonDodgeTuning.SUB)
const EDGE := 4.0
const WARNING_WIDTH := 32.0
const WARNING_HEIGHT := 24.0
const ARENA := Rect2(48, 48, 576, 864)

var _context: GameContext
var _rules: NeonDodgeRules
var _touch: GameTouch
var _started := false
var _done := false
var _end_ticks := 0
var _last_score := 0
var _last_lives := NeonDodgeTuning.LIVES
var _warnings: Array[PackedInt32Array] = []

@onready var _arena: NeonDodgeArena = $Arena


func setup(context: GameContext) -> void:
	_context = context
	_rules = NeonDodgeRules.new(context.run_seed)
	_touch = GameTouch.new(GameTouch.Gesture.DRAG)


func _ready() -> void:
	_arena.show_rules(_rules, _context.reduced_motion)
	status_changed.emit(LIVES_KEY, str(_rules.lives))


func start() -> void:
	_started = true


func on_pause() -> void:
	_touch.forget()


func debug_snapshot() -> Dictionary:
	return _rules.snapshot() if _rules != null else {}


func _gui_input(event: InputEvent) -> void:
	_touch.handle(event)


func _physics_process(_delta: float) -> void:
	if not _started or _done:
		return
	if _rules.is_over:
		_end_ticks += 1
		_arena.advance(_context.reduced_motion, true)
		if _end_ticks >= NeonDodgeTuning.END_TICKS:
			_done = true
			finished.emit(GameResult.new(_rules.score, _rules.details()))
		return
	_arena.keep_previous()
	_rules.step(_touch.take_actions())
	if _rules.score != _last_score:
		_last_score = _rules.score
		score_changed.emit(_last_score)
	if _rules.lives != _last_lives:
		_last_lives = _rules.lives
		status_changed.emit(LIVES_KEY, str(_last_lives))
	_request_sounds()
	_arena.add_events(_rules.events, _rules.collected_at)
	_arena.advance(_context.reduced_motion, _rules.is_over)
	_update_warnings()


func _process(_delta: float) -> void:
	if _started and not _done and not _rules.is_over:
		_arena.interpolate(Engine.get_physics_interpolation_fraction())


## Each cue at most once in a step.
func _request_sounds() -> void:
	var kinds: Array[int] = []
	for event in _rules.events:
		kinds.append(event / NeonDodgeRules.EVENT_BASE)
	if kinds.has(NeonDodgeRules.Event.LARGE_WAVE):
		sound_requested.emit(&"warning")
	if kinds.has(NeonDodgeRules.Event.DISC):
		sound_requested.emit(&"good")
	if kinds.has(NeonDodgeRules.Event.LIFE_LOST) and not _rules.is_over:
		sound_requested.emit(&"bad")


## Warnings are steady from the making of a wave until it enters.
func _update_warnings() -> void:
	var now: Array[PackedInt32Array] = []
	for wave in _rules.waves:
		if _rules.tick <= wave[NeonDodgeRules.ENTER]:
			now.append(wave)
	if now != _warnings:
		_warnings = now
		queue_redraw()


func _colour(token: StringName) -> Color:
	return get_theme_color(token, &"Console")


func _draw() -> void:
	draw_rect(ARENA.grow(EDGE / 2.0), _colour(&"line"), false, EDGE)
	var danger := _colour(&"danger")
	for wave in _warnings:
		for index in range(NeonDodgeRules.LANES, wave.size()):
			draw_colored_polygon(_warning(wave[NeonDodgeRules.SIDE], wave[index]), danger)


## A triangle in the border at the side of entry, pointing inwards.
func _warning(side: int, lane: int) -> PackedVector2Array:
	var centre := 48.0 + 48.0 * lane + 24.0
	var half := WARNING_WIDTH / 2.0
	var base := (48.0 - WARNING_HEIGHT) / 2.0
	match side:
		NeonDodgeTuning.Side.TOP:
			return PackedVector2Array(
				[
					Vector2(centre - half, base),
					Vector2(centre + half, base),
					Vector2(centre, base + WARNING_HEIGHT)
				]
			)
		NeonDodgeTuning.Side.BOTTOM:
			var y0 := ARENA.end.y + 48.0 - base
			return PackedVector2Array(
				[
					Vector2(centre - half, y0),
					Vector2(centre + half, y0),
					Vector2(centre, y0 - WARNING_HEIGHT)
				]
			)
		NeonDodgeTuning.Side.LEFT:
			return PackedVector2Array(
				[
					Vector2(base, centre - half),
					Vector2(base, centre + half),
					Vector2(base + WARNING_HEIGHT, centre)
				]
			)
	var x0 := ARENA.end.x + 48.0 - base
	return PackedVector2Array(
		[
			Vector2(x0, centre - half),
			Vector2(x0, centre + half),
			Vector2(x0 - WARNING_HEIGHT, centre)
		]
	)
