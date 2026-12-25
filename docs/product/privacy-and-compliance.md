# Privacy, consent and audience

- **Issue:** #37
- **Requirements:** FR-PRIV-001 to FR-PRIV-003, FR-ADS-005, FR-DIAG-002, NFR-SEC-001, NFR-SEC-002
- **Depends on:** [ADR-0002](../adr/ADR-0002-ad-provider.md), [advertising](../services/advertising.md), [persistence](../services/persistence.md), [diagnostics](../services/diagnostics.md)
- **Used by:** #3 (experiment), #32 (manifest), [release process](../android/release-process.md) (store declarations), #36 (tests), #38 (listing)

This document sets the data boundaries of the app and lists what remains legally open. **It is not legal advice.** Laws were read to find obligations that could change the design; whether and how they bind Faxavi Games is a question for a lawyer. Entries are marked:

- **Fact**: stated by the linked official source.
- **Decision**: our choice for this product.
- **Open**: not answered here; see [Legal questions](#legal-questions).

## Summary of decisions

| # | Decision | Status |
| --- | --- | --- |
| PD-1 | The app is for a general audience of 13 and over and is not directed at children | Owner, Q-001 |
| PD-2 | The app neither asks for nor stores an age | Decision |
| PD-3 | Every ad request, for every user, carries the age treatment `TEEN`, so ads are **not personalized** | **Provisional**, Q-009 |
| PD-4 | The highest content rating accepted for an ad is `G` | Decision; it fits [every content rating](store-and-ip.md#content-rating-and-ads) that the app may get. Until 2026-12-23 it was `PG` |
| PD-5 | Only the ad provider's SDKs (ads and consent) transmit data. No analytics, crash reporting or age signal SDK | Decision; age signals are reconsidered before Brazil or the United States is added |
| PD-6 | Two consent messages are published: European regulations and US states | Decision |
| PD-7 | One privacy policy in Spanish at one public address; other languages are added with the app's | Decision; address and contact are Q-011 |

## Data inventory

### Stored on the device by the app

Origin: created by the app or chosen by the player. None is transmitted.

| Data | File | Purpose | Kept until |
| --- | --- | --- | --- |
| Music and effects level, screen effects, language | `settings.json` | Apply the player's choices | *Clear storage* or uninstall |
| Best score of each game | `records.json` | Show the record | *Erase records*, *Clear storage* or uninstall |
| Counters of runs, ads and errors; time in the foreground; the 20 latest errors with time and app version | `diagnostics.json` | Examine a fault on that device | As records |

Each file may have a temporary file and a backup with the same content and lifetime. Fields are in [persistence](../services/persistence.md) and [diagnostics](../services/diagnostics.md#stored-document). There is no name, account, contact, location or identifier.

### Stored on the device by third parties

| Data | Origin | Purpose | Kept until |
| --- | --- | --- | --- |
| Consent status and the encoded privacy choice | Consent SDK (UMP), from the user's answer | Remember the choice; the ad SDK reads it | *Clear storage* or uninstall |
| Cached ads and internal state | Ad SDK | Show ads | Controlled by the SDK |

### Transmitted

| Data | Origin | Recipient | Purpose | When |
| --- | --- | --- | --- | --- |
| IP address, from which an approximate location is estimated | Ad SDK | Google | Advertising, analytics, fraud prevention | From its initialization |
| Product interactions: launches, taps, ad views | Ad SDK | Google | Same | Same |
| Diagnostics: crash logs, launch time and similar | Ad SDK | Google | Same | Same |
| Device and account identifiers, including the advertising ID and the app set ID | Ad SDK | Google | Same | Same |
| Request for the consent status | Consent SDK | Google | Find out whether a message applies | Every start |
| An ordinary web request | Browser, after a tap on *Privacy policy* | Host of the page | Show the policy | On demand |

**Fact:** the first four rows and TLS encryption in transit are Google's description of the Next-Gen SDK. ([Google](https://developers.google.com/admob/android/next-gen/privacy/play-data-disclosure)) **Not verified:** what the consent SDK sends, and whether the plugin's own code sends anything. The traffic was not examined in #3.

Outside the app, Google Play supplies crash and installation statistics, and a user may write to the contact address. The operator then holds that message; see [Handling requests](#handling-requests).

### Boundaries

1. The app's own code makes no network request (FR-DIAG-002).
2. No game, record, setting or diagnostic value is passed to the ad SDK.
3. The app requests no location permission. **Fact:** from SDK 1.7.0 coarse location collection is on by default, and the SDK uses the Android location only if the user has allowed it. ([Targeting](https://developers.google.com/admob/android/next-gen/targeting)) The chosen plugin contains 1.4.0. The build [removes any location permission](../android/permissions.md#removed) from the merged manifest, so an update cannot change this silently.
4. The app takes no part in Android backup.
5. A new SDK, or a new version of the ad SDK, requires this inventory and the store declarations to be checked again.

## Audience

### General and child audience compared

| Topic | General audience 13+ (chosen) | Children included |
| --- | --- | --- |
| Google Play age groups | 13–15, 16–17, 18 and over. Google notes that the first two may count as children in some places ([source](https://support.google.com/googleplay/android-developer/answer/9867159?hl=en)) | Any group under 13 |
| Families Policy | Not triggered by an age group under 13. The local meaning of "child" still matters | Applies in full ([source](https://support.google.com/googleplay/android-developer/answer/9893335?hl=en)) |
| Ad SDK | Any that follows the general policies | For children and users of unknown age, only versions that are self-certified for Families. Not checked for the plugin's version |
| Personalized ads | Not forbidden by the Families Policy; see [Brazil](#brazil) | Forbidden for children |
| Advertising ID | May be transmitted | Must not be transmitted if the app is only for children |
| Age screen | Not required by the Families Policy | A neutral one, if older users are also addressed |
| Listing and art | Must not look made for children. Youthful animation or young characters can lead to rejection (same source as row 1) | Free |
| COPPA (United States) | Applies on **actual knowledge** that a user is under 13 ([FTC](https://www.ftc.gov/business-guidance/resources/complying-coppa-frequently-asked-questions)) | Applies. Parental consent before collection of personal information, which includes persistent identifiers |

**Being "13+" is not a statement that protects by itself.** The FTC says that a service may be directed to children although its terms exclude them. It considers subject, visual content, animated characters, music, advertising and evidence about the audience (same source).

### What follows for the design

- **No mascots, child characters, toy imagery or childish wording** in the app, icon, listing or our own promotion. #7, #27 to #31 and #38 apply this. Simple rules and bright colours are not avoidable in this genre, so the doubt does not vanish; it is LQ-2.
- **No age question (PD-2).** The FTC does not require one from a general-audience service. An answer below 13 would create the actual knowledge that starts COPPA duties, and the app needs no age for anything it does. If the owner later chooses an age question, it must be neutral: a box "I am over 12" is not.
- If Google treats the app as directed at children, or evidence shows a large audience under 13, the decision returns to the owner before the next release. Changing the declared audience is not a technical fix.

## Ads for a user of unknown age

**Facts**

- Google's SDK offers an age treatment for ad requests: `UNSPECIFIED` (default), `TEEN` and `CHILD`. `TEEN` disables personalized ads and remarketing and adds protections for teenagers. `CHILD` also withholds the advertising ID and disables third-party ad vendors. ([AdMob](https://support.google.com/admob/answer/6219315?hl=en))
- Ads are personalized by default. The older tags for child-directed treatment and age of consent are deprecated; *true* in either is treated as `CHILD`. If several signals exist, the most restrictive one applies. ([Targeting](https://developers.google.com/admob/android/next-gen/targeting))
- Brazilian Law 15.211/2025, art. 22, forbids profiling to direct commercial advertising at children **and adolescents**. ([Law](https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm)) Our declared audience includes adolescents, and the app cannot tell who they are.

| Option | Consequence |
| --- | --- |
| A. `UNSPECIFIED` for all | Personalized ads for users who may be 13 to 17. Conflicts with the Brazilian rule if the app falls under it |
| **B. `TEEN` for all** | One rule for everyone, nothing to ask or store. Income per ad is probably lower; by how much is unknown |
| C. `CHILD` for all | Less data, but presents a general-audience app as one for children and removes more demand |
| D. Ask for the age, then A or B | An extra screen before the library against FR-LIFE-004, an age to store, and unreliable answers |
| E. `TEEN` in Brazil only | The app would need the user's country, which it cannot read reliably, and minors elsewhere would be profiled |

**Decision (provisional, Q-009): option B.** It is reversible in one constant. The opposite order, starting personalized and restricting later, would already have processed the data.

### Request configuration

`AdMobProvider` applies it as part of `initialize`, directly **after** the SDK has started and before the first ad request. Set earlier, it would be lost ([how](../services/advertising.md#applying-the-request-configuration)). It is constant, does not depend on the consent answer and is never relaxed at run time.

| Setting | Value |
| --- | --- |
| Age treatment | `TEEN` |
| Maximum ad content rating | `G` |
| Tag for under age of consent in the **consent** request | Not set. The app does not know that a user is under age |

**Observed in #3:** plugin 5.1.0 does not expose the age treatment, but SDK 1.4.0 has it, and it can be set from GDScript. A test ad loaded with `TEEN` and `G` ([experiment](../android/compatibility-experiment.md#request-configuration)). Order of preference:

1. `TEEN`, set directly in the SDK and read back.
2. If that fails, for example after an update: the older tag for age of consent with *true*, which the plugin has and Google treats as `CHILD`: stricter, never looser. Also read back.
3. If neither can be confirmed, no ad is requested. Falling back to `UNSPECIFIED` is not allowed.

**Not verified:** the content of the encrypted request; the values were read from the SDK. The SDK starts a moment before it has the configuration. No ad is requested in that time, but what the SDK itself sends then was not examined.

## Consent

| Region | What the consent SDK shows | At the start | *Privacy options* in *Settings* |
| --- | --- | --- | --- |
| EEA, United Kingdom, Switzerland | European regulations message | Yes, until answered | Yes |
| US states that Google covers | US state regulations message (opt-out) | No | Yes |
| Latin America, including Brazil, and other US states | None | No | Only if the provider reports it as required or unknown |

**Fact:** message types and their moments. ([AdMob](https://support.google.com/admob/answer/10114020)) The page does not list the states. The European markets are not targets, but a user can travel there, so the message is published anyway. Its targeting stays on the European regions, not *Everywhere*.

- **Revisiting the choice.** Wherever a message applies, *Privacy options* reopens the provider's form (FR-PRIV-002). If the app cannot learn whether it applies, the entry is shown ([ADR-0002](../adr/ADR-0002-ad-provider.md#decision)). The entry is reachable in *Library* and *Paused*, therefore in at most three taps.
- After a change, an ad loaded under the earlier choice is discarded ([states](../services/advertising.md#states)).
- **US opt-out.** The consent SDK can write the opt-out signal, and the ad SDK respects it. ([US states](https://developers.google.com/admob/android/next-gen/privacy/us-states)) The app adds no code. Restricted data processing for everybody is possible as well; it is part of LQ-4.
- Google also offers *ads personalization controls* for users outside those regions (same AdMob page). It is **not** enabled under PD-3: it would offer a choice that changes nothing. If Q-009 is answered with personalized ads, it is enabled, so that every user has a way to refuse.
- The messages exist only after they are created in the AdMob account. That is a [release step](../android/release-process.md#accounts-once); without them no form ever appears.

## Markets

### United States

- **COPPA:** see [Audience](#general-and-child-audience-compared).
- **State privacy laws:** technical support is the row above. Which states' laws reach a publisher of this size is LQ-4.
- **Age laws for app stores.** **Fact:** Google Play returns age signals in Texas, will do so in California from January 2027 and later in Alabama. It says that it does not demand their use and that developers must determine whether the laws apply to them. ([Regions](https://developer.android.com/distribute/age-appropriate-experiences/regional-protections), [Play Console Help](https://support.google.com/googleplay/android-developer/answer/16569691?amp=&hl=en)) The Californian law is AB 1043; its official text did not open on 2026-12-22 and was **not read**.

### Brazil

Law 15.211/2025 (*ECA Digital*) is in force since 17 March 2026. **Facts** from the [law](https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2025/lei/l15211.htm), its [decree](https://www.planalto.gov.br/ccivil_03/_ato2023-2026/2026/decreto/d12880.htm) and Google:

| Rule | Relevance |
| --- | --- |
| Covers products directed at minors **or likely to be accessed** by them: likely use and attractiveness, ease of access, or significant risk | A free, simple game may well qualify: LQ-1 |
| Art. 7: the most protective privacy setting by default | Met by PD-3 as far as we can see |
| Arts. 22 and 26: no profiling of minors for advertising | PD-3 |
| Art. 14: suppliers receive the age information of the stores. Google says that apps likely to be accessed by minors must take the age range from the store ([Google](https://support.google.com/googleplay/android-developer/answer/6223646?hl=en)) | Q-010 |
| Art. 20: no loot boxes in games for minors | None exist |
| Art. 40: a legal representative in Brazil. Art. 39 adapts several duties, including this one, to the size and nature of the service | LQ-1; Brazil is not in the first release |
| Art. 35: fines up to 10 % of the group's income in Brazil, at most R$ 50 million for each infringement | Reason not to guess |

**LGPD**, [Law 13.709/2018](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709.htm). **Facts:** it covers data collected from people in Brazil (art. 3); needs a legal basis (art. 7); demands clear information on purpose, controller, sharing and rights (art. 9); requires the best interest of minors, and parental consent for children (art. 14); forbids making a game depend on more data than strictly necessary (art. 14 §4); gives rights of access and deletion, among others (art. 18); limits international transfers (art. 33); and requires a published data protection contact (art. 41). The [ANPD resolution 2/2022](https://www.gov.br/anpd/pt-br/acesso-a-informacao/institucional/atos-normativos/regulamentacoes_anpd/resolucao-cd-anpd-no-2-de-27-de-janeiro-de-2022) concerns small operators; it was found but not read. The legal basis for the ad SDK is LQ-3.

### Mexico and the rest of Latin America

Mexico's [federal law of 2025](https://www.diputados.gob.mx/LeyesBiblio/pdf_mov/Ley_Federal_de_Proteccion_de_Datos_Personales-Posesion-Particulares.pdf): **facts:** the privacy notice must state the **identity and address** of the controller, the data, the purposes, how to limit use, how to exercise the rights and how changes are announced (art. 15). Tacit consent is valid if the notice was made available and the person does not object (art. 7).

Argentina, Chile, Colombia, Peru and the other countries were **not examined**. Until LQ-5 is answered, the policy is written to the strictest contents found for Brazil and Mexico, without claiming that this suffices.

### Age signals

**Facts:** Google's Play Age Signals API gives an app the age range of some users. The data may be used only for age-appropriate content and experiences required by law, **not for advertising, profiling or analytics**. It works only in apps updated by Google Play. ([Overview](https://developer.android.com/google/play/age-signals/v3/overview))

**Decision: not integrated in the MVP.** Every player gets the same content, which suits the youngest declared group, and the most protective ads we can choose without becoming an app for children. A signal would therefore change nothing inside the app. It would also need another native plugin, and could reveal a user under 13, which starts COPPA duties.

A law may nevertheless demand that the signal be *requested*, whatever the app does with it. If the legal answer is yes, a new issue specifies a component beside `AdsService`, with its own provider interface; games and the session stay unchanged. **Condition:** there is no production release in Brazil or the United States before LQ-1 and LQ-6 are settled, see [without a lawyer](#without-a-lawyer). Texas and California cannot be excluded alone: Google Play documents availability by country or region of the user's account and mentions no option for US states. ([Google](https://support.google.com/googleplay/android-developer/answer/7550024?hl=en))

## Store declarations

Provisional answers for the [release checklist](../android/release-process.md#c-store-declarations). They are checked again with the shipped SDK version and the live form.

### Data safety

**Fact:** *collected* means transmitted off the device, also by an SDK; data that is processed only on the device is not declared; a location inferred from the IP address is. ([Google](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en))

| Question | Answer |
| --- | --- |
| Does the app collect or share data? | Yes, both, through the ad SDK |
| Approximate location | Collected and shared |
| App interactions | Collected and shared |
| Crash logs; diagnostics | Collected and shared |
| Device or other IDs | Collected and shared |
| Purposes | Advertising or marketing; analytics; fraud prevention, security and compliance |
| Encrypted in transit | Yes |
| Can users request deletion? | No, unless the owner sets up a process: the developer holds no data of the user |
| Everything else, including scores and settings | Not collected |

### Other declarations

| Declaration | Answer |
| --- | --- |
| Contains ads | Yes |
| Target age groups | 13–15, 16–17, 18 and over |
| Advertising ID | Used, for advertising and fraud prevention, while the permission is in the [merged manifest](../android/permissions.md#allowed). The current form was not read |
| Content rating | Questionnaire answered by the owner; ads, no purchases, no user interaction |
| Privacy policy | The address of PD-7 |

## Privacy policy

**Fact:** Google Play requires it in the Play Console **and** in the app. The page must be public, active, not limited by region, not editable by visitors and not a PDF. It names the app or the developer of the listing and is clearly labelled as a privacy policy. ([User Data](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en))

**Decision:** one address for all languages. The first version is in Spanish; a language added to the app is added to the same page. The address is one constant of `Shell`. A release build with an empty address fails the [release checklist](../android/release-process.md#a-candidate).

The text must contain:

1. The label "Política de privacidad", the app name *Faxavi Retro Experience*, the publisher *Faxavi Games* and the date of the last change.
2. Identity, address and privacy contact of the responsible person (Q-011).
3. The data of the [inventory](#data-inventory): what stays on the device, and what Google receives, why, and a link to Google's own policy.
4. That ads are not personalized, while PD-3 applies.
5. That data is encrypted in transit and may be processed outside the user's country.
6. How long data is kept, and how to erase it: *Erase records*, *Clear storage*, uninstall; and that the advertising ID can be reset or deleted in Android's settings.
7. How to change the consent choice, and where the entry appears.
8. The user's rights and how to exercise them.
9. The audience: 13 and over, not directed at children, and what a parent can do.
10. How changes are announced.

The [Spanish draft](privacy-policy-es.md) exists; the owner completes and publishes it. A lawyer's review is desirable but not available for now ([without a lawyer](#without-a-lawyer)).

### Handling requests

A person who writes to the contact address is told that the developer holds no data about players, how to erase local data and how to manage the data held by Google. The message is deleted when the matter ends. If someone reports that a player is under 13, no further data is asked for and the case is LQ-2.

## Legal questions

None is answered by assumption. "Until answered" is the behaviour that the specification uses.

| ID | Question | Until answered | Blocks |
| --- | --- | --- | --- |
| LQ-1 | Does Brazil's Law 15.211/2025 cover this app as "likely to be accessed" by minors? If so, are a representative in Brazil, the age signal and other duties required from a publisher of this size? | Act as if the advertising rules apply | Release in Brazil |
| LQ-2 | Could these games be considered directed at children by the FTC or Google? What must be done after a report about a player under 13? | General audience; no childish presentation | Production release |
| LQ-3 | Which LGPD legal basis covers the ad SDK, is prior consent needed although ads are not personalized, and who is the data protection contact? | No consent form in Brazil; policy link in *Settings* | Release in Brazil |
| LQ-4 | Which US state privacy laws reach this publisher, and is restricted data processing advisable for everyone? | Google's US message; its opt-out signal | Production release in the US |
| LQ-5 | What do Mexico and the other Latin American countries demand, in particular a notice before the first collection? | Policy in *Settings* and in the store listing | Release in each country |
| LQ-6 | Do the laws of Texas, California and other states oblige a developer to request the age signal even if it changes nothing? | Not requested | Release in the United States |

### Without a lawyer

The owner has no budget for legal advice (2026-12-22). The questions stay open; the lack of advice does not answer them. Until that changes:

1. **Development is not affected.**
2. **Free official help first.** The FTC invites questions about COPPA at CoppaHotLine@ftc.gov ([FAQ](https://www.ftc.gov/business-guidance/resources/complying-coppa-frequently-asked-questions)), which suits LQ-2. For LQ-1 and LQ-3 the ANPD, and for LQ-5 each national authority, are asked through their public channels; which ones answer such questions was not checked. An answer from staff is guidance, not a guarantee.
3. **Smaller first release (accepted by the owner, Q-010).** The app starts in Spanish-speaking Latin America. Brazil and the United States are left out and may be added later. This lowers the exposure and the income. LQ-5 remains for the countries that are included.
4. **The owner may accept a remaining risk**, by country, in a chat with Claude. It is then recorded as accepted, not as resolved.

They do not block development: every answer that we can foresee changes a constant, a console setting, the list of countries or adds one component.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| The configuration has `TEEN` and `G`, or the stricter fallback, is set after the SDK has started and before the first `load_ad`, and is read back | Review; Device, DV-16 | FR-PRIV-003 |
| Every consent status and region setting of the provider: form, *Privacy options*, no request without permission | Device, DV-16 | FR-ADS-005, FR-PRIV-002 |
| *Privacy options* absent only for "not required" | Scene, mock | FR-PRIV-002 |
| The policy opens, or its address is shown | Device, DV-17 | FR-PRIV-001 |
| No network class in the app's own code | Automated search | FR-DIAG-002 |
| Stored fields equal the inventory | Review of the three schemas | NFR-SEC-002 |
| No location permission in the merged manifest | Review, [permissions](../android/permissions.md#validation) | NFR-SEC-001 |
| Declarations equal the disclosure of the shipped SDK version | Review at each release, RV-20 | FR-PRIV-001 |

## Evidence

All sources were read on 2026-12-22, as stored copies dated between 2 November and 22 December 2026 and through a summarizing tool. Quotations of laws must be taken from the originals. Google's disclosure page names version 25.6.0 although it belongs to the Next-Gen SDK, whose plugin version is 1.4.0; the declarations are therefore repeated with the shipped version.
