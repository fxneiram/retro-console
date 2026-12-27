class_name AdPolicy
extends RefCounted
## The decision table of docs/services/advertising.md#policy. No state, no engine calls.

enum Decision { ALLOW, NO_PERMISSION, TOO_FEW_RUNS, TOO_SOON, NOT_READY }

const FIRST_RUNS := 3
const RUNS_BETWEEN := 2
const MIN_WAIT_MSEC := 180_000
## Finished runs that add up to this much play count as enough runs.
const LONG_PLAY_MSEC := 180_000
## A loaded ad is too old from 55 minutes on.
const MAX_AD_AGE_SECONDS := 3_300


## The first row whose condition is true gives the decision.
## [param played_msec] is the time of play of those finished runs, pauses excluded.
static func decide(
	permitted: bool,
	finished_runs: int,
	any_ad_shown: bool,
	msec_since: int,
	ready: bool,
	played_msec: int = 0
) -> Decision:
	if not permitted:
		return Decision.NO_PERMISSION
	var long_play := played_msec >= LONG_PLAY_MSEC
	if not any_ad_shown and finished_runs < FIRST_RUNS and not long_play:
		return Decision.TOO_FEW_RUNS
	if any_ad_shown and finished_runs < RUNS_BETWEEN and not long_play:
		return Decision.TOO_FEW_RUNS
	if msec_since < MIN_WAIT_MSEC:
		return Decision.TOO_SOON
	if not ready:
		return Decision.NOT_READY
	return Decision.ALLOW


## A loaded ad is usable while its age is from 0 to under 55 minutes. A negative age
## means a changed clock and counts as too old.
static func is_fresh(age_seconds: int) -> bool:
	return age_seconds >= 0 and age_seconds < MAX_AD_AGE_SECONDS
