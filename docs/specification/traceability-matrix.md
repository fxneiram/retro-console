# Traceability matrix

- **Issue:** #39
- **Sources:** [requirements](../product/requirements.md), [acceptance matrix](../testing/acceptance-matrix.md), [test cases](../testing/test-cases.md), [component responsibilities](../architecture/component-responsibilities.md)
- **Generated** by a script from those sources on 2026-12-25 and checked by it. A change to a requirement, a test or a component changes this table in the same commit.

Each row links one requirement to the five items of section 11 of the [charter](agent-charter.md): issue, documents, component, acceptance criterion with its verification method, and tests.

- **Issues:** #4 defines every requirement; the others specify how. Issues that only consumed a requirement are not listed.
- **Documents:** the documents of those issues, then every other document that names the requirement. ADRs come last.
- **Component:** the component that must satisfy the requirement, from [component responsibilities](../architecture/component-responsibilities.md). *Build* means export configuration, not a runtime component.
- **Criterion:** the acceptance criterion is in the requirement's row, in the area linked; *Verify* repeats its method.
- **Tests:** copied from the [acceptance matrix](../testing/acceptance-matrix.md). A requirement is accepted when all of them pass on the same version. FW-01 to FW-09 test the tools and are in no row.
- **Priority:** C critical, H high, M medium.

## Checks

Run on 2026-12-26 against commit `e92431c`:

| Check | Result |
| --- | --- |
| Requirements | 82, of which 39 critical; none withdrawn |
| Requirement without issue, document, component, criterion or test | **None** |
| Test named in the matrix but not defined | **None** |
| Test defined but used by no requirement (orphan) | **None**, apart from FW-01 to FW-09 by design |
| Duplicate test IDs | **None** among 303 IDs |
| Document that serves no requirement | **None**. Rules, progress and index documents are excluded by design |
| Internal links and anchors in `docs/` | **All resolve** |

## NAV: navigation

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-NAV-001 | C | #4, #12 | [scene-architecture](../architecture/scene-architecture.md), [configuration](../android/configuration.md), [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [ADR-0004-scene-architecture](../adr/ADR-0004-scene-architecture.md) | GameSession, PauseScreen, ResultScreen | [criterion](../product/requirements.md#nav-navigation) · Scene | TC-NAV-02, TC-NAV-03, TC-SES-14 | None |
| FR-NAV-002 | C | #4, #5, #16 | [user-flows](../product/user-flows.md), [game-lifecycle](../architecture/game-lifecycle.md), [configuration](../android/configuration.md), [scene-architecture](../architecture/scene-architecture.md), [ADR-0004-scene-architecture](../adr/ADR-0004-scene-architecture.md) | Shell (routes Back), receiving screen or GameSession | [criterion](../product/requirements.md#nav-navigation) · Scene, Device | TC-NAV-04, TC-NAV-06 | DV-06 |
| FR-NAV-003 | C | #4, #16 | [game-lifecycle](../architecture/game-lifecycle.md), [interactions](../design/interactions.md), [user-flows](../product/user-flows.md) | GameSession | [criterion](../product/requirements.md#nav-navigation) · Scene | TC-NAV-05, TC-NAV-06 | DV-06 |
| FR-NAV-004 | H | #4, #16, #32 | [game-lifecycle](../architecture/game-lifecycle.md), [configuration](../android/configuration.md), [permissions](../android/permissions.md), [user-flows](../product/user-flows.md), [ADR-0012-android-build](../adr/ADR-0012-android-build.md) | Shell, App | [criterion](../product/requirements.md#nav-navigation) · Device | TC-NAV-12 | DV-07 |
| FR-NAV-005 | C | #4, #12 | [scene-architecture](../architecture/scene-architecture.md), [contracts](../architecture/contracts.md), [game-loading](../architecture/game-loading.md), [user-flows](../product/user-flows.md), [ADR-0004-scene-architecture](../adr/ADR-0004-scene-architecture.md), [ADR-0007-game-loading](../adr/ADR-0007-game-loading.md), [ADR-0014-input-handling](../adr/ADR-0014-input-handling.md) | Shell, GameLoader | [criterion](../product/requirements.md#nav-navigation) · Scene | TC-NAV-07, TC-NAV-08, TC-NAV-09 | DV-02 |

