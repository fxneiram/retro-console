@abstract class_name MiniGame
extends Control
## The contract between the console and one game (docs/architecture/contracts.md).
## Only GameSession calls these methods, except debug_snapshot, which tests call.

## The current total, from 0 to GameResult.MAX_SCORE. Emitted when it changes.
signal score_changed(score: int)
## One secondary value for the centre of the HUD. Optional.
signal status_changed(label_key: StringName, value: String)
## A sound effect declared in the definition's sound_cues should play now.
signal sound_requested(cue: StringName)
## The run ended by its rules. Once.
signal finished(result: GameResult)
## The run cannot continue. Once, instead of finished.
signal failed(error: GameError)

## Called once, before the instance enters the tree.
@abstract func setup(context: GameContext) -> void

## Called at most once.
@abstract func start() -> void


## Called once for each freeze of a started run.
func on_pause() -> void:
	pass


## Called once for each resume after on_pause.
func on_resume() -> void:
	pass


## Every value that affects the rules or the score. Tests only; checked by CT-10.
func debug_snapshot() -> Dictionary:
	return {}
