class_name AdUnits
extends RefCounted
## Ad unit identifiers and consent test values
## (docs/services/advertising.md#which-provider-and-which-identifier). Not secret.

## Google's test interstitial.
const TEST_INTERSTITIAL := "ca-app-pub-3940256099942544/1033173712"
## Empty until the owner has an AdMob account. Empty means no provider is contacted.
const LIVE_INTERSTITIAL := ""

## 0 off, 1 EEA, 2 outside the EEA. Changed locally for DV-16, never committed.
const CONSENT_TEST_REGION := 0
## Hashed device IDs printed by the consent SDK. Never committed.
const CONSENT_TEST_DEVICES: Array[String] = []


## The live unit only for a build that is not debug and has the feature live_ads.
static func select(debug_build: bool, live_ads: bool) -> String:
	if not debug_build and live_ads:
		return LIVE_INTERSTITIAL
	return TEST_INTERSTITIAL


## An empty identifier means that no provider is contacted.
static func is_usable(unit: String) -> bool:
	return not unit.is_empty()
