# Requirements catalogue

- **Issue:** #4
- **Status:** baseline for all other specification documents

## How to read this document

- **IDs** are permanent. A withdrawn requirement keeps its ID and is marked *Withdrawn*; numbers are never reused.
- **Priority:** *Critical* = the MVP cannot ship without it and it must map to at least one test. *High* = required for the MVP. *Medium* = expected, but the owner may defer it.
- **(H)** marks a project hypothesis: a number chosen by us and not validated. It may change after measurement without a scope change.
- **Verify:** *Unit*, *Scene* (automated with the scene tree), *Device* (manual or profiled on a device), *Review* (inspection of a document or build).
- **Detail** names the issue that specifies how. That document may refine a requirement but not contradict it.
- **Revised on 2026-12-22 by [ADR-0009](../adr/ADR-0009-ad-placement-and-abstraction.md):** FR-ADS-002, FR-ADS-003 and FR-GAME-007. The only ad position moved from after the result buttons to before the result, to follow the store and AdMob rules.
- **Added on 2026-12-22 by #37:** FR-PRIV-003.
- **Revised on 2026-12-22 by the owner (Q-002):** the MVP ships in Spanish only, ready for more languages. FR-LOC-001 to FR-LOC-004 changed, FR-LOC-005 added.
- **Clarified on 2026-12-23 by #36**, without a change of behaviour: the criterion of FR-ADS-001 and the *Verify* column of FR-REC-002, FR-ADS-001 to FR-ADS-003 and FR-LOC-002. The state of the app is not an input of the ad policy; the session simply never asks in those states.
- *Reference device* means the Samsung Galaxy S21 FE (Q-006). *Active play* means that a game is accepting play input or advancing its simulation; the ready, paused and result states are not active play.

## Functional requirements

### NAV: navigation

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-NAV-001 | Critical | The user can return to the library from any game state. | From ready, active, paused and result states, the library is reached in at most 2 user actions. | Scene | #12 |
| FR-NAV-002 | Critical | Android Back always has one defined effect. | Every screen and game state has exactly one Back outcome in #5, and each is tested with both the gesture and the button. | Scene, Device | #5, #16 |
| FR-NAV-003 | Critical | Back during active play pauses; it does not leave the game. | After one Back the game is paused and its state is unchanged. | Scene | #16 |
| FR-NAV-004 | High | Back in the library leaves the app without a confirmation dialog. | The app goes to the background or closes and shows no dialog and no ad. | Device | #16, #32 |
| FR-NAV-005 | Critical | At most one game exists at a time. | Ten rapid taps on library entries create exactly one game. | Scene | #12 |

### LIB: library

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-LIB-001 | Critical | The library is the first interactive screen and lists every registered game. | With five registered games, five entries appear in registry order. | Scene | #15 |
| FR-LIB-002 | High | Each entry shows the title, an original icon, a genre label and the player's record. | All four are visible; a game without a record shows the "no record" text, not 0. | Scene | #6 |
| FR-LIB-003 | High | A game is reached quickly. | From the library, active play starts after at most 2 taps: choose the game, then start. | Scene | #6 |
| FR-LIB-004 | Medium | On return, the library highlights the last game played in this process. | After leaving game N, entry N is highlighted and visible. | Scene | #6 |
| FR-LIB-005 | High | An invalid registry entry does not break the library. | With one broken entry, the other entries work and the broken one is not shown. An error is recorded. | Scene | #15 |

