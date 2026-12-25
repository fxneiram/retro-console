# ADR-0008: JSON documents, replaced by rename with one backup

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #20
- **Requirements:** FR-REC-001, FR-REC-005, FR-SET-003, FR-SET-004, FR-ERR-002, NFR-SEC-002

## Context

The app stores three small documents: settings, records and diagnostics ([data models](../architecture/data-models.md#stored-documents-and-versions)). Together they hold a few hundred bytes to a few kilobytes. Android may end the process at any moment.

## Problem

Which file format is used, and how is a file replaced so that an interruption never costs both the old and the new data?

## Verified facts (2026-12-22, Godot 4.7.2)

"Observed" means seen in a disposable project on the official Linux build; see [the experiment](../services/persistence.md#experiment).

- `JSON.parse` produces only basic values: null, boolean, number, text, array and dictionary. ([JSON](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/JSON.xml))
- `ConfigFile` text can contain `Object(...)` and `Resource(...)`, which the parser creates. ([variant_parser.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/core/variant/variant_parser.cpp)) Observed: parsing one line ran a script from `user://`.
- A `.tres` file can contain a script. Observed: loading it ran the script.
- Observed: of the 81 truncated versions of a JSON document, none was accepted. Of the 56 truncated versions of a `ConfigFile` with the same data, 46 were accepted without an error.
- `FileAccess.flush` and `close` call `fflush` and `fclose`; the engine does not call `fsync`. ([file_access_unix.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/unix/file_access_unix.cpp))
- Observed: on a full disk `store_string` returned true and `get_error` returned OK, but the file was empty.

## Options considered

### File format

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. JSON** | Cannot create objects or run code; a truncated file is always detected; readable | Every number is read as `float`, so integers need a check |
| B. `ConfigFile` | Keeps integers; little code | Can create objects and run a script; most truncated files look valid |
| C. `Resource` (`.tres`, `.res`) | Typed; saved with one call | Can run code from a changed file; the file depends on class names and script paths of the app |

### Writing

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| Overwrite the file | One step | An interruption leaves a partial file and no old one |
| Temporary file, then rename | The old or the new file always exists after process death | After a power loss the new file may be empty, because the engine cannot force data to the disk |
| **Temporary file, verify, keep the old file as backup, rename** | Also survives that case with the previous version | Up to three files per document |
| As above, but copy the old file to the backup | The main file never goes missing | The backup is new, unforced data too, so a power loss could damage both; a rename leaves its data untouched on the disk |
| Android `AtomicFile` through `JavaClassWrapper` | Forces data to the disk | A second code path that cannot be tested on a desktop, to protect a high score |
| Database (SQLite) | Full transactions | A plugin, for fewer than a hundred values |

## Decision

1. **JSON**, one file per document.
2. A write goes to a temporary file, is **read back and compared**, and replaces the main file by rename. The previous main file becomes the backup.
3. Reading tries the main file, then the temporary one, then the backup.
4. A document of a newer version is neither used nor overwritten.

The exact steps are in [persistence](../services/persistence.md).

## Rationale

JSON is the only one of the three that is safe with a changed file and detects a truncated one. The integer check is one small function. Reading back is required because the engine does not report a full disk. The backup replaces the missing `fsync` at the cost of one rename.

## Consequences

- `LocalStore` contains all file operations. `Settings`, `Records` and `Diagnostics` convert between typed values and a `Dictionary`.
- `ResourceLoader`, `ConfigFile`, `str_to_var` and `FileAccess.get_var` are never used on files in `user://`.
- The data is plain text and the player can change it on a rooted device. That is accepted: records are local and compared with nobody.
- Damage that is still valid JSON, such as one changed digit, is not detected. A checksum is not worth its cost here; the ranges in the data models limit the effect.

## Risks

- **Power loss just after two quick writes** may damage both the main file and the backup. The document then starts from its defaults. Only settings are written in quick succession.
- **Android behaviour is mostly derived from source code.** Observed in #3: `rename` replaces an existing file in `user://`. The rest is repeated in the first device test.

## Validation requirements

- Unit tests for every row of the recovery table and every interrupted write step.
- Automated search: the forbidden calls above do not appear outside tests.
- Device: end the process while *Result* is visible; the record is present afterwards.
