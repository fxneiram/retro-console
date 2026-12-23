# ADR-0013: Compatibility renderer and one static overlay for the CRT effects

- **Status:** Accepted; speed on the reference device pending (DV-21)
- **Date:** 2026-12-22
- **Issue:** #8
- **Requirements:** NFR-PERF-001, NFR-PERF-005, NFR-ACC-001, NFR-ACC-005, NFR-ACC-006, NFR-COMPAT-001

## Context

The CRT look is the main differentiator of the product, and NFR-ACC-001 forbids that it harms reading. The [visual system](../design/visual-system.md#effect-budget) sets an effect budget. The app is pure 2D, supports Android from API 24, and has one test device, which is not a weak one.

## Problem

Which renderer is used, which CRT effects exist, and how are they drawn without moving the image away from the finger?

## Verified facts (2026-12-22, Godot 4.7.2 source and 4.7 documentation)

- The documentation recommends Compatibility for 2D games, for old devices and for the best speed when no advanced feature is needed. It needs no Vulkan. ([Renderers](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/rendering/renderers.rst))
- The default on mobile is the *Mobile* renderer. For Vulkan the exporter proposes minimum SDK 29. Below it, export needs the fallback to OpenGL. ([export_plugin.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/export/export_plugin.cpp))
- The shader baker does not support Compatibility. (Same file)
- A shader that reads the screen makes the engine copy the whole screen first. ([Screen-reading shaders](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/shaders/screen-reading_shaders.rst)) Mobile GPUs work in tiles, and passes that need the result of other tiles can be very slow. ([GPU optimization](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/performance/gpu_optimization.rst))
- `blend_premul_alpha` computes `source + screen × (1 − source alpha)`. One drawing can therefore darken and brighten, without reading the screen. ([rasterizer_canvas_gles3.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/rasterizer_canvas_gles3.cpp))
- With `rendering/viewport/hdr_2d` off, the default, 2D is not blended in linear values but in sRGB values. ([ProjectSettings](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/ProjectSettings.xml))
- In Compatibility, GPU times are taken only on desktop OpenGL, so `viewport_get_measured_render_time_gpu` is of no use on Android. ([utilities.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/storage/utilities.cpp))
- An item whose shader is invalid is drawn with the default shader. ([rasterizer_canvas_gles3.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/drivers/gles3/rasterizer_canvas_gles3.cpp))

## Options considered

**Renderer**

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. Compatibility** | One path on all supported devices; recommended for 2D; lowest base cost | No shader baker; no Swappy frame pacing, which belongs to the Vulkan driver; no GPU times on Android |
| B. Mobile, with fallback to OpenGL | Swappy; GPU times | Two render paths, while only one can be tested on the available phone; more base cost; no feature needed here |

**Method**

| Option | Advantages | Disadvantages |
| --- | --- | --- |
| **A. One `ColorRect` over everything that only blends** | One draw call, no texture, no copy; the image does not move | Cannot blur, shift or bend the image |
| B. `ColorRect` that reads the screen texture | All effects are possible | Copy of the full screen in every frame; the image is sampled again and text loses sharpness |
| C. App inside a `SubViewport` with a shader on its container | As B; the resolution can be reduced | As B, and input has to pass through the container |
| D. An image with scanlines, stretched or tiled | No shader | Lines fall between pixels and form uneven bands; a second image is needed for the edge |

**Effects**

| Effect | Decision | Cost | Reason |
| --- | --- | --- | --- |
| Scanlines | **Accepted** | One blended pixel for each pixel of the display | Carries the look; stays inside the budget |
| Vignette | **Accepted as edge shading**, only in the outer 20 u | None extra, same drawing | A wide vignette would darken text and controls in the corners. The outer 20 u contain neither |
| Glow | **Rejected** | Copy, two or more blur passes | Softens letters and raises the background next to them, where contrast matters |
| Colour distortion | **Rejected** | Copy and three samples for each pixel | Coloured fringes on text of 32 u; colour carries categories in the games |
| Curvature | **Rejected** | Copy and one more sampling | See below |
| Flicker, noise, rolling bar | **Rejected** | Low | Constant change of brightness over the whole display is what NFR-ACC-005 guards against |

**Curvature and touch.** The bent image and the touch position do not match: Godot delivers positions of the flat layout. A bend of only 2 % moves the image by 16 u at the top of a display 1600 u high, which is the whole gap between two targets. Correcting it would mean changing every input event before the interface sees it. Even then the image would be sampled again, with softer text.

## Decision

1. `rendering/renderer/rendering_method` and `rendering/renderer/rendering_method.mobile` = `gl_compatibility`; `hdr_2d` stays off; shader baker off.
2. One `ColorRect` in `EffectLayer`, with one canvas shader in `blend_premul_alpha`, draws scanlines and edge shading. Both are static: the shader does not use `TIME`.
3. The effect is global: every screen, dialog and game. No scene adds or changes it. The splash, ads, the consent form and the browser are outside it.
4. *Full* and *Reduced* are two sets of values. With *Off*, `EffectLayer.visible` is false and nothing is drawn.
5. No shader of the app or of a game reads the screen texture, and no game uses a `SubViewport` or `BackBufferCopy`.
6. The level never changes by itself.

Values, formula and measurement are in [screen effects](../design/visual-system.md#screen-effects).

## Rationale

Two effects that only blend give the recognizable look for the lowest possible cost of any full-screen effect, and they leave the position of every pixel alone, so touch needs no correction. Everything rejected needs a copy of the screen, harms text, or both.

An automatic change of level was rejected: it needs a measurement that is reliable on unknown phones, and a look that changes during play is itself a disturbance. The player has the setting.

## Consequences

- **Touch coordinates equal image coordinates.** #17 needs no conversion for the effects.
- Budgets are calculated in sRGB values. If `hdr_2d` is ever switched on, every value must be calculated again.
- The desktop editor uses the same renderer as the phone, so the look can be reviewed on a computer.
- Games may use shaders on their own shapes, not on the screen.

## Risks

- **Speed is unmeasured on Android.** Steps if it fails are [defined](../design/visual-system.md#performance-budget-and-fallback).
- Without Swappy, frames may be less regular. DV-04 shows it. The remedy to examine is the Mobile renderer, which changes no scene or effect of this record.
- A faulty shader must not cover the app. The `ColorRect` has the colour `Color(0, 0, 0, 0)`, so the default shader draws nothing visible (observed).

## Validation requirements

1. The effect card, at four display sizes ([method](../design/visual-system.md#measuring-the-budget)).
2. DV-04 and DV-21 on the reference device.
3. Scene test: with *Off*, `EffectLayer` is not visible; with *Full* and *Reduced* it is.
4. Automated search: no `hint_screen_texture`, `SubViewport` or `BackBufferCopy` outside `addons/`, and no `TIME` in the shader of the effects.

## Evidence

**Observed, 2026-12-22**, with the official 4.7.2 Linux build in a disposable project outside this repository, renderer Compatibility, software OpenGL (llvmpipe) on a virtual display, at 1080 × 2400, 720 × 1280, 480 × 854 and 1536 × 2048 pixels: the results in the [measured table](../design/visual-system.md#measuring-the-budget); one draw call more with the effect than without; a shader with a syntax error left the picture identical to *Off*.

**Not observed:** any Android device, any real GPU, speed. A software renderer says nothing about them.
