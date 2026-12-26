class_name TimingStats
extends RefCounted
## Median, 95th percentile and maximum of a series of timings
## (docs/testing/strategy.md#timed-actions). Percentiles use the nearest rank.

var count := 0
var median_usec := 0
var p95_usec := 0
var max_usec := 0


static func of(samples: PackedInt64Array) -> TimingStats:
	var stats := TimingStats.new()
	stats.count = samples.size()
	if samples.is_empty():
		return stats
	var sorted := samples.duplicate()
	sorted.sort()
	stats.median_usec = sorted[rank(sorted.size(), 50) - 1]
	stats.p95_usec = sorted[rank(sorted.size(), 95) - 1]
	stats.max_usec = sorted[sorted.size() - 1]
	return stats


## The nearest rank of [param percent] in a series of [param size] values, from 1.
static func rank(size: int, percent: int) -> int:
	return maxi(1, ceili(size * percent / 100.0))


## One line of the report: count, then median, 95th percentile and maximum in ms.
func line(label: String) -> String:
	return (
		"%s  n=%d  median %.2f  p95 %.2f  max %.2f ms"
		% [label, count, median_usec / 1000.0, p95_usec / 1000.0, max_usec / 1000.0]
	)
