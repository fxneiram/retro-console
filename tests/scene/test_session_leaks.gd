extends GutTest
## TC-SES-16: the leak check with the fake game for each other way out of a session
## (docs/architecture/game-lifecycle.md#leak-check). Back during Loading needs the
## loader and is checked with Shell (#51); the real games are TC-SES-15 (#53 to #57).
## Without Shell, the session is created and freed here as Shell does in N3 and N6.

const CYCLES := 20
const MAX_EXTRA_OBJECTS := 9
const MAX_EXTRA_STATIC_BYTES := 5 * 1024 * 1024
const EXITS: Array[StringName] = [
	&"standard", &"ready", &"restart", &"result", &"play_again", &"fail_setup", &"fail_run"
]

var _rig: SessionRig


func before_each() -> void:
	FakeGame.reset()
	_rig = SessionRig.new()
	add_child_autofree(_rig)


func after_each() -> void:
	get_tree().paused = false
	FakeGame.reset()


func _frames(count: int) -> void:
	await TestSupport.process_frames(get_tree(), count)


## One cycle that leaves by [param way]; it ends 30 frames after the session is freed.
func _cycle(way: StringName) -> void:
	FakeGame.fail_in_setup = way == &"fail_setup"
	# The rig keeps the emitted errors; they belong to the test, not the session.
	_rig.events.clear()
	var session := _rig.open()
	await _frames(2)
	if session.state == GameSession.State.READY:
		match way:
			&"ready":
				(_rig.screen() as ReadyScreen).library_pressed.emit()
			_:
				(_rig.screen() as ReadyScreen).play_pressed.emit()
				await _frames(120)
	match way:
		&"standard", &"restart":
			if way == &"restart":
				_rig.hud().pause_pressed.emit()
				await _frames(2)
				(_rig.screen() as PauseScreen).restart_pressed.emit()
				await _frames(10)
			_rig.hud().pause_pressed.emit()
			await _frames(2)
			(_rig.screen() as PauseScreen).library_pressed.emit()
		&"result", &"play_again":
			FakeGame.latest().finish(3)
			await _frames(33)
			if way == &"play_again":
				(_rig.screen() as ResultScreen).play_again_pressed.emit()
				await _frames(10)
				FakeGame.latest().finish(4)
				await _frames(33)
			(_rig.screen() as ResultScreen).library_pressed.emit()
		&"fail_run":
			FakeGame.latest().fail()
	await _frames(1)
	assert_eq(session.state, GameSession.State.CLOSED, "closed by %s" % way)
	session.get_parent().remove_child(session)
	session.queue_free()
	await _frames(30)


func _reading(scene_path: String) -> Dictionary:
	return {
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"static": Performance.get_monitor(Performance.MEMORY_STATIC),
		"cached": ResourceLoader.has_cached(scene_path),
	}


func test_leak_check_for_every_exit() -> void:
	var scene_path := _rig.definition.scene_path
	# Nodes that earlier tests freed leave first.
	await _frames(2)
	for way: StringName in EXITS:
		var orphans_before: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		await _cycle(way)
		var baseline := _reading(scene_path)
		for i in CYCLES - 1:
			await _cycle(way)
		var after := _reading(scene_path)
		var where := String(way)
		assert_eq(baseline["orphans"], orphans_before, "no orphan at the baseline: " + where)
		assert_eq(after["orphans"], orphans_before, "no orphan after 20 cycles: " + where)
		assert_eq(after["nodes"], baseline["nodes"], "nodes: " + where)
		assert_lte(after["objects"] - baseline["objects"], MAX_EXTRA_OBJECTS, "objects: " + where)
		assert_eq(after["resources"], baseline["resources"], "resources: " + where)
		assert_lte(
			after["static"] - baseline["static"], MAX_EXTRA_STATIC_BYTES, "static memory: " + where
		)
		assert_false(baseline["cached"], "scene not cached at the baseline: " + where)
		assert_false(after["cached"], "scene not cached after 20 cycles: " + where)
		FakeGame.reset()
