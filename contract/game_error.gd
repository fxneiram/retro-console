class_name GameError
extends RefCounted
## A failure that prevents opening a game or ends a run. A value, never shown to
## the user (docs/architecture/data-models.md#gameerror-refcounted).

const MAX_MESSAGE_LENGTH := 200

var code: StringName
## English, for diagnostics only, no user data. Longer text is cut.
var message: String


func _init(p_code: StringName, p_message: String = "") -> void:
	code = p_code
	message = p_message.left(MAX_MESSAGE_LENGTH)
