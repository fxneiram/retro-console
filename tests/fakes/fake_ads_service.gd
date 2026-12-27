class_name FakeAdsService
extends AdsService
## AdsService for the session and shell tests (docs/testing/strategy.md#fakes-and-helpers):
## the test sets the answers and emits the signals itself.

var allow_after_run := false
var show_succeeds := true
var calls: Array[StringName] = []


func begin() -> void:
	calls.append(&"begin")


## The time of play given with each finished run.
var played: Array[int] = []


func run_finished(played_msec: int = 0) -> bool:
	calls.append(&"run_finished")
	played.append(played_msec)
	return allow_after_run


func show_ad() -> bool:
	calls.append(&"show_ad")
	return show_succeeds


## Shell's side of the consent form and the privacy options.
var form_ready := false
var privacy_entry := true


func is_consent_form_ready() -> bool:
	return form_ready


func present_consent_form() -> void:
	calls.append(&"present_consent_form")
	form_ready = false


func privacy_options_required() -> bool:
	return privacy_entry


func open_privacy_options() -> void:
	calls.append(&"open_privacy_options")