### GAME: playing

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-GAME-001 | Critical | The MVP contains Reflex Grid, Memory Grid, Pixel Runner, Number Merge and Neon Dodge. | Each game passes the test scenarios of its own specification. | Unit, Scene | #27 to #31 |
| FR-GAME-002 | High | Opening a game shows a ready state with its goal, its controls and the current record. | The text is at most 2 sentences per language, and nothing advances until the player starts. | Scene | #13 |
| FR-GAME-003 | Critical | The player can pause at any moment of active play. | A visible control and Back both pause. Simulation, timers and score do not change while paused. | Unit, Scene | #13 |
| FR-GAME-004 | Critical | The pause screen offers resume, restart, settings and exit to library. | Each action works. Restart and exit discard the current score with no second dialog, and the screen says so. | Scene | #6 |
| FR-GAME-005 | High | Resuming gives the player time to react. | A visible countdown of 2 s (H) runs before input and simulation restart, in every game. Pausing during it returns to the pause screen. | Scene | #13 |
| FR-GAME-006 | Critical | A game that ends shows a result. | The result shows the score, the record, whether it is new, and the actions *play again* and *library*. | Scene | #6 |
| FR-GAME-007 | High | *Play again* starts a new run directly. | A new run starts with one tap, without the ready state, a countdown or an ad. | Scene | #13 |
| FR-GAME-008 | Critical | All games use one shared contract. | The same contract test suite passes for all five without per-game exceptions. | Scene | #13 |
| FR-GAME-009 | High | A run can be reproduced for testing. | The same seed and the same timed inputs give the same score, within the limits stated in #26. | Unit | #26 |
| FR-GAME-010 | Critical | A game failure does not end the app. | When a load failure or a reported game error occurs, the user returns to the library with a message, and the other games still work. | Scene | #16 |

### REC: scores and records

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-REC-001 | Critical | The app keeps the best score of each game on the device. | The record survives a normal restart and process death after the result was shown. | Unit, Device | #20 |
| FR-REC-002 | Critical | Only a finished run can set a record. | Restarted, exited, failed and killed runs leave the record unchanged. | Scene | #14 |
| FR-REC-003 | High | A new record is strictly greater than the previous one. | An equal score is not a new record; with no record, any score above 0 is one; 0 never is. | Unit | #14 |
| FR-REC-004 | Critical | Games report results but cannot write records. | No game dependency gives access to record storage. | Review, Unit | #13 |
| FR-REC-005 | High | The user can erase records. | After one confirmation, all records and diagnostics are erased and settings are kept. Cancelling changes nothing. | Scene | #20 |

### SET: settings

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-SET-001 | High | Settings are reachable from the library and from the pause screen. | Closing settings returns to the screen that opened them, and a paused game stays paused. | Scene | #6 |
| FR-SET-002 | High | Settings contain music level, effects level, screen effects, language, erase records, privacy options and credits. | Each item exists. *Language* is absent while only one language is active (FR-LOC-003). *Privacy options* is absent only when the consent provider says that no entry point is needed. | Scene | #6, #37 |
| FR-SET-003 | High | A change applies at once and persists. | There is no save button; the value is still in force after a restart. | Scene | #20 |
| FR-SET-004 | High | Invalid stored settings fall back per field. | A bad value takes its default without affecting the other fields. | Unit | #20 |

### AUD: audio

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-AUD-001 | High | Music and effects have independent levels. | Each has 11 steps, 0 to 10; 0 is silent. | Unit | #19 |
| FR-AUD-002 | Critical | The app is silent when it is not in the foreground. | No app audio is audible after Home, screen lock or an incoming call. During a call shown only as a banner, which leaves the app in front, it is silent within 1 s (H). | Device | #19 |
| FR-AUD-003 | High | App audio stops while an ad is shown. | No app sound plays between ad open and ad close; audio then returns to its previous state. | Scene, Device | #19 |
| FR-AUD-004 | High | Sound is never the only signal. | Every sound cue has a simultaneous visual cue. | Review | #9 |

### ADS: advertising

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-ADS-001 | Critical | No ad appears during active play, the ready state, pause or the resume countdown. | In those states the app never asks for an ad: neither `run_finished` nor `show_ad` is called. | Scene | #22 |
| FR-ADS-002 | Critical | An ad can appear only after a run has finished and before its result is shown. | Every other moment is denied, including *play again*, return to the library, app start, app exit, return to foreground, opening settings and leaving a paused game. | Scene | #22 |
| FR-ADS-003 | Critical | Navigation never depends on an ad. | If no ad is ready, the result appears in the same frame. If showing fails, it appears within 1 s (H) of the attempt. | Scene, Device | #22 |
| FR-ADS-004 | Critical | Ad frequency is limited and deterministic. | The same history and clock always give the same decision. Values are set in #22. Two interstitials are never consecutive without a finished run between them. | Unit | #22 |
| FR-ADS-005 | Critical | No ad is requested before the consent process allows it. | With consent unresolved or refused in a way that forbids requests, zero ad requests are made and the app works in full. | Unit, Device | #22, #37 |
| FR-ADS-006 | Critical | Games know nothing about ads. | No game references an ad component or receives one. | Review | #13 |
| FR-ADS-007 | Critical | Development and test builds cannot show live ads. | They use the mock provider or Google test ad units only. | Review | #32 |