## LIB: library

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-LIB-001 | C | #4, #15 | [game-loading](../architecture/game-loading.md), [project-structure](../architecture/project-structure.md), [scene-architecture](../architecture/scene-architecture.md), [user-flows](../product/user-flows.md), [ADR-0006-game-registration](../adr/ADR-0006-game-registration.md), [ADR-0007-game-loading](../adr/ADR-0007-game-loading.md) | LibraryScreen, GameRegistry | [criterion](../product/requirements.md#lib-library) · Scene | TC-LIB-01, TC-LIB-02, TC-NAV-01, TC-CHK-19 | RV-03 |
| FR-LIB-002 | H | #4, #6 | [screens](../design/screens.md), [user-flows](../product/user-flows.md) | LibraryScreen, Records | [criterion](../product/requirements.md#lib-library) · Scene | TC-LIB-02 | None |
| FR-LIB-003 | H | #4, #6 | [screens](../design/screens.md), [interactions](../design/interactions.md), [user-flows](../product/user-flows.md) | LibraryScreen, ReadyScreen | [criterion](../product/requirements.md#lib-library) · Scene | TC-LIB-03 | None |
| FR-LIB-004 | M | #4, #6 | [screens](../design/screens.md), [user-flows](../product/user-flows.md) | Shell, LibraryScreen | [criterion](../product/requirements.md#lib-library) · Scene | TC-LIB-04 | None |
| FR-LIB-005 | H | #4, #15 | [game-loading](../architecture/game-loading.md), [component-responsibilities](../architecture/component-responsibilities.md), [data-models](../architecture/data-models.md), [user-flows](../product/user-flows.md), [ADR-0006-game-registration](../adr/ADR-0006-game-registration.md), [ADR-0007-game-loading](../adr/ADR-0007-game-loading.md) | GameRegistry, Diagnostics | [criterion](../product/requirements.md#lib-library) · Scene | TC-LIB-05, TC-LIB-06 | None |

## GAME: playing

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-GAME-001 | C | #4, #27, #28, #29, #30, #31 | [reflex-grid](../games/reflex-grid.md), [memory-grid](../games/memory-grid.md), [pixel-runner](../games/pixel-runner.md), [number-merge](../games/number-merge.md), [neon-dodge](../games/neon-dodge.md), [common-rules](../games/common-rules.md) | The five games (MiniGame views and rules) | [criterion](../product/requirements.md#game-playing) · Unit, Scene | TC-LIB-01, TC-RUL-05, RG-01 to RG-15, MG-01 to MG-17, PR-01 to PR-18, NM-01 to NM-17, ND-01 to ND-18 | None |
| FR-GAME-002 | H | #4, #13 | [contracts](../architecture/contracts.md), [game-lifecycle](../architecture/game-lifecycle.md), [memory-grid](../games/memory-grid.md), [neon-dodge](../games/neon-dodge.md), [number-merge](../games/number-merge.md), [pixel-runner](../games/pixel-runner.md), [reflex-grid](../games/reflex-grid.md), [user-flows](../product/user-flows.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | ReadyScreen, GameSession | [criterion](../product/requirements.md#game-playing) · Scene | TC-SES-01, TC-LOC-05, CT-03 | RV-16 |
| FR-GAME-003 | C | #4, #13 | [contracts](../architecture/contracts.md), [game-lifecycle](../architecture/game-lifecycle.md), [common-rules](../games/common-rules.md), [user-flows](../product/user-flows.md), [ADR-0010-deterministic-rules](../adr/ADR-0010-deterministic-rules.md), [ADR-0014-input-handling](../adr/ADR-0014-input-handling.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | GameSession, PauseScreen | [criterion](../product/requirements.md#game-playing) · Unit, Scene | TC-SES-02, TC-SES-03, TC-NAV-05, TC-RUL-02, CT-10, MG-17, PR-17, NM-17, ND-18 | None |
| FR-GAME-004 | C | #4, #6 | [screens](../design/screens.md), [user-flows](../product/user-flows.md) | PauseScreen, GameSession | [criterion](../product/requirements.md#game-playing) · Scene | TC-SES-04 | None |
| FR-GAME-005 | H | #4, #13 | [contracts](../architecture/contracts.md), [game-lifecycle](../architecture/game-lifecycle.md), [interactions](../design/interactions.md), [user-flows](../product/user-flows.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | CountdownView, GameSession | [criterion](../product/requirements.md#game-playing) · Scene | TC-SES-05, TC-SES-06, CT-11 | None |
| FR-GAME-006 | C | #4, #6 | [screens](../design/screens.md), [game-lifecycle](../architecture/game-lifecycle.md), [common-rules](../games/common-rules.md), [user-flows](../product/user-flows.md) | ResultScreen, GameSession | [criterion](../product/requirements.md#game-playing) · Scene | TC-SES-07, TC-SES-08, TC-RUL-04, CT-07, CT-08 | None |
| FR-GAME-007 | H | #4, #13 | [contracts](../architecture/contracts.md), [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | GameSession | [criterion](../product/requirements.md#game-playing) · Scene | TC-SES-10, TC-ADS-09 | None |
| FR-GAME-008 | C | #4, #13 | [contracts](../architecture/contracts.md), [game-lifecycle](../architecture/game-lifecycle.md), [memory-grid](../games/memory-grid.md), [neon-dodge](../games/neon-dodge.md), [number-merge](../games/number-merge.md), [pixel-runner](../games/pixel-runner.md), [reflex-grid](../games/reflex-grid.md), [ADR-0003-autoload-strategy](../adr/ADR-0003-autoload-strategy.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md), [ADR-0010-deterministic-rules](../adr/ADR-0010-deterministic-rules.md), [ADR-0011-test-framework](../adr/ADR-0011-test-framework.md) | MiniGame contract, GameSession | [criterion](../product/requirements.md#game-playing) · Scene | CT-01 to CT-20 | DV-02 |
| FR-GAME-009 | H | #4, #26 | [common-rules](../games/common-rules.md), [contracts](../architecture/contracts.md), [screens](../design/screens.md), [memory-grid](../games/memory-grid.md), [neon-dodge](../games/neon-dodge.md), [number-merge](../games/number-merge.md), [pixel-runner](../games/pixel-runner.md), [reflex-grid](../games/reflex-grid.md), [ADR-0010-deterministic-rules](../adr/ADR-0010-deterministic-rules.md), [ADR-0011-test-framework](../adr/ADR-0011-test-framework.md), [ADR-0014-input-handling](../adr/ADR-0014-input-handling.md) | Game rules, SeedSource, GameTouch | [criterion](../product/requirements.md#game-playing) · Unit | TC-RUL-01, TC-RUL-02, TC-RUL-03, TC-RUL-06, TC-RUL-07, TC-LAY-05, TC-CHK-12, CT-12, CT-13 | DV-01 |
| FR-GAME-010 | C | #4, #16 | [game-lifecycle](../architecture/game-lifecycle.md), [data-models](../architecture/data-models.md), [game-loading](../architecture/game-loading.md), [user-flows](../product/user-flows.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md), [ADR-0007-game-loading](../adr/ADR-0007-game-loading.md) | GameSession, GameLoader, Shell, Diagnostics | [criterion](../product/requirements.md#game-playing) · Scene | TC-SES-09, TC-SES-11, TC-SES-12, TC-SES-13, TC-NAV-10, TC-CHK-07, TC-CHK-17 | DV-02 |

