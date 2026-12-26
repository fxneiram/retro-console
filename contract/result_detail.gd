class_name ResultDetail
extends RefCounted
## One line of a result: a text key and a value of digits, spaces and unit symbols
## (docs/architecture/data-models.md#gameresult-and-resultdetail-refcounted).

var label_key: StringName
var value: String


func _init(p_label_key: StringName, p_value: String) -> void:
	label_key = p_label_key
	value = p_value