### LIFE: application lifecycle

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-LIFE-001 | Critical | Losing the foreground during active play or the countdown pauses the game. | After Home, screen lock or a full-screen call, the game is on the pause screen on return and never resumes by itself. | Scene, Device | #16 |
| FR-LIFE-002 | High | Returning to a live process restores the same screen. | Each screen is unchanged after 1 minute in the background, if Android kept the process. | Device | #16 |
| FR-LIFE-003 | High | After process death the app starts in the library. | Records and settings are intact and the interrupted run is lost without an error message. | Device | #5 |
| FR-LIFE-004 | High | First launch needs no setup. | The library is usable without an account, tutorial or permission prompt. Only a consent form that the provider requires may come first. | Device | #5 |
| FR-LIFE-005 | Medium | The screen stays on while the user plays. | With a 15 s system timeout, the screen does not turn off during active play or the countdown; on every other screen it does. After 120 s (H) without a touch during play, the run pauses and the screen may turn off. | Device | #16 |

### LOC: language

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-LOC-001 | High | The interface is available in Spanish, and no user-visible text is written in code, scenes or resources. | Every text key has a value in each [active language](../architecture/project-structure.md#languages), today only `es`; an automated check finds no missing value and no text outside the text file. | Unit, Scene | #18 |
| FR-LOC-002 | High | The initial language follows the device among the active languages. | A device language that is active is used; every other device gets the first active language, `es`. | Scene | #5 |
| FR-LOC-003 | High | The user can override the language when there is a choice. | With one active language, *Settings* shows no language item. With two or more, the choice is *automatic* or any of them, and it applies without a restart. | Scene | #6 |
| FR-LOC-004 | High | Text fits in every active language. | No text is cut or overlaps at the narrowest supported layout. | Scene, Review | #6 |
| FR-LOC-005 | High | A language can be added without changing code. | A test language, added only as texts and one entry in the list of languages, works in every screen. | Scene | #18 |

### PRIV: privacy

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-PRIV-001 | Critical | The privacy policy is reachable inside the app. | Settings has a link that opens it in the browser; without a browser, the address is shown as text. | Device | #37 |
| FR-PRIV-002 | Critical | Where consent applies, the user can revisit the choice. | *Privacy options* reopens the provider's form. | Device | #37 |
| FR-PRIV-003 | Critical | Ads are not personalized for any user. *Provisional, Q-009.* | Every ad request carries the age treatment of [privacy](privacy-and-compliance.md#request-configuration) or a stricter one. A build that cannot set it uses no live ads. | Review, Device | #37 |

### DIAG: local diagnostics

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-DIAG-001 | Medium | The app keeps bounded local counters of runs, ads and errors. | Counters match a scripted session and storage stays under 40 KiB. | Unit | #23 |
| FR-DIAG-002 | Critical | Diagnostics never leave the device. | No component other than the ad SDK performs network requests. | Review | #23 |

### ERR: error and empty states

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| FR-ERR-001 | High | User-visible errors are short, translated and offer one way forward. | No message contains a code path, stack trace or internal identifier, and each has at least one action. | Review | #16 |
| FR-ERR-002 | High | A storage failure does not stop play. | If data cannot be read or written, the app continues with values in memory and tells the user once per process that progress may not be saved. | Scene | #20 |
| FR-ERR-003 | High | An empty library is handled. | With no valid game, the library shows an error state, and settings still work. | Scene | #6 |

## Non-functional requirements

### PERF: performance

Values use a release build, except NFR-PERF-004, because Godot reports static memory only in debug builds. Only the reference device is available, so low-end behaviour stays unvalidated.

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| NFR-PERF-001 | Critical | Play is smooth. | On the reference device, at least 95 % of frames in a 3-minute run of each game take 16.7 ms or less, with full screen effects (H). | Device | #33 |
| NFR-PERF-002 | High | Cold start is quick. | Time to initial display is under 2 s on the reference device (H). It must stay under 5 s on any supported device tested, the level Google calls excessive. | Device | #33 |
| NFR-PERF-003 | High | Games load quickly. | From tap to ready state in 1 s or less on the reference device (H); a loading indicator appears after 300 ms (H). | Device | #15 |
| NFR-PERF-004 | High | Memory does not grow with use. | After 20 open-and-exit cycles per game, no orphan nodes remain and static memory is within 5 MB of its value after the first cycle (H). | Scene, Device | #16 |
| NFR-PERF-005 | High | Weaker devices have a way to keep play smooth. | With screen effects off, no full-screen effect pass runs. | Scene | #8 |

### SIZE, STAB and OFF

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| NFR-SIZE-001 | High | The download stays small. | Compressed download is 80 MB or less (H), and always below the 200 MB at which Google Play warns users on mobile data. | Review | #35 |
| NFR-STAB-001 | Critical | The app is stable. | Zero crashes and zero ANRs in the full device test pass. After release, user-perceived rates stay below Google's thresholds: 1.09 % crash and 0.47 % ANR. | Device | #33 |
| NFR-OFF-001 | Critical | Everything except ads, consent and the policy link works offline. | A full session in airplane mode from first launch has no blocked step and no network error message. | Device | #5 |

### ACC: accessibility

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| NFR-ACC-001 | Critical | Text contrast is sufficient. | At least 4.5:1, or 3:1 for large text, calculated on the darkest result that the CRT effects can produce at full strength. | Review | #7 |
| NFR-ACC-002 | High | Meaningful graphics have contrast. | Controls, targets, obstacles and the player are at least 3:1 against what surrounds them. | Review | #7 |
| NFR-ACC-003 | Critical | Touch targets are large enough. | Interface controls are at least 48 × 48 dp. A game element below that size is allowed only if its specification justifies it. | Scene | #6 |
| NFR-ACC-004 | Critical | Colour is never the only cue. | Each state or category also differs in shape, symbol, text or position; a greyscale screenshot remains playable. | Review | #7 |
| NFR-ACC-005 | Critical | Nothing flashes dangerously. | No content flashes more than 3 times in any second, whatever the settings. | Review | #8, #9 |
| NFR-ACC-006 | Critical | Screen effects can be reduced and disabled. | Settings offer *full*, *reduced* and *off*. *Off* removes all CRT effects; *reduced* and *off* also remove screen shake and decorative motion. | Scene | #8 |
| NFR-ACC-007 | High | Controls are simple. | Every action uses one finger, with no multi-touch, tilt or long press. | Review | #17 |
| NFR-ACC-008 | High | Text is large enough. | Body text is at least 14 sp-equivalent, computed from screen density (H). | Scene | #7 |

**Known limitation.** Screen readers are not supported in the MVP; accepted by the owner (Q-008). See *Verified platform facts*.

### COMPAT, SEC and MAINT

| ID | Priority | Requirement | Acceptance criterion | Verify | Detail |
| --- | --- | --- | --- | --- | --- |
| NFR-COMPAT-001 | Critical | The app supports Android 7.0 (API 24) and later and targets API 36. | The manifest of the release artifact shows both values (ADR-0001). | Review | #32 |
| NFR-COMPAT-002 | High | The layout suits phones in portrait. | No control is hidden or unreachable from 16:9 to 21:9, including cutouts and system bars. | Scene | #6 |
| NFR-COMPAT-003 | Medium | Tablets and unfolded foldables work. | The app stays usable at a 4:3 portrait ratio; extra space may stay unused. | Scene | #6 |
| NFR-SEC-001 | Critical | Only necessary permissions are requested. | Each permission in the merged manifest has a documented reason and origin. The app itself asks for no runtime permission. | Review | #32 |
| NFR-SEC-002 | High | The app stores no personal data of its own. | Stored fields are only settings, records and diagnostics. | Review | #37 |
| NFR-MAINT-001 | Critical | Adding a game does not change the core. | A sixth game needs only its own folder, its texts and one registry entry. | Review, Scene | #15 |
| NFR-MAINT-002 | High | The ad provider is replaceable. | Exactly one component references the ad plugin. | Review | #22 |
| NFR-IP-001 | Critical | All content is original or licensed. | Every font, sound and image appears in the asset register with source and licence. | Review | #38 |

## Out of scope for the MVP

From section 4 of the [charter](../specification/agent-charter.md): authentication, user accounts, backend services, cloud synchronization, multiplayer, global leaderboards, in-app purchases, virtual currencies, mascots, social features, dynamic game downloads and remote configuration services.

Added here to prevent silent growth: saving a run in progress, score history beyond the best score, vibration, notifications, landscape, gamepad and keyboard support, screen reader support, external analytics or crash reporting, ad formats other than interstitial, and platforms other than Android.

## User-facing terms

Use these terms in all texts and documents. Game titles are proper names and are not translated. **Only the Spanish column ships in the MVP.** English is the reference for this specification. English and Portuguese are kept as drafts for a later version and are proofread by a native speaker before they are activated.

| Concept | English | Spanish | Brazilian Portuguese |
| --- | --- | --- | --- |
| Library screen | Library | Biblioteca | Biblioteca |
| Start a run | Play | Jugar | Jogar |
| Pause | Pause | Pausa | Pausa |
| Resume | Resume | Continuar | Continuar |
| Restart | Restart | Reiniciar | Reiniciar |
| New run after a result | Play again | Jugar otra vez | Jogar de novo |
| End of a run | Game over | Fin de la partida | Fim de jogo |
| Points in a run | Score | Puntos | Pontos |
| Best score | Best | Récord | Recorde |
| New best score | New best! | ¡Nuevo récord! | Novo recorde! |
| No record yet | No record yet | Sin récord | Sem recorde |
| Settings | Settings | Ajustes | Configurações |
| Music level | Music | Música | Música |
| Effects level | Sound effects | Efectos de sonido | Efeitos sonoros |
| CRT effects | Screen effects | Efectos de pantalla | Efeitos de tela |
| Erase records | Erase records | Borrar récords | Apagar recordes |
| Consent entry point | Privacy options | Opciones de privacidad | Opções de privacidade |

In specifications, a **run** is one attempt at a game from start to end, and a **session** is the period a game stays open, which may hold several runs. Neither word is shown to users.

## Verified platform facts (2026-12-22)

- In Godot 4.7.2 the screen reader feature is listed for Linux, macOS and Windows only, and the engine builds its accessibility driver only for those platforms. TalkBack therefore cannot read the interface through the engine. ([DisplayServer](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/DisplayServer.xml), [driver build file](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/SCsub))
- The engine's reduced-animation query is implemented on macOS and Windows only, so the app needs its own setting (NFR-ACC-006). (Same DisplayServer source.)
- Android's core quality guidelines ask for 48 dp targets, contrast of 4.5:1 for small text and 3:1 for large text and graphics, 60 frames per second, and feedback when loading exceeds 2 seconds. ([Android](https://developer.android.com/docs/quality-guidelines/core-app-quality))
- Android vitals treats a cold start of 5 s or more as excessive, measured to initial display. ([Android](https://developer.android.com/google/play/vitals/launch-time))
- Overall bad-behaviour thresholds are 1.09 % user-perceived crash rate and 0.47 % ANR rate. ([Android](https://developer.android.com/google/play/vitals))
- WCAG 2.2 criterion 2.3.1 limits flashing to three times per second, with an exception for small or dim flashes. We do not use the exception. ([W3C](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html))
- AdMob disallows interstitials on app load, on exit, after every user action, right after another interstitial, and where they surprise a user focused on a task. ([Google](https://support.google.com/admob/answer/6201362?hl=en))
- Google Play warns users on mobile data when an app exceeds 200 MB. ([Google](https://support.google.com/googleplay/android-developer/answer/9859372?hl=en))
- For apps targeting API 36, Android 16 ignores orientation limits on displays at least 600 dp wide, except for games identified by `android:appCategory`. NFR-COMPAT-003 keeps the app usable there in any case. ([Android](https://developer.android.com/about/versions/16/behavior-changes-16))

## Deliberate deviation

Android's quality guidelines also ask apps to restore state when relaunched shortly after leaving. FR-LIFE-002 covers a live process. Restoring a run after process death is excluded: runs are short, and it would require every game to serialize its full state.
