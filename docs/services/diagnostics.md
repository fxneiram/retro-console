# Diagnostics

- **Issue:** #23
- **Requirements:** FR-DIAG-001, FR-DIAG-002, NFR-SEC-002, FR-REC-005
- **Depends on:** [data models](../architecture/data-models.md), [persistence](persistence.md), [game lifecycle](../architecture/game-lifecycle.md), [advertising](advertising.md)
- **Used by:** #36 (tests), #37 (list of stored data)

This document defines what the app counts, where each number is kept and what no local number can show. Code blocks are contract illustrations, not product code. **(H)** marks a project hypothesis.

## Purpose and limits

`Diagnostics` helps the developer to examine **one device**: did the last errors have a pattern, do ads load, are runs finished. It changes nothing in the app, is not shown to the user and never leaves the phone.

**Decision:** no analytics SDK, no upload and no screen in the MVP. Google Play and AdMob already report on the population without additional code. An analytics SDK would add data collection, consent questions and a network component, against *local-first*.

| Kind of data | Meaning | Source in the MVP |
| --- | --- | --- |
| **Local diagnostic** | Counters and errors of one installation, seen only on that device | `Diagnostics` |
| **Aggregate** | Totals and rates over many users | Google Play Console, AdMob console |
| **User-level** | The history of an identified or pseudonymous user | None. The app creates no user or installation identifier |
| **Retention** | Share of the users who installed on one day and returned *n* days later | Only an aggregate source can give it |

