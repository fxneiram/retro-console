# ADR-0009: One ad position before the result, behind a replaceable provider

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #22
- **Requirements:** FR-ADS-001 to FR-ADS-007, NFR-MAINT-002. **Changes** FR-ADS-002 and FR-GAME-007

## Context

The charter names three possible positions for an interstitial: after a completed game, on return to the library, and between games. The first version of the requirements placed it after the buttons of *Result*: *Play again* → ad → new run, and *Library* → ad → library.

## Problem

Is that position permitted, and what does the app need to know about ads?

## Verified facts (2026-12-22)

- Google Play forbids interstitials that appear unexpectedly, and names the beginning of a game level. It explains that a user who presses a button to start does not expect an ad, and that the end of a level is an expected place. ([Policy](https://support.google.com/googleplay/android-developer/answer/9857753?hl=en), [explanation](https://support.google.com/googleplay/android-developer/answer/12271244?hl=en))
- AdMob recommends the ad before the break page and before any *Continue* or *Next level* button, because an ad after such a button surprises and leads to accidental clicks. It recommends a delay before the ad in apps with frequent taps. ([AdMob](https://support.google.com/admob/answer/6201350?hl=en))

## Options considered

### A. After the buttons of *Result* (previous design)
- Advantages: the score is seen first.
- Disadvantages: *Play again* starts a run, so its ad falls on the beginning of a level. It contradicts the AdMob recommendation. It also needs a countdown after the ad and a stored destination.

### B. Only after *Library*
- Advantages: the smallest change.
- Disadvantages: still an ad after a button; players who repeat a game would hardly see one.

### C. Between the end of the run and *Result*
- Advantages: exactly the recommended order; one position; no ad ever follows a button; the session loses the destination and the countdown after an ad.
- Disadvantages: the player waits for the full result. The final score stays visible on the card.

For the abstraction: a direct use of the plugin in `AdsService` (tests need the plugin), one provider interface, or one interface each for consent and ads (two objects that always change together).

## Decision

1. Option C, with a card of 1 s (H) before the ad.
2. One abstract class, `AdProvider`, with a mock and one real implementation. `AdsService` holds all rules that do not depend on the provider.
3. The frequency rule is a pure function of five values. The history is not stored.
4. Retries happen only at the end of a run.
5. Live ads need an explicit export feature.

Details are in [advertising](../services/advertising.md).

## Rationale

Ads are the only income, so losing the account or the store listing is the largest risk of this domain. Option C removes the doubtful case instead of arguing for it, and it is also the simplest for the code.

## Consequences

- FR-ADS-002, FR-GAME-007, the user flows, the screens and the session states were updated together with this record.
- *Play again* always starts a run at once. The countdown exists only after a pause.
- `AdsService.Placement` is gone: with one position there is nothing to name.
- Opening an ad, failing and running out of time have the same consequence for the session.

## Risks

- **The numbers are hypotheses**: 3 and 2 runs, 180 s, 1 s, and since #100 three minutes of play that count as enough runs. They are constants in one place.
- **Policies change.** The check is repeated before the first upload.
- **Behaviour of the plugin** was tried with test ads on one phone ([experiment](../android/compatibility-experiment.md)). Slow networks and live ads were not.

## Validation requirements

See [validation](../services/advertising.md#validation).