## REC: scores and records

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-REC-001 | C | #4, #20 | [persistence](../services/persistence.md), [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [ADR-0008-persistence-format](../adr/ADR-0008-persistence-format.md) | Records, LocalStore | [criterion](../product/requirements.md#rec-scores-and-records) · Unit, Device | TC-REC-02, TC-REC-04, TC-REC-07, TC-STO-02, TC-STO-03, TC-STO-04, TC-STO-08, TC-STO-10 | DV-11 |
| FR-REC-002 | C | #4, #14 | [data-models](../architecture/data-models.md), [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | GameSession, Records | [criterion](../product/requirements.md#rec-scores-and-records) · Scene | TC-REC-03, TC-SES-02, TC-SES-08, TC-SES-09 | None |
| FR-REC-003 | H | #4, #14 | [data-models](../architecture/data-models.md), [common-rules](../games/common-rules.md), [user-flows](../product/user-flows.md) | Records | [criterion](../product/requirements.md#rec-scores-and-records) · Unit | TC-REC-01, TC-SES-07 | None |
| FR-REC-004 | C | #4, #13 | [contracts](../architecture/contracts.md), [game-lifecycle](../architecture/game-lifecycle.md), [overview](../architecture/overview.md), [project-structure](../architecture/project-structure.md), [ADR-0003-autoload-strategy](../adr/ADR-0003-autoload-strategy.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | MiniGame contract, Records | [criterion](../product/requirements.md#rec-scores-and-records) · Review, Unit | TC-CHK-01, CT-18 | RV-17 |
| FR-REC-005 | H | #4, #20 | [persistence](../services/persistence.md), [data-models](../architecture/data-models.md), [user-flows](../product/user-flows.md), [diagnostics](../services/diagnostics.md), [ADR-0008-persistence-format](../adr/ADR-0008-persistence-format.md) | SettingsScreen, Records | [criterion](../product/requirements.md#rec-scores-and-records) · Scene | TC-REC-05, TC-REC-06, TC-REC-08, TC-STO-06, TC-DIA-07 | None |

