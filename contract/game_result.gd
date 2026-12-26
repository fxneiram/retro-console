class_name GameResult
extends RefCounted
## What a game reports when a run ends by its rules. Created by the game, validated
## by GameSession, never stored (docs/architecture/data-models.md).

const MAX_SCORE := 9_999_999
const MAX_DETAILS := 3

var score: int
var details: Array[ResultDetail]


func _init(p_score: int, p_details: Array[ResultDetail] = []) -> void:
	score = p_score
	details = p_details
