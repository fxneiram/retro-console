# Specification state

Snapshot rewritten at the end of every run. History is in #1.

- **Last run:** 2026-12-22, bootstrap
- **Progress:** 1 of 37 work issues done (excludes the log and two epics)
- **Done:** #2
- **In progress:** none
- **Blocked:** none
- **Next:** #4 requirements catalogue, then #21 advertising provider

## Decisions in force

- ADR-0001 (Accepted): Godot 4.7.2-stable, minimum SDK 24, target SDK 36
- ADR-0002 (Proposed): AdMob through the Poing Studios plugin

## Main risks

- Ad plugin on Godot 4.7.2 is documented but untested (#3). The test needs an Android SDK and preferably a device.
- The only test device is a Galaxy S21 FE, so low-end performance stays unvalidated.
- A new personal Google Play account adds at least 14 days of closed testing with 12 testers before production.

## Owner input

Q-001, Q-002, Q-004, Q-005 and Q-006 were answered on 2026-12-22. Q-003 and Q-007 are open with working defaults.
