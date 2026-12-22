# Unresolved questions

Only decisions that need the product owner. Technical questions belong in issues.

## Open

None of these stops the specification; the provisional value is used until the owner answers.

| ID | Question | Provisional value | Why it matters |
| --- | --- | --- | --- |
| Q-009 | May all ads be non-personalized, for every user? | **Yes** (`TEEN` treatment for all) | The audience includes ages 13 to 17, and Brazilian law forbids profiling minors for ads. Income per ad is probably lower, by an unknown amount. The alternatives are [compared here](../product/privacy-and-compliance.md#ads-for-a-user-of-unknown-age) |
| Q-010 | Which countries does the first release include, given that **there is no budget for a lawyer** (owner, 2026-12-22)? | No age signals in the MVP; first release without Brazil and the United States, until their questions are settled with free official help or the owner accepts the risk in writing in a chat | Laws on minors in apps may demand a representative in Brazil or the use of Google's age signal. Google Play documents availability by country, not by US state, so Texas and California cannot be left out alone. See [without a lawyer](../product/privacy-and-compliance.md#without-a-lawyer) |
| Q-011 | Who is named as responsible in the privacy policy, with which postal address and contact e-mail, and where is the page hosted? | Empty; a release build without the address is refused | Google Play needs a public page with a contact. Mexican law asks for the identity and **address** of the responsible person, which would be public |

## Answered by the owner

| ID | Answer | Date | Consequences to specify |
| --- | --- | --- | --- |
| Q-001 | General audience, 13+; not directed at children | 2026-12-22 | Design and store material must not appear directed at children. Policy obligations are in [privacy](../product/privacy-and-compliance.md#audience). |
| Q-002 | Spanish, English and Brazilian Portuguese | 2026-12-22 | All three ship in the MVP. Externalize all text; fonts must cover all three, including ã, õ and ç; layouts must tolerate different text lengths; the store listing and privacy policy need all three. |
| Q-003 | Publisher **Faxavi Games**; application ID **`com.faxavi.retroconsole`**; store title **Faxavi Retro Experience** | 2026-12-22 | "Retro Console" stays as the project's working name. A web search found no exact match for "Faxavi"; domain, Google Play and trademark checks are still pending and belong to #38. Finish them before the first store upload, because the ID is permanent after that. |
| Q-004 | United States and Latin America, including Brazil | 2026-12-22 | Findings by market are in [privacy](../product/privacy-and-compliance.md#markets). Keep the consent mechanism, and do not assume it is unnecessary outside Europe. |
| Q-005 | No Google Play Console or AdMob account yet | 2026-12-22 | A personal account created now must run a closed test with at least 12 testers, opted in for 14 continuous days, before applying for production ([Google](https://support.google.com/googleplay/android-developer/answer/14151465)). Include it in the release plan, #35. Development uses only Google test ad units. |
| Q-006 | One device: Samsung Galaxy S21 FE | 2026-12-22 | Use it for device tests and record its Android version and chipset first. One device cannot validate low-end performance, so those targets remain hypotheses. |
| Q-007 | Yes, Brazil is included, with Portuguese | 2026-12-22 | See Q-002 and Q-004. |
| Q-008 | The MVP ships without screen reader (TalkBack) support | 2026-12-22 | Godot 4.7.2 has no screen reader support on Android. The other accessibility requirements (NFR-ACC) stay in force. #38 mentions the limitation where the store listing asks. |
