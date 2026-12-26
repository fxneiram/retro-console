extends GutTest
## Neon Dodge in GameSession: TC-SES-05 and TC-SES-15 for this game
## (docs/architecture/game-lifecycle.md).

const DEFINITION := "res://games/neon_dodge/definition.tres"
const CYCLES := 20
const MAX_EXTRA_OBJECTS := 9
const MAX_EXTRA_STATIC_BYTES := 5 * 1024 * 1024

var _rig: SessionRig


func before_each() -> void:
	_rig = SessionRig.new()
	_rig.definition = load(DEFINITION)
	add_child_autofree(_rig)


func after_each() -> void:
	get_tree().paused = false
	await _frames(2)


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


func _playing() -> GameSession:
	var session := _rig.open()
	await _frames(2)
	(_rig.screen() as ReadyScreen).play_pressed.emit()
	await _frames(40)
	return session


func _game() -> NeonDodge:
	for child in _rig.playfield().get_children():
		if child is NeonDodge:
			return child
	return null


# TC-SES-05
func test_countdown_freezes_the_game() -> void:
	await _playing()
	_rig.hud().pause_pressed.emit()
	await _frames(2)
	var game := _game()
	var snapshot := game.debug_snapshot()
	(_rig.screen() as PauseScreen).resume_pressed.emit()
	var countdown := _rig.countdown()
	var shown: Array[int] = []
	for frame in 122:
		shown.append(countdown.number())
		if frame < 118:
			TestSupport.tap(SessionRig.centre_of(_rig.playfield()))
			assert_eq(game.debug_snapshot(), snapshot, "frozen at frame %d" % frame)
		await _frames(1)
	assert_eq(shown.slice(0, 60).count(2), 60)
	assert_eq(shown.slice(61, 120).count(1), 59)
	assert_eq(_rig.session.state, GameSession.State.PLAYING)
	await _frames(2)
	var after := game.debug_snapshot()
	# Taps during the countdown had no effect: the goal did not move.
	assert_eq(after["goal_x"], snapshot["goal_x"], "taps during the countdown had no effect")
	assert_eq(after["goal_y"], snapshot["goal_y"])


func _reading(scene_path: String) -> Dictionary:
	return {
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"static": Performance.get_monitor(Performance.MEMORY_STATIC),
		"cached": ResourceLoader.has_cached(scene_path),
	}


func _cycle() -> void:
	_rig.events.clear()
	var session := await _playing()
	_rig.hud().pause_pressed.emit()
	await _frames(2)
	(_rig.screen() as PauseScreen).library_pressed.emit()
	await _frames(1)
	assert_eq(session.state, GameSession.State.CLOSED)
	session.get_parent().remove_child(session)
	session.queue_free()
	await _frames(30)


# TC-SES-15
func test_leak_check() -> void:
	var scene_path := _rig.definition.scene_path
	await _frames(2)
	var orphans_before: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	await _cycle()
	var baseline := _reading(scene_path)
	for i in CYCLES - 1:
		await _cycle()
	var after := _reading(scene_path)
	assert_eq(after["orphans"], orphans_before, "no orphan")
	assert_eq(after["nodes"], baseline["nodes"], "nodes")
	assert_lte(after["objects"] - baseline["objects"], MAX_EXTRA_OBJECTS, "objects")
	assert_eq(after["resources"], baseline["resources"], "resources")
	assert_lte(after["static"] - baseline["static"], MAX_EXTRA_STATIC_BYTES, "static memory")
	assert_false(baseline["cached"])
	assert_false(after["cached"])