## SET: settings

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-SET-001 | H | #4, #6 | [screens](../design/screens.md), [scene-architecture](../architecture/scene-architecture.md), [user-flows](../product/user-flows.md), [ADR-0004-scene-architecture](../adr/ADR-0004-scene-architecture.md) | Shell, SettingsScreen | [criterion](../product/requirements.md#set-settings) · Scene | TC-NAV-11, TC-NAV-02 | None |
| FR-SET-002 | H | #4, #6, #37 | [screens](../design/screens.md), [privacy-and-compliance](../product/privacy-and-compliance.md), [user-flows](../product/user-flows.md), [diagnostics](../services/diagnostics.md), [ADR-0002-ad-provider](../adr/ADR-0002-ad-provider.md) | SettingsScreen, Settings | [criterion](../product/requirements.md#set-settings) · Scene | TC-SET-01 | None |
| FR-SET-003 | H | #4, #20 | [persistence](../services/persistence.md), [user-flows](../product/user-flows.md), [ADR-0008-persistence-format](../adr/ADR-0008-persistence-format.md) | Settings, LocalStore | [criterion](../product/requirements.md#set-settings) · Scene | TC-SET-02, TC-SET-04 | None |
| FR-SET-004 | H | #4, #20 | [persistence](../services/persistence.md), [component-responsibilities](../architecture/component-responsibilities.md), [data-models](../architecture/data-models.md), [user-flows](../product/user-flows.md), [ADR-0008-persistence-format](../adr/ADR-0008-persistence-format.md) | Settings | [criterion](../product/requirements.md#set-settings) · Unit | TC-SET-03, TC-STO-07 | None |

## AUD: audio

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-AUD-001 | H | #4, #19 | [audio](../services/audio.md), [overview](../architecture/overview.md), [user-flows](../product/user-flows.md) | AudioService, Settings | [criterion](../product/requirements.md#aud-audio) · Unit | TC-AUD-01, TC-AUD-10 | DV-22 |
| FR-AUD-002 | C | #4, #19 | [audio](../services/audio.md), [configuration](../android/configuration.md), [user-flows](../product/user-flows.md) | AudioService, App | [criterion](../product/requirements.md#aud-audio) · Device | TC-AUD-05, TC-AUD-06 | DV-08, DV-09 |
| FR-AUD-003 | H | #4, #19 | [audio](../services/audio.md), [configuration](../android/configuration.md), [advertising](../services/advertising.md) | AudioService, AdsService | [criterion](../product/requirements.md#aud-audio) · Scene, Device | TC-AUD-02, TC-AUD-04, TC-AUD-07 | DV-15 |
| FR-AUD-004 | H | #4, #9 | [interactions](../design/interactions.md), [audio](../services/audio.md) | Each game, Hud, screens | [criterion](../product/requirements.md#aud-audio) · Review | TC-AUD-03, TC-AUD-08, TC-AUD-09, CT-17 | RV-10 |

## ADS: advertising

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-ADS-001 | C | #4, #22 | [advertising](../services/advertising.md), [user-flows](../product/user-flows.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md) | GameSession, AdPolicy | [criterion](../product/requirements.md#ads-advertising) · Scene | TC-ADS-08, TC-SES-02 | None |
| FR-ADS-002 | C | #4, #22 | [advertising](../services/advertising.md), [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md) | GameSession, AdsService, AdPolicy | [criterion](../product/requirements.md#ads-advertising) · Scene | TC-ADS-08, TC-ADS-09, TC-ADS-10, TC-NAV-12 | None |
| FR-ADS-003 | C | #4, #22 | [advertising](../services/advertising.md), [permissions](../android/permissions.md), [release-process](../android/release-process.md), [component-responsibilities](../architecture/component-responsibilities.md), [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [ADR-0002-ad-provider](../adr/ADR-0002-ad-provider.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md) | GameSession, AdsService | [criterion](../product/requirements.md#ads-advertising) · Scene, Device | TC-ADS-02, TC-ADS-06, TC-ADS-07, TC-ADS-11, TC-ADS-12, TC-ADS-13 | DV-15 |
| FR-ADS-004 | C | #4, #22 | [advertising](../services/advertising.md), [user-flows](../product/user-flows.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md) | AdPolicy, AdsService, GameSession (time of play) | [criterion](../product/requirements.md#ads-advertising) · Unit | TC-ADS-01, TC-ADS-03, TC-ADS-15, TC-ADS-19 | None |
| FR-ADS-005 | C | #4, #22, #37 | [advertising](../services/advertising.md), [privacy-and-compliance](../product/privacy-and-compliance.md), [component-responsibilities](../architecture/component-responsibilities.md), [user-flows](../product/user-flows.md), [ADR-0001-godot-version](../adr/ADR-0001-godot-version.md), [ADR-0002-ad-provider](../adr/ADR-0002-ad-provider.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md) | AdsService | [criterion](../product/requirements.md#ads-advertising) · Unit, Device | TC-ADS-03, TC-ADS-04, TC-ADS-05, TC-ADS-16 | DV-16 |
| FR-ADS-006 | C | #4, #13 | [contracts](../architecture/contracts.md), [game-lifecycle](../architecture/game-lifecycle.md), [overview](../architecture/overview.md), [project-structure](../architecture/project-structure.md), [ADR-0003-autoload-strategy](../adr/ADR-0003-autoload-strategy.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | MiniGame contract | [criterion](../product/requirements.md#ads-advertising) · Review | TC-CHK-01, CT-18 | RV-17 |
| FR-ADS-007 | C | #4, #32 | [configuration](../android/configuration.md), [permissions](../android/permissions.md), [release-process](../android/release-process.md), [advertising](../services/advertising.md), [architecture-review](architecture-review.md), [ADR-0002-ad-provider](../adr/ADR-0002-ad-provider.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md), [ADR-0012-android-build](../adr/ADR-0012-android-build.md) | App (provider choice), export presets | [criterion](../product/requirements.md#ads-advertising) · Review | TC-ADS-18, TC-CHK-15, TC-CHK-16 | DV-23, RV-13 |

