# Unresolved questions

Only decisions that need the product owner. Technical questions belong in issues.

## Open

| ID | Question | Provisional value in use | Effect of a different answer |
| --- | --- | --- | --- |
| Q-008 | Is it acceptable that the MVP does not support screen readers (TalkBack)? Godot 4.7.2 has no screen reader support on Android. | Yes. The MVP ships with contrast, touch size, reduced effects and non-colour cues, and #38 mentions the limitation where the store listing asks. | Supporting it would need a custom Android plugin or a later engine version that supports it, so scope, ADR-0001 and the schedule would change. |

## Answered by the owner

| ID | Answer | Date | Consequences to specify |
| --- | --- | --- | --- |
| Q-001 | General audience, 13+; not directed at children | 2026-12-22 | Design and store material must not appear directed at children. Policy obligations are still to be verified in #37. |
| Q-002 | Spanish, English and Brazilian Portuguese | 2026-12-22 | All three ship in the MVP. Externalize all text; fonts must cover all three, including ã, õ and ç; layouts must tolerate different text lengths; the store listing and privacy policy need all three. |
| Q-003 | Publisher **Faxavi Games**; application ID **`com.faxavi.retroconsole`**; store title **Faxavi Retro Experience** | 2026-12-22 | "Retro Console" stays as the project's working name. A web search found no exact match for "Faxavi"; domain, Google Play and trademark checks are still pending and belong to #38. Finish them before the first store upload, because the ID is permanent after that. |
| Q-004 | United States and Latin America, including Brazil | 2026-12-22 | #37 checks United States federal and state rules and the main Latin American markets, including Brazil's data protection law (LGPD). Keep the consent mechanism, and do not assume it is unnecessary outside Europe. |
| Q-005 | No Google Play Console or AdMob account yet | 2026-12-22 | A personal account created now must run a closed test with at least 12 testers, opted in for 14 continuous days, before applying for production ([Google](https://support.google.com/googleplay/android-developer/answer/14151465)). Include it in the release plan, #35. Development uses only Google test ad units. |
| Q-006 | One device: Samsung Galaxy S21 FE | 2026-12-22 | Use it for device tests and record its Android version and chipset first. One device cannot validate low-end performance, so those targets remain hypotheses. |
| Q-007 | Yes, Brazil is included, with Portuguese | 2026-12-22 | See Q-002 and Q-004. |
