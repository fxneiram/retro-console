class_name RecordView
extends RefCounted
## What Records answers after a run (docs/architecture/data-models.md#recordview-refcounted).

## Best after this run, or Records.NO_RECORD.
var best: int
## This run set the record.
var is_new: bool


func _init(p_best: int, p_is_new: bool) -> void:
	best = p_best
	is_new = p_is_new