## LIFE: application lifecycle

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-LIFE-001 | C | #4, #16 | [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md) | App, GameSession | [criterion](../product/requirements.md#life-application-lifecycle) · Scene, Device | TC-LIF-01, TC-LIF-02, TC-SES-06, TC-ADS-10 | DV-08, DV-09 |
| FR-LIFE-002 | H | #4, #16 | [game-lifecycle](../architecture/game-lifecycle.md), [configuration](../android/configuration.md), [user-flows](../product/user-flows.md), [ADR-0004-scene-architecture](../adr/ADR-0004-scene-architecture.md) | App, Shell | [criterion](../product/requirements.md#life-application-lifecycle) · Device | TC-LIF-02 | DV-10, DV-20 |
| FR-LIFE-003 | H | #4, #5 | [user-flows](../product/user-flows.md), [configuration](../android/configuration.md) | App | [criterion](../product/requirements.md#life-application-lifecycle) · Device | TC-LIF-03 | DV-11, DV-20 |
| FR-LIFE-004 | H | #4, #5 | [user-flows](../product/user-flows.md), [permissions](../android/permissions.md), [privacy-and-compliance](../product/privacy-and-compliance.md), [ADR-0012-android-build](../adr/ADR-0012-android-build.md) | App, Settings | [criterion](../product/requirements.md#life-application-lifecycle) · Device | **None** | DV-12 |
| FR-LIFE-005 | M | #4, #16 | [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md), [architecture-review](architecture-review.md) | GameSession | [criterion](../product/requirements.md#life-application-lifecycle) · Device | TC-SES-17, TC-SES-18 | DV-13 |

## LOC: language

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-LOC-001 | H | #4, #18 | [project-structure](../architecture/project-structure.md), [contracts](../architecture/contracts.md), [data-models](../architecture/data-models.md), [visual-system](../design/visual-system.md) | Languages, translation file | [criterion](../product/requirements.md#loc-language) · Unit, Scene | TC-LOC-01, TC-LOC-04, CT-16 | None |
| FR-LOC-002 | H | #4, #5 | [user-flows](../product/user-flows.md), [component-responsibilities](../architecture/component-responsibilities.md), [data-models](../architecture/data-models.md) | App, Languages | [criterion](../product/requirements.md#loc-language) · Scene | TC-LOC-02 | None |
| FR-LOC-003 | H | #4, #6 | [screens](../design/screens.md), [user-flows](../product/user-flows.md) | SettingsScreen, Settings | [criterion](../product/requirements.md#loc-language) · Scene | TC-LOC-03, TC-SET-01 | None |
| FR-LOC-004 | H | #4, #6 | [screens](../design/screens.md), [data-models](../architecture/data-models.md), [visual-system](../design/visual-system.md) | Screens, translation file | [criterion](../product/requirements.md#loc-language) · Scene, Review | TC-LAY-01, TC-LOC-05 | RV-16 |
| FR-LOC-005 | H | #4, #18 | [project-structure](../architecture/project-structure.md) | Languages | [criterion](../product/requirements.md#loc-language) · Scene | TC-LOC-03, TC-LOC-04 | None |

## PRIV: privacy

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-PRIV-001 | C | #4, #37 | [privacy-and-compliance](../product/privacy-and-compliance.md), [release-process](../android/release-process.md), [store-and-ip](../product/store-and-ip.md), [user-flows](../product/user-flows.md) | SettingsScreen | [criterion](../product/requirements.md#priv-privacy) · Device | TC-ERR-01, TC-SET-01 | DV-17, RV-20 |
| FR-PRIV-002 | C | #4, #37 | [privacy-and-compliance](../product/privacy-and-compliance.md), [user-flows](../product/user-flows.md), [advertising](../services/advertising.md), [ADR-0002-ad-provider](../adr/ADR-0002-ad-provider.md) | SettingsScreen, AdsService | [criterion](../product/requirements.md#priv-privacy) · Device | TC-ADS-17, TC-SET-01 | DV-16 |
| FR-PRIV-003 | C | #4, #37 | [privacy-and-compliance](../product/privacy-and-compliance.md), [permissions](../android/permissions.md), [advertising](../services/advertising.md), [architecture-review](architecture-review.md) | AdsService, AdMobProvider | [criterion](../product/requirements.md#priv-privacy) · Review, Device | **None** | DV-16, RV-02, RV-14 |

