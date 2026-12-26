# Acceptance matrix

- **Issue:** #36
- **Sources:** [requirements](../product/requirements.md) for text and criteria, [test cases](test-cases.md) for the tests
- **Used by:** #39, which adds issue, document and component to each row

Each requirement is accepted when **all** tests of its row have passed on the same version. The five games are each accepted by their own scenarios **and** by CT-01 to CT-20 for that game.

- *Automatic* runs at every push. *Manual* needs a person, a device or the finished package (DV, RV).
- FW-01 to FW-09 are in no row: they test the tools, and every automatic result depends on them.
- A requirement without an automatic test is marked **None**. These are visual, legal or device properties; the reasons are in [test cases](test-cases.md#what-cannot-be-tested-automatically).
- A changed requirement or a new case changes this table in the same commit.

**Checked by a script on 2026-12-26:** 82 requirements, of which 39 are critical, each with at least one test; 303 test IDs, all unique, each with precondition, action and expected result; every ID named here exists, and every test except FW is used at least once.

## Critical requirements

| Requirement | Text | Automatic | Manual |
| --- | --- | --- | --- |
| FR-NAV-001 | The user can return to the library from any game state. | TC-NAV-02, TC-NAV-03, TC-SES-14 | None |
| FR-NAV-002 | Android Back always has one defined effect. | TC-NAV-04, TC-NAV-06 | DV-06 |
| FR-NAV-003 | Back during active play pauses; it does not leave the game. | TC-NAV-05, TC-NAV-06 | DV-06 |
| FR-NAV-005 | At most one game exists at a time. | TC-NAV-07, TC-NAV-08, TC-NAV-09 | DV-02 |
| FR-LIB-001 | The library is the first interactive screen and lists every registered game. | TC-LIB-01, TC-LIB-02, TC-NAV-01, TC-CHK-19 | RV-03 |
| FR-GAME-001 | The MVP contains Reflex Grid, Memory Grid, Pixel Runner, Number Merge and Neon Dodge. | TC-LIB-01, TC-RUL-05, RG-01 to RG-15, MG-01 to MG-17, PR-01 to PR-18, NM-01 to NM-17, ND-01 to ND-18 | None |
| FR-GAME-003 | The player can pause at any moment of active play. | TC-SES-02, TC-SES-03, TC-NAV-05, TC-RUL-02, CT-10, MG-17, PR-17, NM-17, ND-18 | None |
| FR-GAME-004 | The pause screen offers resume, restart, settings and exit to library. | TC-SES-04 | None |
| FR-GAME-006 | A game that ends shows a result. | TC-SES-07, TC-SES-08, TC-RUL-04, CT-07, CT-08 | None |
| FR-GAME-008 | All games use one shared contract. | CT-01 to CT-20 | DV-02 |
| FR-GAME-010 | A game failure does not end the app. | TC-SES-09, TC-SES-11, TC-SES-12, TC-SES-13, TC-NAV-10, TC-CHK-07, TC-CHK-17 | DV-02 |
| FR-REC-001 | The app keeps the best score of each game on the device. | TC-REC-02, TC-REC-04, TC-REC-07, TC-STO-02, TC-STO-03, TC-STO-04, TC-STO-08, TC-STO-10 | DV-11 |
| FR-REC-002 | Only a finished run can set a record. | TC-REC-03, TC-SES-02, TC-SES-08, TC-SES-09 | None |
| FR-REC-004 | Games report results but cannot write records. | TC-CHK-01, CT-18 | RV-17 |
| FR-AUD-002 | The app is silent when it is not in the foreground. | TC-AUD-05, TC-AUD-06 | DV-08, DV-09 |
| FR-ADS-001 | No ad appears during active play, the ready state, pause or the resume countdown. | TC-ADS-08, TC-SES-02 | None |
| FR-ADS-002 | An ad can appear only after a run has finished and before its result is shown. | TC-ADS-08, TC-ADS-09, TC-ADS-10, TC-NAV-12 | None |
| FR-ADS-003 | Navigation never depends on an ad. | TC-ADS-02, TC-ADS-06, TC-ADS-07, TC-ADS-11, TC-ADS-12, TC-ADS-13 | DV-15 |
| FR-ADS-004 | Ad frequency is limited and deterministic. | TC-ADS-01, TC-ADS-03, TC-ADS-15 | None |
| FR-ADS-005 | No ad is requested before the consent process allows it. | TC-ADS-03, TC-ADS-04, TC-ADS-05, TC-ADS-16 | DV-16 |
| FR-ADS-006 | Games know nothing about ads. | TC-CHK-01, CT-18 | RV-17 |
| FR-ADS-007 | Development and test builds cannot show live ads. | TC-ADS-18, TC-CHK-15, TC-CHK-16 | DV-23, RV-13 |
| FR-LIFE-001 | Losing the foreground during active play or the countdown pauses the game. | TC-LIF-01, TC-LIF-02, TC-SES-06, TC-ADS-10 | DV-08, DV-09 |
| FR-PRIV-001 | The privacy policy is reachable inside the app. | TC-ERR-01, TC-SET-01 | DV-17, RV-20 |
| FR-PRIV-002 | Where consent applies, the user can revisit the choice. | TC-ADS-17, TC-SET-01 | DV-16 |
| FR-PRIV-003 | Ads are not personalized for any user. | **None** | DV-16, RV-02, RV-14 |
| FR-DIAG-002 | Diagnostics never leave the device. | TC-CHK-10 | RV-02 |
| NFR-PERF-001 | Play is smooth. | **None** | DV-04, DV-21 |
| NFR-STAB-001 | The app is stable. | TC-CHK-17, CT-02, CT-05, CT-06, CT-09 | DV-19, DV-20, RV-18, RV-19 |
| NFR-OFF-001 | Everything except ads, consent and the policy link works offline. | TC-ADS-05, TC-ADS-14 | DV-14 |
| NFR-ACC-001 | Text contrast is sufficient. | TC-VIS-01, TC-VIS-02, TC-CHK-13 | RV-05 |
| NFR-ACC-003 | Touch targets are large enough. | TC-LAY-02 | RV-11 |
| NFR-ACC-004 | Colour is never the only cue. | **None** | RV-06 |
| NFR-ACC-005 | Nothing flashes dangerously. | TC-INP-03, TC-CHK-13 | RV-08 |
| NFR-ACC-006 | Screen effects can be reduced and disabled. | TC-VIS-03, TC-VIS-04, CT-15, RG-15, MG-16, PR-16, NM-16, ND-17 | None |
| NFR-COMPAT-001 | The app supports Android 7.0 (API 24) and later and targets API 36. | TC-CHK-15 | DV-24, RV-01 |
| NFR-SEC-001 | Only necessary permissions are requested. | TC-CHK-19 | RV-02, RV-03 |
| NFR-MAINT-001 | Adding a game does not change the core. | TC-CHK-01, TC-CHK-02, TC-CHK-03, TC-CHK-05, TC-CHK-06, TC-LIB-02 | RV-12 |
| NFR-IP-001 | All content is original or licensed. | TC-CHK-20, TC-SET-05 | RV-07, RV-20 |

## High and medium requirements

| Requirement | Text | Priority | Automatic | Manual |
| --- | --- | --- | --- | --- |
| FR-NAV-004 | Back in the library leaves the app without a confirmation dialog. | High | TC-NAV-12 | DV-07 |
| FR-LIB-002 | Each entry shows the title, an original icon, a genre label and the player's record. | High | TC-LIB-02 | None |
| FR-LIB-003 | A game is reached quickly. | High | TC-LIB-03 | None |
| FR-LIB-004 | On return, the library highlights the last game played in this process. | Medium | TC-LIB-04 | None |
| FR-LIB-005 | An invalid registry entry does not break the library. | High | TC-LIB-05, TC-LIB-06 | None |
| FR-GAME-002 | Opening a game shows a ready state with its goal, its controls and the current record. | High | TC-SES-01, TC-LOC-05, CT-03 | RV-16 |
| FR-GAME-005 | Resuming gives the player time to react. | High | TC-SES-05, TC-SES-06, CT-11 | None |
| FR-GAME-007 | *Play again* starts a new run directly. | High | TC-SES-10, TC-ADS-09 | None |
| FR-GAME-009 | A run can be reproduced for testing. | High | TC-RUL-01, TC-RUL-02, TC-RUL-03, TC-RUL-06, TC-RUL-07, TC-LAY-05, TC-CHK-12, CT-12, CT-13 | DV-01 |
| FR-REC-003 | A new record is strictly greater than the previous one. | High | TC-REC-01, TC-SES-07 | None |
| FR-REC-005 | The user can erase records. | High | TC-REC-05, TC-REC-06, TC-REC-08, TC-STO-06, TC-DIA-07 | None |
| FR-SET-001 | Settings are reachable from the library and from the pause screen. | High | TC-NAV-11, TC-NAV-02 | None |
| FR-SET-002 | Settings contain music level, effects level, screen effects, language, erase records, privacy options and credits. | High | TC-SET-01 | None |
| FR-SET-003 | A change applies at once and persists. | High | TC-SET-02, TC-SET-04 | None |
| FR-SET-004 | Invalid stored settings fall back per field. | High | TC-SET-03, TC-STO-07 | None |
| FR-AUD-001 | Music and effects have independent levels. | High | TC-AUD-01, TC-AUD-10 | DV-22 |
| FR-AUD-003 | App audio stops while an ad is shown. | High | TC-AUD-02, TC-AUD-04, TC-AUD-07 | DV-15 |
| FR-AUD-004 | Sound is never the only signal. | High | TC-AUD-03, TC-AUD-08, TC-AUD-09, CT-17 | RV-10 |
| FR-LIFE-002 | Returning to a live process restores the same screen. | High | TC-LIF-02 | DV-10, DV-20 |
| FR-LIFE-003 | After process death the app starts in the library. | High | TC-LIF-03 | DV-11, DV-20 |
| FR-LIFE-004 | First launch needs no setup. | High | **None** | DV-12 |
| FR-LIFE-005 | The screen stays on while the user plays. | Medium | TC-SES-17, TC-SES-18 | DV-13 |
| FR-LOC-001 | The interface is available in Spanish, and no user-visible text is written in code, scenes or resources. | High | TC-LOC-01, TC-LOC-04, CT-16 | None |
| FR-LOC-002 | The initial language follows the device among the active languages. | High | TC-LOC-02 | None |
| FR-LOC-003 | The user can override the language when there is a choice. | High | TC-LOC-03, TC-SET-01 | None |
| FR-LOC-004 | Text fits in every active language. | High | TC-LAY-01, TC-LOC-05 | RV-16 |
| FR-LOC-005 | A language can be added without changing code. | High | TC-LOC-03, TC-LOC-04 | None |
| FR-DIAG-001 | The app keeps bounded local counters of runs, ads and errors. | Medium | TC-DIA-01, TC-DIA-02, TC-DIA-03, TC-DIA-04, TC-DIA-05, TC-DIA-06 | None |
| FR-ERR-001 | User-visible errors are short, translated and offer one way forward. | High | TC-ERR-01 | RV-16 |
| FR-ERR-002 | A storage failure does not stop play. | High | TC-ERR-02, TC-STO-01, TC-STO-05, TC-STO-06, TC-STO-09 | None |
| FR-ERR-003 | An empty library is handled. | High | TC-LIB-07 | None |
| NFR-PERF-002 | Cold start is quick. | High | TC-LIB-08 | DV-05 |
| NFR-PERF-003 | Games load quickly. | High | **None** | DV-03 |
| NFR-PERF-004 | Memory does not grow with use. | High | TC-SES-15, TC-SES-16, TC-NAV-02, TC-CHK-04, CT-04, CT-14 | DV-02 |
| NFR-PERF-005 | Weaker devices have a way to keep play smooth. | High | TC-VIS-03, TC-CHK-13 | DV-21 |
| NFR-SIZE-001 | The download stays small. | High | **None** | RV-04 |
| NFR-ACC-002 | Meaningful graphics have contrast. | High | TC-VIS-01 | RV-06 |
| NFR-ACC-007 | Controls are simple. | High | TC-INP-01, TC-INP-02, TC-CHK-14, CT-19, CT-20 | RV-09 |
| NFR-ACC-008 | Text is large enough. | High | TC-LAY-02 | None |
| NFR-COMPAT-002 | The layout suits phones in portrait. | High | TC-LAY-01, TC-LAY-03, TC-LAY-04 | DV-18 |
| NFR-COMPAT-003 | Tablets and unfolded foldables work. | Medium | TC-LAY-01, TC-LAY-04 | None |
| NFR-SEC-002 | The app stores no personal data of its own. | High | TC-CHK-08 | RV-15 |
| NFR-MAINT-002 | The ad provider is replaceable. | High | TC-CHK-01, TC-CHK-09, TC-CHK-11, TC-CHK-18 | None |
