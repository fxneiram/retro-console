# ADR-0010: Fixed step and integer rules in every game

- **Status:** Accepted
- **Date:** 2026-12-22
- **Issue:** #26
- **Requirements:** FR-GAME-003, FR-GAME-008, FR-GAME-009

## Context

Runs must be reproducible for tests, and records must be comparable. Three games wait for taps; two move continuously.

## Problem

How do the games handle time, numbers and collisions so that one seed and one list of actions always give one result?

## Options considered

### A. Variable step, `delta` in `_process`
- Advantages: the simplest drawing.
- Disadvantages: results depend on the frame rate. Not reproducible.

### B. Fixed step with floating point and the engine's physics
- Advantages: the usual Godot way; collision shapes in the editor.
- Disadvantages: rounding may differ between processors and builds, and the order of physics callbacks belongs to the engine. Tests need a scene tree.

### C. Fixed step, integers, collisions calculated by the rules
- Advantages: exact on every device; rules can be tested without a scene, thousands of ticks at a time; a pause needs no care.
- Disadvantages: positions need a small unit; collision shapes are not visible in the editor.

## Decision

Option C for all five games, with rules and view in separate classes. The conventions are in [common rules](../games/common-rules.md).

## Rationale

The games need only rectangles and circles, so the engine's physics would add uncertainty without saving work. At 60 ticks per second and 1/60 u, speeds in u/s add exactly, which removes the main inconvenience of integers.

## Consequences

- The contract no longer allows physics nodes in a game.
- The view interpolates continuous motion on displays faster than 60 Hz.
- Tests of the rules run without a display or a device.
- A sixth game follows the same conventions; the contract tests do not depend on them.

## Risks

- **Cost of rules in GDScript.** Few objects exist at a time; each game states its maximum, and it is [measured](../testing/strategy.md#timed-actions).
- **A tick of 16.7 ms** limits the resolution of reaction times. Accepted for a casual game.

## Validation requirements

See [validation](../games/common-rules.md#validation).