## DIAG: local diagnostics

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-DIAG-001 | M | #4, #23 | [diagnostics](../services/diagnostics.md), [user-flows](../product/user-flows.md) | Diagnostics | [criterion](../product/requirements.md#diag-local-diagnostics) · Unit | TC-DIA-01, TC-DIA-02, TC-DIA-03, TC-DIA-04, TC-DIA-05, TC-DIA-06 | None |
| FR-DIAG-002 | C | #4, #23 | [diagnostics](../services/diagnostics.md), [permissions](../android/permissions.md), [contracts](../architecture/contracts.md), [privacy-and-compliance](../product/privacy-and-compliance.md) | Diagnostics | [criterion](../product/requirements.md#diag-local-diagnostics) · Review | TC-CHK-10 | RV-02 |

## ERR: error and empty states

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| FR-ERR-001 | H | #4, #16 | [game-lifecycle](../architecture/game-lifecycle.md), [user-flows](../product/user-flows.md) | DialogPanel, Shell, translation file | [criterion](../product/requirements.md#err-error-and-empty-states) · Review | TC-ERR-01 | RV-16 |
| FR-ERR-002 | H | #4, #20 | [persistence](../services/persistence.md), [component-responsibilities](../architecture/component-responsibilities.md), [data-models](../architecture/data-models.md), [user-flows](../product/user-flows.md), [ADR-0008-persistence-format](../adr/ADR-0008-persistence-format.md) | LocalStore, App | [criterion](../product/requirements.md#err-error-and-empty-states) · Scene | TC-ERR-02, TC-STO-01, TC-STO-05, TC-STO-06, TC-STO-09 | None |
| FR-ERR-003 | H | #4, #6 | [screens](../design/screens.md), [component-responsibilities](../architecture/component-responsibilities.md), [game-loading](../architecture/game-loading.md), [user-flows](../product/user-flows.md), [ADR-0006-game-registration](../adr/ADR-0006-game-registration.md) | LibraryScreen, GameRegistry | [criterion](../product/requirements.md#err-error-and-empty-states) · Scene | TC-LIB-07 | None |

## PERF: performance

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| NFR-PERF-001 | C | #4, #33 | [strategy](../testing/strategy.md), [visual-system](../design/visual-system.md), [ADR-0011-test-framework](../adr/ADR-0011-test-framework.md), [ADR-0013-screen-effects-and-renderer](../adr/ADR-0013-screen-effects-and-renderer.md) | Each game, EffectLayer | [criterion](../product/requirements.md#perf-performance) · Device | **None** | DV-04, DV-21 |
| NFR-PERF-002 | H | #4, #33 | [strategy](../testing/strategy.md), [component-responsibilities](../architecture/component-responsibilities.md), [game-loading](../architecture/game-loading.md), [user-flows](../product/user-flows.md), [ADR-0006-game-registration](../adr/ADR-0006-game-registration.md), [ADR-0011-test-framework](../adr/ADR-0011-test-framework.md) | App | [criterion](../product/requirements.md#perf-performance) · Device | TC-LIB-08 | DV-05 |
| NFR-PERF-003 | H | #4, #15 | [game-loading](../architecture/game-loading.md), [interactions](../design/interactions.md), [user-flows](../product/user-flows.md), [audio](../services/audio.md), [strategy](../testing/strategy.md), [ADR-0007-game-loading](../adr/ADR-0007-game-loading.md), [ADR-0006-game-registration](../adr/ADR-0006-game-registration.md) | GameLoader | [criterion](../product/requirements.md#perf-performance) · Device | **None** | DV-03 |
| NFR-PERF-004 | H | #4, #16 | [game-lifecycle](../architecture/game-lifecycle.md), [game-loading](../architecture/game-loading.md), [scene-architecture](../architecture/scene-architecture.md), [strategy](../testing/strategy.md), [ADR-0004-scene-architecture](../adr/ADR-0004-scene-architecture.md), [ADR-0007-game-loading](../adr/ADR-0007-game-loading.md), [ADR-0011-test-framework](../adr/ADR-0011-test-framework.md) | GameSession, GameLoader (cleanup) | [criterion](../product/requirements.md#perf-performance) · Scene, Device | TC-SES-15, TC-SES-16, TC-NAV-02, TC-CHK-04, CT-04, CT-14 | DV-02 |
| NFR-PERF-005 | H | #4, #8 | [visual-system](../design/visual-system.md), [assumptions-and-risks](assumptions-and-risks.md), [strategy](../testing/strategy.md), [ADR-0013-screen-effects-and-renderer](../adr/ADR-0013-screen-effects-and-renderer.md) | EffectLayer, Settings | [criterion](../product/requirements.md#perf-performance) · Scene | TC-VIS-03, TC-CHK-13 | DV-21 |