**Local data cannot measure D1 or D7 retention.** Retention is a property of a group of installations. One device knows only whether it was used again itself, a deleted app reports nothing, and nothing is sent that could be added up. The same holds for the average session length or the most popular game among players. The hypotheses in [vision](../product/vision.md#success-hypotheses) therefore cannot be confirmed with this component.

## Metrics

All local counters are totals since installation or the last *Erase records*.

| Metric | Definition | Trigger | Local source | Population source |
| --- | --- | --- | --- | --- |
| Session duration | Time with the app in the foreground, divided by the number of process starts that saved something | `App` reports foreground gained and lost | `foreground_seconds / processes` | None required |
| Games started | Runs that left *Ready* or began with *Restart* or *Play again*, and ended in one of the four ways below | Calculated | Sum of the four outcomes | None |
| Games completed | Runs with a valid result | **conclude** with a result | `finished` | None |
| Games abandoned | Runs that the player left from the pause screen | *Library*; *Restart* | `exited`; `restarted` | None |
| Games failed | Runs ended by an error after `start` | **conclude** without a result | `failed` | None |
| Replay frequency | *Play again* presses for each finished run | *Play again* | `replays / finished` | None |
| Game diversity | Number of games with at least one run; share of each game in all runs | Calculated | `games` | None |
| Advertising requests | Calls of `load_ad` | `AdsService` | `ads.requested` | AdMob |
| Advertising impressions | Ads that opened. AdMob's number is the one that counts for income | `ad_opened` | `ads.shown` | AdMob |
| Other ad events | Loaded, load failed, open failed, open timeout, closed | `AdsService` | `ads.*` | AdMob, in part |
| Errors | Calls of `record_error`, by code, with the 20 latest texts | The [error table](../architecture/game-lifecycle.md#errors) | `errors`, `recent` | None |
| Crashes and ANRs | The process ended or stopped answering | **Not detectable by the app** | None | Android vitals |
| D1, D7 retention | See above | | **Impossible** | See *Population sources* |

- **A run that dies with the process is not counted at all.** Detecting it would need a write at the start of each run. Android vitals reports crashes better, and a player who closes the app from the recent apps list is not an error.
- A game opened and left from *Ready* is not a run and is not counted.
- Decisions of `AdPolicy` are not counted: they follow from the runs and the ad events.

## Interface

```gdscript
class_name Diagnostics
extends RefCounted

enum RunOutcome { FINISHED, RESTARTED, EXITED, FAILED }
enum AdEvent { REQUESTED, LOADED, LOAD_FAILED, SHOWN, OPEN_FAILED, OPEN_TIMEOUT, CLOSED }

func _init(store: LocalStore, app_version: String,
		ticks_msec: Callable, unix_seconds: Callable) -> void
func set_foreground(active: bool) -> void
func run_ended(game_id: StringName, outcome: RunOutcome) -> void
func replay_chosen(game_id: StringName) -> void
func ad_event(event: AdEvent) -> void
func record_error(code: StringName, message: String) -> void
func erase_all() -> bool
```

| Method | Called by | When | Saves |
| --- | --- | --- | --- |
| `set_foreground` | `App` | With each accepted [foreground notification](../architecture/game-lifecycle.md#android-notifications). Initially true | No |
| `run_ended` | `GameSession` | `FINISHED` and `FAILED` in **conclude**; `EXITED` in **discard** by *Library* from PAUSED; `RESTARTED` before **prepare** by *Restart*. `FAILED` only if `run_started` is true | **Yes** |
| `replay_chosen` | `GameSession` | *Play again* | No |
| `ad_event` | `AdsService` | See below | No |
| `record_error` | The one recorder of each error | See the error table | **Yes**, except repetitions |
| `erase_all` | `Shell`, N12 | *Erase records* confirmed | Deletes the files |

- No method returns a stored value: the app cannot behave differently because of diagnostics.
- "No" means that the change stays in memory and is written with the next save. If the process ends first, it is lost. That is accepted; no timer or loss of foreground causes a write ([save triggers](persistence.md#save-triggers)).
- A save is one call of `write_document`. Its result is ignored, because `LocalStore` reports the failure.
- After `erase_all` counting begins again at 0, also for a run that is open at that moment, and `processes` becomes 1 with the next save.

| Ad event | Sent when |
| --- | --- |
| `REQUESTED` | `load_ad` was called |
| `LOADED`, `LOAD_FAILED` | The provider's signal arrived in LOADING |
| `SHOWN` | `ad_opened` in SHOWING |
| `OPEN_FAILED` | `ad_open_failed` in SHOWING |
| `OPEN_TIMEOUT` | The open limit ended |
| `CLOSED` | `ad_closed` in SHOWING |

### Time

Foreground time is added up with `Time.get_ticks_msec()`, from creation or the last *gained* until *lost* or a save. Whole seconds are stored; the rest stays in memory. The time after the last save of a process is lost, so the total is a lower bound.

### Repeated errors

If `code` and `message` equal those of the latest entry **and** that entry was made in this process, its `count` and the total of the code rise in memory, without a save and without a new entry. An error in every frame can therefore not fill the storage or write in every frame.

In debug builds each new entry is also written to the log with `print`. `push_error` is not used, because it would fail every test that checks an expected error.

## Stored document

`user://diagnostics.json`, version 1, written and read by the rules of [persistence](persistence.md).

```json
{
	"ads": { "closed": 5, "load_failed": 3, "loaded": 6, "open_failed": 0, "open_timeout": 0, "requested": 9, "shown": 5 },
	"errors": { "load_failed": 1 },
	"foreground_seconds": 5230,
	"games": {
		"reflex_grid": { "exited": 2, "failed": 0, "finished": 31, "replays": 24, "restarted": 4 }
	},
	"processes": 12,
	"recent": [
		{ "app": "1.0.0", "code": "load_failed", "count": 1, "message": "res://games/neon_dodge/neon_dodge.tscn", "time": 1798000000 }
	],
	"version": 1
}
```

| Field | Valid | Limit |
| --- | --- | --- |
| Every counter | Integer from 0 | Stays at 999,999,999 |
| `games` | Keys are valid identifiers | 32 entries. A new game beyond that is not counted |
| `errors` | Keys are valid identifiers | 32 entries. Others are added to `other` |
| `recent` | List, oldest first | 20 entries; the oldest is removed |
| `recent[].app` | Text, the version of the app | 16 characters |
| `recent[].message` | Text | 200 characters |
| `recent[].time` | Unix seconds, integer from 0 | |

- On loading, an invalid counter becomes 0 and an invalid entry is dropped. Nothing is reported.
- `processes` rises by 1 with the first save of each process.
- **Size:** at most 40 KiB in the worst case, calculated below; ordinary use stays under 3 KiB. The limit of `LocalStore` is 64 KiB.

| Part | Worst case |
| --- | --- |
| 20 recent errors, each character of a message written as a 6-byte escape | 20 × 1,500 bytes = 30,000 |
| 32 games, 5 counters of 9 digits, with indentation | 32 × 200 = 6,400 |
| 32 error codes; ad counters; other fields | 32 × 50 + 400 = 2,000 |
| Total | 38,400 bytes |

## Reading and erasing

| Who | Can |
| --- | --- |
| User | Erase everything with *Erase records*, or with *Clear storage* of Android. Not see it: the numbers have no use for a player, and FR-SET-002 lists no such entry |
| Developer, debug build | Read the file: `adb shell run-as com.faxavi.retroconsole cat files/diagnostics.json` |
| Developer, release build | Nothing. Android gives no access to the data of a release app |

If testers of the closed test report faults that cannot be reproduced, a *Copy report* button in *Settings* would be the smallest addition. It is outside the MVP and would need the owner's decision.

## Privacy

The document contains no name, account, identifier of the device or the advertising SDK, location, score history or text entered by the user. Error messages contain paths inside the app, codes and seeds only. `time` is stored only for errors. It is part of the [data inventory](../product/privacy-and-compliance.md#data-inventory). Nothing is transmitted, and nothing is included in Android backup.

FR-DIAG-002 is checked by a search: `HTTPRequest`, `HTTPClient`, `StreamPeer`, `PacketPeer`, `WebSocket` and other network classes do not appear outside `addons/`.

## Population sources

| Question | Source |
| --- | --- |
| Crash and ANR rate, start-up time, slow sessions | Android vitals in the Play Console. Without an SDK; only users who installed from Google Play and share usage data; hidden if there are too few |
| Ad requests, impressions, income | AdMob console |
| Installs, removals, returning users | Play Console statistics |

**Verified, 2026-12-22:** the row about Android vitals. ([Android vitals](https://developer.android.com/google/play/vitals)) **Not verified:** the exact reports of AdMob and of the Play Console statistics, in particular whether they show D1 and D7 retention for an app of this size. This is checked when the accounts exist ([release checklist](../android/release-process.md#e-afterwards)). Until then no retention target is set.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| A scripted session: two finished runs with one *Play again*, one restart, one exit, one failure, one ad. Every counter has the expected value after a new start | Scene | FR-DIAG-001 |
| *Failed* before `start` counts no run | Scene | FR-DIAG-001 |
| 3 s in the foreground, 10 s in the background, 2 s in the foreground, then a save: 5 s | Unit, fake clock | FR-DIAG-001 |
| 1,000 different errors: 20 entries, total 1,000 | Unit | FR-DIAG-001 |
| The same error 1,000 times: one entry, one write | Unit | FR-DIAG-001 |
| Worst-case document: 32 games, 32 codes, messages of 200 control characters: less than 40 KiB | Unit | FR-DIAG-001 |
| Each field replaced by a wrong type: only that field is lost | Unit | FR-DIAG-001 |
| `erase_all` during an open run: files deleted; the next save contains only what followed | Unit | FR-REC-005 |
| No network class in the app's own code; no public method returns a stored value | Automated search | FR-DIAG-002 |

A model of the worst case, written with another JSON library, gave 35,903 bytes. The engine's `JSON.stringify` was not tried; the worst-case test proves the limit.
