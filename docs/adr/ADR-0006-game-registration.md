# ADR-0006: An explicit list of definition files registers the games

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #15
- **Requirements:** FR-LIB-001, FR-LIB-005, FR-ERR-003, NFR-MAINT-001, NFR-PERF-002

## Context

The library shows five games in a fixed order without loading them. A sixth must need only its own folder, its texts and one registry entry. One broken entry may not affect the others.

## Problem

How does the app learn which games exist and what to show about each?

## Verified facts (2026-12-22, Godot 4.7.2)

- By default, export converts text scenes and resources to binary files and adds a `.remap` file for each. ([ProjectSettings](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/ProjectSettings.xml), [export platform](https://github.com/godotengine/godot/blob/4.7.2-stable/editor/export/editor_export_platform.cpp)) In our exported package `DirAccess` listed `a.tscn.remap` and no `a.tscn`, while `ResourceLoader.list_directory` gave the original names.
- The order returned by `ResourceLoader.list_directory` is not deterministic. ([ResourceLoader](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/ResourceLoader.xml))
- A resource that refers to a definition with a missing dependency **failed to load as a whole** when run from the project. From an exported package it loaded, with the missing field null.
- `preload` loads its target together with the script that contains it. ([@GDScript](https://github.com/godotengine/godot/blob/4.7.2-stable/modules/gdscript/doc_classes/%40GDScript.xml))

The observations come from [our experiment](../architecture/game-loading.md#experiment).

## Options considered

| Mechanism (charter domain C) | Advantages | Disadvantages |
| --- | --- | --- |
| **Static registration:** all metadata in code | One file; no loading | Every game edits a shared file at length; icons need `preload` |
| **Resource-based registration:** one `.tres` holding an `Array[GameDefinition]` | Typed; editable in the inspector | One broken definition can make the whole list fail, against FR-LIB-005; behaviour differs between project and package |
| **Explicit registry:** a constant list of paths, one definition file per game | Each file loads and fails alone; explicit order; one line per game | A path is text, so a test must check it |
| **Resource preloading:** `preload` of definitions or scenes | Errors appear when the script is parsed | Scenes would all be in memory; one bad file breaks the script that lists them |
| **Runtime loading:** scan the games folder | No list to edit | Order must come from elsewhere; an unfinished game ships by accident; depends on how export renames files |

## Decision

The explicit registry, with each game's data in its own `GameDefinition` resource.

1. `GameList` is a script with one constant, `DEFINITION_PATHS: Array[String]`. Its order is the order of the library.
2. At start-up `App` passes the list to `GameRegistry`, which loads each file with `ResourceLoader.load`, validates it and keeps the valid ones.
3. A definition names its scene by path and never refers to it as a resource.
4. `GameRegistry` is a `RefCounted` object, not a `Resource` as first planned: it holds validated run-time state, and nothing needs to be saved.

Details are in [game loading](../architecture/game-loading.md#registration).

## Rationale

It is the only option in which a broken game stays isolated, the order is explicit and adding a game is one line. The list is code without logic, so it cannot fail at run time.

## Consequences

- The path is a string, so the exporter does not see it as a dependency. The export preset must use *Export all resources in the project* ([configuration](../android/configuration.md#common-values)).
- Definitions and icons of all games stay in memory. Five small files are acceptable; anything heavier belongs in the scene.
- Tests pass their own list to `GameRegistry`.

## Risks

- **A wrong path or an incomplete definition ships.** An excluded game is only recorded at run time, so an automated test requires every listed entry to be valid, in the project and in an exported package.

## Validation requirements

- Unit: a list with valid, missing, incomplete and duplicated entries.
- Automated check: no definition has a `.tscn` file among its dependencies.
- Review for NFR-MAINT-001: a test game is added with changes only in its folder, its texts and `GameList`.
