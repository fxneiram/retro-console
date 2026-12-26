class_name FakeClock
extends RefCounted
## Both clocks, moved by the test (docs/testing/strategy.md#fakes-and-helpers).

var msec := 0
var seconds := 1_798_000_000


func ticks_msec() -> int:
	return msec


func unix_seconds() -> int:
	return seconds


func advance(milliseconds: int) -> void:
	msec += milliseconds
	seconds += milliseconds / 1000