## SIZE, STAB and OFF

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| NFR-SIZE-001 | H | #4, #35 | [release-process](../android/release-process.md), [workflow](../development/workflow.md), [assumptions-and-risks](assumptions-and-risks.md) | Build (export presets) | [criterion](../product/requirements.md#size-stab-and-off) · Review | **None** | RV-04 |
| NFR-STAB-001 | C | #4, #33 | [strategy](../testing/strategy.md), [configuration](../android/configuration.md), [release-process](../android/release-process.md), [ADR-0011-test-framework](../adr/ADR-0011-test-framework.md) | Whole app | [criterion](../product/requirements.md#size-stab-and-off) · Device | TC-CHK-17, CT-02, CT-05, CT-06, CT-09 | DV-19, DV-20, RV-18, RV-19 |
| NFR-OFF-001 | C | #4, #5 | [user-flows](../product/user-flows.md), [component-responsibilities](../architecture/component-responsibilities.md), [advertising](../services/advertising.md) | App, AdsService | [criterion](../product/requirements.md#size-stab-and-off) · Device | TC-ADS-05, TC-ADS-14 | DV-14 |

## ACC: accessibility

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| NFR-ACC-001 | C | #4, #7 | [visual-system](../design/visual-system.md), [ADR-0013-screen-effects-and-renderer](../adr/ADR-0013-screen-effects-and-renderer.md) | Visual system tokens | [criterion](../product/requirements.md#acc-accessibility) · Review | TC-VIS-01, TC-VIS-02, TC-CHK-13 | RV-05 |
| NFR-ACC-002 | H | #4, #7 | [visual-system](../design/visual-system.md), [memory-grid](../games/memory-grid.md), [neon-dodge](../games/neon-dodge.md), [number-merge](../games/number-merge.md), [pixel-runner](../games/pixel-runner.md) | Visual system tokens | [criterion](../product/requirements.md#acc-accessibility) · Review | TC-VIS-01 | RV-06 |
| NFR-ACC-003 | C | #4, #6 | [screens](../design/screens.md), [reflex-grid](../games/reflex-grid.md) | Screen, SafeColumn, each game | [criterion](../product/requirements.md#acc-accessibility) · Scene | TC-LAY-02 | RV-11 |
| NFR-ACC-004 | C | #4, #7 | [visual-system](../design/visual-system.md), [memory-grid](../games/memory-grid.md), [neon-dodge](../games/neon-dodge.md), [number-merge](../games/number-merge.md), [pixel-runner](../games/pixel-runner.md), [reflex-grid](../games/reflex-grid.md) | Each game, screens | [criterion](../product/requirements.md#acc-accessibility) · Review | **None** | RV-06 |
| NFR-ACC-005 | C | #4, #8, #9 | [interactions](../design/interactions.md), [visual-system](../design/visual-system.md), [memory-grid](../games/memory-grid.md), [neon-dodge](../games/neon-dodge.md), [number-merge](../games/number-merge.md), [pixel-runner](../games/pixel-runner.md), [reflex-grid](../games/reflex-grid.md), [ADR-0013-screen-effects-and-renderer](../adr/ADR-0013-screen-effects-and-renderer.md) | Each game, EffectLayer | [criterion](../product/requirements.md#acc-accessibility) · Review | TC-INP-03, TC-CHK-13 | RV-08 |
| NFR-ACC-006 | C | #4, #8 | [interactions](../design/interactions.md), [visual-system](../design/visual-system.md), [user-flows](../product/user-flows.md), [ADR-0013-screen-effects-and-renderer](../adr/ADR-0013-screen-effects-and-renderer.md) | EffectLayer, Settings | [criterion](../product/requirements.md#acc-accessibility) · Scene | TC-VIS-03, TC-VIS-04, CT-15, RG-15, MG-16, PR-16, NM-16, ND-17 | None |
| NFR-ACC-007 | H | #4, #17 | [contracts](../architecture/contracts.md), [interactions](../design/interactions.md), [memory-grid](../games/memory-grid.md), [neon-dodge](../games/neon-dodge.md), [number-merge](../games/number-merge.md), [pixel-runner](../games/pixel-runner.md), [reflex-grid](../games/reflex-grid.md), [ADR-0014-input-handling](../adr/ADR-0014-input-handling.md) | GameTouch, each game | [criterion](../product/requirements.md#acc-accessibility) · Review | TC-INP-01, TC-INP-02, TC-CHK-14, CT-19, CT-20 | RV-09 |
| NFR-ACC-008 | H | #4, #7 | [visual-system](../design/visual-system.md), [screens](../design/screens.md) | Visual system tokens | [criterion](../product/requirements.md#acc-accessibility) · Scene | TC-LAY-02 | None |

