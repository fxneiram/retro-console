class_name ScriptedAdProvider
extends AdProvider
## A provider that only records calls. The test emits every answer itself, so that it
## can produce any event in any state without waiting for frames.

var status := ConsentStatus.UNKNOWN
var privacy_entry := true
var calls: Array[StringName] = []


func update_consent() -> void:
	calls.append(&"update_consent")


func consent_status() -> ConsentStatus:
	return status


func privacy_options_required() -> bool:
	return privacy_entry


func load_consent_form() -> void:
	calls.append(&"load_consent_form")


func show_consent_form() -> void:
	calls.append(&"show_consent_form")


func show_privacy_options() -> void:
	calls.append(&"show_privacy_options")


func initialize() -> void:
	calls.append(&"initialize")


func load_ad() -> void:
	calls.append(&"load_ad")


func show_ad() -> void:
	calls.append(&"show_ad")


func release_ad() -> void:
	calls.append(&"release_ad")
