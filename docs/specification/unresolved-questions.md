# Unresolved questions

Only decisions that need the product owner. Technical questions belong in issues.

## Open

| ID | Question | Why it matters | Default used until answered |
| --- | --- | --- | --- |
| Q-003 | Does the owner accept publisher name **Bitlumbre Games** and application ID **`com.bitlumbre.retroconsole`**? | The application ID cannot be changed after publishing. | Use both as proposed values. They must be confirmed before any store upload. |
| Q-007 | Is Brazil included, and if so, is Portuguese needed? | It is part of Latin America, but the chosen languages are Spanish and English. | Include Brazil, in English and Spanish only. Externalized text allows Portuguese later. |

Notes on Q-003 (2026-12-22): a web search found no exact match for "Bitlumbre". Similar names exist in other sectors (Bitlume, Bitlumens). This is not a trademark or domain check. "FXN Games" was discarded because it resembles existing Android publishers.

## Answered by the owner

| ID | Answer | Date | Consequences to specify |
| --- | --- | --- | --- |
| Q-001 | General audience, 13+; not directed at children | 2026-12-22 | Design and store material must not appear directed at children. Policy obligations are still to be verified in #37. |
| Q-002 | Spanish and English for now | 2026-12-22 | Externalize all text; fonts must cover both languages. |
| Q-004 | United States and Latin America | 2026-12-22 | #37 checks United States federal and state rules and the main Latin American markets. Keep the consent mechanism, and do not assume it is unnecessary outside Europe. |
| Q-005 | No Google Play Console or AdMob account yet | 2026-12-22 | A personal account created now must run a closed test with at least 12 testers, opted in for 14 continuous days, before applying for production ([Google](https://support.google.com/googleplay/android-developer/answer/14151465)). Include it in the release plan, #35. Development uses only Google test ad units. |
| Q-006 | One device: Samsung Galaxy S21 FE | 2026-12-22 | Use it for device tests and record its Android version and chipset first. One device cannot validate low-end performance, so those targets remain hypotheses. |
