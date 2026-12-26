class_name FakeAdsService
extends AdsService
## AdsService for the session table only (docs/testing/strategy.md#fakes-and-helpers):
## the test sets both answers and emits ad_finished itself.

var allow_after_run := false
var show_succeeds := true
var calls: Array[StringName] = []


func run_finished() -> bool:
	calls.append(&"run_finished")
	return allow_after_run


func show_ad() -> bool:
	calls.append(&"show_ad")
	return show_succeeds
