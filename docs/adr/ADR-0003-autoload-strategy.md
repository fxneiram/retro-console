# ADR-0003: No Autoloads; one composition root injects dependencies

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #11
- **Requirements:** FR-REC-004, FR-ADS-006, FR-GAME-008, NFR-MAINT-001, NFR-MAINT-002

## Context

Settings, records, audio and ad state must survive every change between the library and a game. Godot offers Autoloads for this. The charter forbids turning each manager into a global singleton, and games must not reach records or ads.

## Problem

Which components need global lifetime, and how does everything else obtain what it depends on?

## Verified facts (2026-12-22, Godot 4.7 documentation and 4.7.2 source)

- Autoloads are nodes added to the root before the main scene, in the listed order. They are not freed when the scene is changed with `change_scene_to_file`.
- An enabled Autoload is available by name to every script. The documentation names global state and global access as costs, because any code can then cause a fault.
- The same guide accepts Autoloads for broad systems that manage only their own data.
- The scene organization guide recommends designing scenes without external dependencies, letting a parent provide them when needed, and using a "Main" node whose children are swapped. It describes changing scenes manually as giving full control.
- Removing an Autoload at runtime crashes the engine.

## Options considered

### A. One Autoload per manager
- Advantages: common in tutorials; no wiring; scenes run alone with F6.
- Disadvantages: games could reach records and ads by name, so FR-REC-004 and FR-ADS-006 would rest on discipline; hidden dependencies; tests share global state.

### B. One Autoload acting as a service locator
- Advantages: a single global; little wiring.
- Disadvantages: the same open access through one name, and it tends to become a God Object.

### C. No Autoloads; the main scene owns the services and injects them
- Advantages: dependencies are visible and replaceable by fakes; a game can reach only what it is given; initialization order is written in one place.
- Disadvantages: dependencies must be passed explicitly; a scene run alone with F6 lacks its services.

## Decision

Option C.

1. The project defines **zero** application Autoloads.
2. The main scene, `App`, is the composition root. It lives for the whole process, creates every service, and is never replaced. `SceneTree.change_scene_to_*` and `reload_current_scene` are not used; screens and games are swapped as descendants of `App`.
3. A component that needs something receives it through a typed `setup(...)` method, called **after instantiation and before `add_child`**. `setup` only stores references, because child nodes and `@onready` values are not available yet.
4. Dependencies point downward. A child informs its parent with signals and never looks up an ancestor, `/root` or a group to find a service.
5. A game receives only the narrow object defined in #13. That object never contains the records, ads, storage or diagnostics services.
6. Mutable `static var` state is forbidden, because it is a global under another name. Constants and pure static functions are allowed.
7. Engine singletons may be used directly, with two exceptions injected for tests: the clock and the random source (#26). Only the component that owns a concern changes its engine singleton, for example only the audio service changes `AudioServer`.

### Exception for third-party plugins

If the chosen ad plugin can work only through its own Autoload, that one is allowed. Only the ad provider component may refer to it. #21 checks whether this applies.

## Rationale

`App` lives exactly as long as an Autoload would, so nothing is lost by not using one. In return, the rule that games cannot touch records or ads follows from the structure. The wiring cost is small: there are eight services and few consumers.

## Consequences

- `App.tscn` contains only empty containers. Godot calls `_ready` on children before their parent, so a screen placed statically in it would run before the services exist. `App` therefore creates the first screen in code.
- The owned services and their order are listed in [component responsibilities](../architecture/component-responsibilities.md).
- #12 defines the containers and the screens; #13 defines what a game receives.

## Risks

- **`App` grows into a God Object.** Limit: `App` creates, connects and forwards lifecycle notifications. It has no rules about scores, ads, audio or navigation. Crossing that limit requires a new ADR.
- **Long parameter lists.** If a `setup` needs more than four services, the component probably does too much; review its responsibility before adding a parameter object.
- **A missing `setup` call.** Each component asserts its dependencies in `_ready`, so the fault appears in tests and debug builds.

## Validation requirements

- Automated check: the project settings contain no `[autoload]` entry other than the permitted plugin.
- Automated check: no file under the games directory references a service class.
- Scene test: `App` starts with fake services and reaches the library.

## Sources

- https://github.com/godotengine/godot-docs/blob/4.7/tutorials/scripting/singletons_autoload.rst
- https://github.com/godotengine/godot-docs/blob/4.7/tutorials/best_practices/autoloads_versus_regular_nodes.rst
- https://github.com/godotengine/godot-docs/blob/4.7/tutorials/best_practices/scene_organization.rst
- https://github.com/godotengine/godot/blob/4.7.2-stable/main/main.cpp (Autoload loading)
