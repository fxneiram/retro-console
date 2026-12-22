# Specification state

Snapshot rewritten at the end of every run. History is in #1.

- **Last run:** 2026-12-22 13:51 UTC
- **Progress:** 3 of 37 work issues done (excludes the log and two epics)
- **Done:** #2, #4, #11
- **In progress:** none
- **Blocked:** none
- **Next:** #5 user journeys, which unlocks #6 and then the critical chain #12 to #15. #21 advertising provider is also ready; #3 is ready but needs an Android SDK.

## Decisions in force

- ADR-0001 (Accepted): Godot 4.7.2-stable, minimum SDK 24, target SDK 36
- ADR-0002 (Proposed): AdMob through the Poing Studios plugin
- ADR-0003 (Accepted): no application Autoloads; `App` owns and injects the services
- Requirements baseline: 79 requirements, 38 critical, in [requirements.md](../product/requirements.md)

## Main risks

- Ad plugin on Godot 4.7.2 is documented but untested (#3). The test needs an Android SDK and preferably a device.
- Godot 4.7.2 has no screen reader support on Android (Q-008).
- Android 16 stops sending the legacy back event to apps targeting API 36; #16 and #32 must verify how Godot 4.7.2 handles Back.
- The only test device is a Galaxy S21 FE, so low-end performance stays unvalidated.
- A new personal Google Play account adds at least 14 days of closed testing with 12 testers before production.

## Owner input

Q-001 to Q-007 were answered on 2026-12-22. Q-008 (no screen reader support in the MVP) is open with a provisional yes.
