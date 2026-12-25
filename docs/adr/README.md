# Architecture Decision Records

Statuses: **Proposed** (not yet binding), **Accepted**, **Superseded**. New records copy [the template](ADR-XXXX-template.md) and take the next free number.

| ID | Title | Status |
| --- | --- | --- |
| [ADR-0001](ADR-0001-godot-version.md) | Pin the engine to Godot 4.7.2 | Accepted |
| [ADR-0002](ADR-0002-ad-provider.md) | AdMob through the Poing Studios plugin | Accepted; confirmed on the device |
| [ADR-0003](ADR-0003-autoload-strategy.md) | No Autoloads; one composition root injects dependencies | Accepted |
| [ADR-0004](ADR-0004-scene-architecture.md) | Persistent shell with owned, swapped screens | Accepted |
| [ADR-0005](ADR-0005-game-contract.md) | Games extend one abstract class; one instance per run | Accepted |
| [ADR-0006](ADR-0006-game-registration.md) | An explicit list of definition files registers the games | Accepted |
| [ADR-0007](ADR-0007-game-loading.md) | Threaded loading of one game scene, released with its session | Accepted |
| [ADR-0008](ADR-0008-persistence-format.md) | JSON documents, replaced by rename with one backup | Accepted |
| [ADR-0009](ADR-0009-ad-placement-and-abstraction.md) | One ad position before the result, behind a replaceable provider | Accepted |
| [ADR-0010](ADR-0010-deterministic-rules.md) | Fixed step and integer rules in every game | Accepted |
| [ADR-0011](ADR-0011-test-framework.md) | GUT for automated tests, with hand-written fakes | Accepted; first-run checks pending |
| [ADR-0012](ADR-0012-android-build.md) | Five export presets, a generated Gradle project and an exact permission list | Accepted; export confirmed, presets pending |
| [ADR-0013](ADR-0013-screen-effects-and-renderer.md) | Compatibility renderer and one static overlay for the CRT effects | Accepted; speed on the device pending |
| [ADR-0014](ADR-0014-input-handling.md) | Touch through the interface of the engine, without an input manager | Accepted |
