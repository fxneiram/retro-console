# ADR-0002: AdMob through the Poing Studios plugin

- **Status:** Proposed. Not binding until #21 is done.
- **Date:** 2026-12-22
- **Issue:** #21

## Context

The MVP plans interstitial ads behind an abstraction owned by the application, with a mock during development.

## Problem

Which production integration should the abstraction be designed against?

## Verified facts (2026-12-22)

| Candidate | Evidence found | Gap |
| --- | --- | --- |
| Poing Studios `godot-admob-plugin` 5.1.0 | MIT; interstitials; UMP consent; mock ads in the editor; Android templates through 4.7.2 | UMP version not stated; not tested by us |
| CrossIndie Ads | Interstitials; UMP consent; publisher reports testing on 4.7.2 | Falls back to its own cross-promotion network, whose privacy effect is unknown |
| cengiz-pz AdMob plugin | Interstitials; UMP consent; store lists 4.7 as minimum | Exact 4.7.2 support and license not confirmed |

The older `poingstudios/godot-admob-android` repository was archived in March 2026. Do not use it.

## Options considered

The three candidates above, or writing our own native plugin. The last is rejected for the MVP because of its maintenance cost.

## Decision (provisional)

Design against the Poing Studios plugin, reached only through the application's own provider interface.

## Rationale

It has the clearest published 4.7.2 support and license, and its editor mock ads help development.

## Consequences

Games and navigation never reference the plugin. Android export needs a Gradle build.

## Risks

- Third-party maintenance may stop. The interface keeps replacement local to one component.
- The privacy effects of the SDK still need review.

## Validation requirements

- Confirm consent flow, lifecycle signals and failure behaviour in the plugin's documentation.
- Pass the experiment in #3.

## Sources

- https://github.com/poingstudios/godot-admob-plugin
- https://github.com/poingstudios/godot-admob-plugin/releases
- https://github.com/Cross-Indie/godot-admob
- https://store.godotengine.org/asset/cengiz/admob-plugin/
