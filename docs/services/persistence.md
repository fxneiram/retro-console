# Local persistence

- **Issue:** #20
- **Decision:** [ADR-0008](../adr/ADR-0008-persistence-format.md)
- **Depends on:** [data models](../architecture/data-models.md), [component responsibilities](../architecture/component-responsibilities.md)
- **Used by:** #23 (contents of `diagnostics`), #32 (backup setting), #36 (tests), #37 (list of stored data)

Fields, ranges and defaults are in the data models and are not repeated here. This document defines the files, how they are written, and what happens when they are damaged. Code blocks are contract illustrations, not product code. **(H)** marks a project hypothesis.

## Files

| Document | Main file | Written by | Version |
| --- | --- | --- | --- |
| `settings` | `user://settings.json` | `Settings` | 1 |
| `records` | `user://records.json` | `Records` | 1 |
| `diagnostics` | `user://diagnostics.json` | `Diagnostics` | 1 ([contents](diagnostics.md#stored-document)) |

Each may have two companions: `<name>.json.tmp`, the copy being written, and `<name>.json.bak`, the previous version.

- On Android `user://` is the internal storage of the app. It needs no permission, other apps cannot read it, and Android deletes it with *Clear storage* or on uninstall.
- Encoding is UTF-8. Text is made with `JSON.stringify(data, "\t")`.
- A file over 64 KiB is treated as damaged without being parsed. No document may approach that size; `diagnostics` stays [below 40 KiB](diagnostics.md#stored-document).
- **The app takes no part in Android backup:** the export option `user_data_backup/allow` stays [false](../android/configuration.md#common-values), in line with "no cloud persistence". Some manufacturers still copy app data directly to a new phone. That is harmless: the data stays with the user and is validated like any other.

### Sample data

`settings.json`

```json
{
	"effects_level": 8,
	"language": "auto",
	"music_level": 6,
	"screen_effects": "full",
	"version": 1
}
```

`records.json`

```json
{
	"best": {
		"number_merge": 20480,
		"reflex_grid": 4120
	},
	"version": 1
}
```

A game without a record has no entry. The files do not exist until the first value is saved.

## `LocalStore`

```gdscript
class_name LocalStore
extends RefCounted

signal failed(document: StringName, error: GameError)

func _init(directory: String) -> void                          # "user://"; tests pass another one
func read_document(document: StringName, version: int) -> Dictionary
func write_document(document: StringName, data: Dictionary) -> bool
func erase_document(document: StringName) -> bool
func is_at_risk(document: StringName) -> bool
func reported_failures() -> Array[GameError]

static func is_integer(value: Variant) -> bool
```

| Member | Contract |
| --- | --- |
| `read_document` | Returns the first usable copy, or an empty dictionary: the owner then uses its defaults. `version` is the newest version the owner understands. Called once per document, at start-up |
| `write_document` | Adds nothing to `data`, which already contains `version`. True only when the new main file is in place |
| `erase_document` | Deletes all copies. True when none is left |
| `is_at_risk` | True once a write of this document failed, no copy of an existing document was usable, or the document is locked. Never returns to false in the same process |
| `failed` | Emitted as the last action of a call, **once per process for each document and code** |
| `reported_failures` | The errors emitted so far, at most six |
| `is_integer` | True for `TYPE_INT`, and for `TYPE_FLOAT` that is finite and has no fractional part. Shared by the owners of the data |

For each document it keeps two flags: `main_is_good`, meaning that the main file may become the backup, and `locked`, meaning that the file belongs to a newer app version.

All calls are synchronous and run on the main thread. A complete write took 0.4 ms (median) and 1.8 ms (maximum of 200) in the experiment on a computer; the target on the reference device is 8 ms or less (H), because no write happens during active play.

### Who hears about a failure

| Listener | Action |
| --- | --- |
| `App` | After creating `Diagnostics` it records every error of `reported_failures()`, then connects `failed` and records later ones |
| `Shell` | When it is created and on each `failed`, it checks `is_at_risk` for `settings` and `records`. If either is true, the notice ES-06 becomes pending, once per process |

- A failure of `diagnostics` alone is not shown, because it costs the player nothing.
- Recording a failure writes `diagnostics`, which may fail too. The rule *once per document and code* ends that chain.

## Reading

A copy is **usable** when it can be read, is at most 64 KiB, parses with `JSON.parse`, is a dictionary and has a `version` that is an integer of 1 or more.

`read_document` examines the main file, then `.tmp`, then `.bak`, and stops at the first usable copy:

1. **Its version is newer than `version`:** lock the document, mark it at risk, report `storage_read`, return an empty dictionary.
2. **It is the main file:** set `main_is_good`; return it.
3. **It is `.tmp`:** rename it to the main file at once, because the next write reuses that name. If this succeeds, set `main_is_good`. Return it.
4. **It is `.bak`:** leave it where it is. `main_is_good` stays false. Return it.

A usable `.tmp` is always newer than the backup, because a completed write leaves no `.tmp` behind.

| Situation on disk | Data used | Reported | Notice |
| --- | --- | --- | --- |
| **Missing:** no copy at all | Defaults | Nothing; this is the first launch | No |
| **Normal:** main usable | Main | Nothing | No |
| **Partial write:** main usable, `.tmp` present, whole or not | Main; `.tmp` is overwritten later | Nothing | No |
| **Interrupted between the renames:** main missing, `.tmp` usable | `.tmp` | Nothing | No |
| **Corrupt or partial main,** another copy usable | That copy, at most one save older | `storage_read` | No |
| **Main missing,** only `.bak` usable | `.bak` | `storage_read` | No |
| **All existing copies unusable** | Defaults | `storage_read` | Yes |
| **Newer version** | Defaults, in memory; the files stay untouched | `storage_read` | Yes |
| **Usable document with an invalid value** | The document; the owner replaces or drops only that value | Nothing | No |

`message` names the document and the situation, for example `records: used bak`.

**Newer version.** Google Play never installs an older version over a newer one, so this happens only with a manual downgrade or copied data. The document stays locked for the whole process: every write fails, and the user has been told. Overwriting it would destroy data that the newer app can read. *Erase records* removes the lock of `records`, because the user asked for exactly that.

## Writing

`write_document` performs these steps in order. The first failure ends it: it marks the document at risk, reports `storage_write` and returns false. Nothing is retried; the next change writes the whole document again.

| Step | Action | If the process dies during or after this step |
| --- | --- | --- |
| 1 | If locked, fail | |
| 2 | Convert `data` to text | Main unchanged |
| 3 | Write the text to `.tmp` and close it | Main unchanged; a partial `.tmp` is not used |
| 4 | **Verify:** read `.tmp` back and compare it with the text. If different, delete `.tmp` and fail | Main unchanged |
| 5 | If `main_is_good`: rename main to `.bak`, replacing the older backup, and clear `main_is_good` | Main missing; `.tmp` is used: the **new** data |
| 6 | Rename `.tmp` to main; set `main_is_good` | The new data |

- Step 4 is the only reliable detection of a full disk; the return value of `store_string` is not.
- Step 5 is skipped when main is damaged, so that a bad file never replaces a good backup.
- The renames use `DirAccess.open(directory)` and its `rename` method. The static `DirAccess.rename_absolute` takes a different path on Android, through Java.
- **What is guaranteed.** Ending the process at any point leaves either the old or the new document. A loss of power or a system crash shortly after a write can damage the new file; then the backup gives the previous version.

## Save triggers

Data is written when it changes and at no other moment. No timer, loss of foreground or shutdown saves anything.

| Trigger | Document | Writes |
| --- | --- | --- |
| A setting receives a different valid value; each step of a level counts | `settings` | 1 |
| A finished run sets a new record, before *Result* appears | `records` | 1 |
| A started run ends in any way, or a new error is recorded | `diagnostics` | 1 ([diagnostics](diagnostics.md#interface)) |
| *Erase records* confirmed | `records`, `diagnostics` | Files deleted |

Not saved: values repaired at start-up, a migration by itself, and a finished run without a new record.

The documents are independent. No rule compares one with another, so an interruption between two of them cannot create a contradiction.

## Reset

| Action | Effect |
| --- | --- |
| *Erase records* (UF-09) | `Records.erase_all()`, then `Diagnostics.erase_all()`. Settings are kept |
| Settings | No reset in the MVP. Each has a visible control |
| Android *Clear storage*, uninstall | Everything is deleted by Android. The next start is a first launch |

`erase_all()` empties the memory and then calls `erase_document`, which deletes `.tmp`, `.bak` and the main file, **in that order**, and then clears `main_is_good` and `locked`.

- The order matters: if it is interrupted, the main file is still there and nothing old can reappear from a backup later.
- Deleting works on a full disk, where writing an empty document would fail.
- If a file cannot be deleted, it reports `storage_write` and returns false without marking the document at risk, because the user sees TX-09 instead of ES-06.

## Versions and migration

1. The version rises only when an older app would misread the document ([data models](../architecture/data-models.md#stored-documents-and-versions)).
2. The owner has one private function for each step, from version *n* to *n + 1*. It takes and returns a `Dictionary`, uses nothing else, and assumes no field: a missing or invalid one is passed on unchanged for validation.
3. On loading: read, apply the steps in order until the current version, validate, use.
4. The result stays in memory until the next change. Until then each start repeats the migration, with the same result. The old file becomes the backup at that write.
5. Every step stays in the code for good, because a user can skip any number of updates.
6. Unknown fields are dropped at the next write. The exception is unknown game IDs in `best`, which are kept.

### Example

Hypothetical and not planned: version 2 of `settings` stores levels from 0 to 100 instead of 0 to 10. An older app would reject 60, so the version rises.

```text
# Pseudocode: contract illustration, not product code
_migrate_1_to_2(data):
    for key in ["music_level", "effects_level"]:
        if LocalStore.is_integer(data.get(key)):
            data[key] = data[key] * 10
    data["version"] = 2
    return data
```

| Stored, version 1 | After migration | After validation |
| --- | --- | --- |
| `"music_level": 6` | 60 | 60 |
| `"effects_level": "loud"` | `"loud"` | Default |
| `"language": "es"` | `"es"` | `es` |

## Validation

Each unit test uses its own temporary directory and prepares the files by hand, so no process has to be killed.

| Check | Method | Requirement |
| --- | --- | --- |
| Every row of the reading table, with the data, the report and `is_at_risk` | Unit | FR-ERR-002, FR-SET-004 |
| The files as left after each writing step, then a new `LocalStore`: old or new data, never defaults | Unit | FR-REC-001 |
| Damaged main and good backup, then one write: the backup is still good | Unit | FR-REC-001 |
| Truncate a document at every length: never accepted | Unit | FR-REC-001 |
| Directory that does not exist: writes fail once in the report, values stay in memory | Unit | FR-ERR-002 |
| Newer version: files identical after a failed write; *Erase records* unlocks | Unit | FR-ERR-002, FR-REC-005 |
| Erase with all three copies present, then a new start: no record; settings unchanged | Unit | FR-REC-005 |
| Failing `diagnostics` file: recording an error ends, and no notice is shown | Unit, Scene | FR-ERR-002 |
| A failure during start-up is recorded and shown once in the library | Scene | FR-ERR-002 |
| Migration of a sample file of every earlier version | Unit | FR-SET-003, FR-REC-001 |
| Set a record, end the process from Android while *Result* is visible, start again | Device | FR-REC-001 |
| Only the listed files exist besides those of the engine | Review | NFR-SEC-002 |

## Verified facts (2026-12-22)

- On Android the engine uses the plain Unix file and directory classes for `user://`, whose `rename` is the system call and replaces an existing file. `rename_absolute` always uses the class for the whole file system, which is a Java one on Android. ([os_android.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/os_android.cpp), [dir_access_unix.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/unix/dir_access_unix.cpp), [dir_access.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/io/dir_access.cpp))
- The data directory is `getFilesDir()`. ([GodotIO.java](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotIO.java)) Internal app storage needs no permission, is closed to other apps and is removed on uninstall. ([Android](https://developer.android.com/training/data-storage))
- `user_data_backup/allow` is false by default. ([export plugin](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/export/export_plugin.cpp)) With backup disabled, some manufacturers still transfer the data directly between devices. ([Android 12](https://developer.android.com/about/versions/12/behavior-changes-12))
- The ext4 file system by default writes the data of a file before a rename that replaces another file, which avoids empty files after a crash. ([Linux kernel](https://docs.kernel.org/admin-guide/ext4.html))

**Assumption:** other file systems used by phones, such as F2FS, may not give that protection. In step 6 the main name is free, so not even ext4's rule necessarily applies. The backup exists for this reason.

### Experiment

A disposable project outside this repository, on the official Godot 4.7.2 Linux build without a display. It is not product code.

| Test | Result |
| --- | --- |
| 81 truncated versions of a JSON document | None accepted |
| Empty file, 100 zero bytes, text after the closing brace | All rejected |
| `1e999` as a number | Accepted as infinity; `is_integer` must reject it |
| 56 truncated versions of a `ConfigFile` | 46 accepted |
| `Object(...)` with a script in a `ConfigFile`; script inside a `.tres` | Both ran the script |
| `DirAccess.rename` onto an existing file | Replaced it |
| Full disk | `store_string` true, `get_error` OK, 0 bytes read back |
| 200 complete writes | Median 0.4 ms, maximum 1.8 ms |

The reading and writing rules were also checked with a small model that stops the process, or makes one operation fail, at every step from twelve starting states, followed by a second interrupted write: 3,330 cases. Each ended with the old or the new data. The model also damaged the newest file after a completed write; the previous data was always recovered.
