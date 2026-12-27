class_name GameList
extends RefCounted
## The list of game definitions, as text, in library order
## (docs/architecture/game-loading.md#registration). One line per game.

const DEFINITION_PATHS: Array[String] = [
	"res://games/reflex_grid/definition.tres",
	"res://games/memory_grid/definition.tres",
	"res://games/pixel_runner/definition.tres",
	"res://games/number_merge/definition.tres",
	"res://games/neon_dodge/definition.tres",
	"res://games/kite_gates/definition.tres",
	"res://games/fuel_lane/definition.tres",
	"res://games/double_slide/definition.tres",
]