## COMPAT, SEC and MAINT

| Requirement | P | Issues | Documents | Component | Criterion | Automatic tests | Manual tests |
| --- | --- | --- | --- | --- | --- | --- | --- |
| NFR-COMPAT-001 | C | #4, #32 | [configuration](../android/configuration.md), [permissions](../android/permissions.md), [release-process](../android/release-process.md), [workflow](../development/workflow.md), [ADR-0001-godot-version](../adr/ADR-0001-godot-version.md), [ADR-0002-ad-provider](../adr/ADR-0002-ad-provider.md), [ADR-0012-android-build](../adr/ADR-0012-android-build.md), [ADR-0013-screen-effects-and-renderer](../adr/ADR-0013-screen-effects-and-renderer.md) | Build (export presets) | [criterion](../product/requirements.md#compat-sec-and-maint) · Review | TC-CHK-15 | DV-24, RV-01 |
| NFR-COMPAT-002 | H | #4, #6 | [screens](../design/screens.md), [configuration](../android/configuration.md), [scene-architecture](../architecture/scene-architecture.md) | Screen, SafeColumn | [criterion](../product/requirements.md#compat-sec-and-maint) · Scene | TC-LAY-01, TC-LAY-03, TC-LAY-04 | DV-18 |
| NFR-COMPAT-003 | M | #4, #6 | [screens](../design/screens.md), [configuration](../android/configuration.md), [scene-architecture](../architecture/scene-architecture.md), [ADR-0014-input-handling](../adr/ADR-0014-input-handling.md) | Screen, SafeColumn | [criterion](../product/requirements.md#compat-sec-and-maint) · Scene | TC-LAY-01, TC-LAY-04 | None |
| NFR-SEC-001 | C | #4, #32 | [configuration](../android/configuration.md), [permissions](../android/permissions.md), [release-process](../android/release-process.md), [workflow](../development/workflow.md), [privacy-and-compliance](../product/privacy-and-compliance.md), [ADR-0012-android-build](../adr/ADR-0012-android-build.md) | Build (manifest and permissions) | [criterion](../product/requirements.md#compat-sec-and-maint) · Review | TC-CHK-19 | RV-02, RV-03 |
| NFR-SEC-002 | H | #4, #37 | [privacy-and-compliance](../product/privacy-and-compliance.md), [diagnostics](../services/diagnostics.md), [persistence](../services/persistence.md), [ADR-0008-persistence-format](../adr/ADR-0008-persistence-format.md) | LocalStore, Diagnostics | [criterion](../product/requirements.md#compat-sec-and-maint) · Review | TC-CHK-08 | RV-15 |
| NFR-MAINT-001 | C | #4, #15 | [game-loading](../architecture/game-loading.md), [data-models](../architecture/data-models.md), [overview](../architecture/overview.md), [project-structure](../architecture/project-structure.md), [ADR-0003-autoload-strategy](../adr/ADR-0003-autoload-strategy.md), [ADR-0004-scene-architecture](../adr/ADR-0004-scene-architecture.md), [ADR-0005-game-contract](../adr/ADR-0005-game-contract.md), [ADR-0006-game-registration](../adr/ADR-0006-game-registration.md), [ADR-0007-game-loading](../adr/ADR-0007-game-loading.md) | GameRegistry, GameList, MiniGame contract | [criterion](../product/requirements.md#compat-sec-and-maint) · Review, Scene | TC-CHK-01, TC-CHK-02, TC-CHK-03, TC-CHK-05, TC-CHK-06, TC-LIB-02 | RV-12 |
| NFR-MAINT-002 | H | #4, #22 | [advertising](../services/advertising.md), [overview](../architecture/overview.md), [project-structure](../architecture/project-structure.md), [audio](../services/audio.md), [ADR-0001-godot-version](../adr/ADR-0001-godot-version.md), [ADR-0002-ad-provider](../adr/ADR-0002-ad-provider.md), [ADR-0003-autoload-strategy](../adr/ADR-0003-autoload-strategy.md), [ADR-0009-ad-placement-and-abstraction](../adr/ADR-0009-ad-placement-and-abstraction.md) | AdsService, AdProvider | [criterion](../product/requirements.md#compat-sec-and-maint) · Review | TC-CHK-01, TC-CHK-09, TC-CHK-11, TC-CHK-18 | None |
| NFR-IP-001 | C | #4, #38 | [privacy-policy-es](../product/privacy-policy-es.md), [store-and-ip](../product/store-and-ip.md), [visual-system](../design/visual-system.md), [audio](../services/audio.md) | Assets (register.csv) | [criterion](../product/requirements.md#compat-sec-and-maint) · Review | TC-CHK-20, TC-SET-05 | RV-07, RV-20 |
