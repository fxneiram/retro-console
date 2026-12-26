# Visual system

- **Issue:** #7
- **Depends on:** [requirements](../product/requirements.md), [screens](screens.md)
- **Requirements:** NFR-ACC-001, NFR-ACC-002, NFR-ACC-004, NFR-ACC-008, NFR-IP-001, FR-LOC-004
- **Decision on effects:** [ADR-0013](../adr/ADR-0013-screen-effects-and-renderer.md) (#8)
- **Used by:** #9 (motion and sound), #27 to #31 (games), #38 (assets and listing)

This document fixes colours, type, spacing, shapes and symbols. Sizes are in units (u) of the [reference resolution](screens.md#reference-and-stretch-settings). **(H)** marks a project hypothesis: the look has not been tried on users or on the reference device.

## Direction

**A dark tube with light drawn on it.** Flat shapes, square corners, light outlines on near-black blue, one warm main colour. The era is suggested by the darkness, the monospaced letters, the coarse grid of the game art and the screen effects, not by a drawing of a machine. The app shows no console body, no buttons of a controller and no television frame: they cost space, and they are where copying starts.

With the effects *off*, every screen must still look finished. No information depends on an effect.

## Colour tokens

All colours are sRGB and opaque. Code and scenes use the token, never the value.

### Backgrounds

| Token | Value | Use |
| --- | --- | --- |
| `bg` | `#0B0E1A` | Every screen and playfield; splash |
| `surface` | `#161B2E` | Library entries, dialogs, panels |
| `raised` | `#262E4D` | Secondary buttons, selectors |
| `ink` | `#0B0E1A` | Text and symbols on a bright fill. Same value as `bg` |

### Foregrounds and contrast

Each cell gives the contrast **without effects / in the worst case** allowed by the [effect budget](#effect-budget).

| Token | Value | Use | On `bg` | On `surface` | On `raised` |
| --- | --- | --- | --- | --- | --- |
| `text` | `#F4F1E4` | Titles, body, values | 17.0 / 7.7 | 15.1 / 7.1 | 11.7 / 5.8 |
| `text_dim` | `#BCC4DE` | Labels, secondary text, "No record yet" | 11.1 / 5.1 | 9.8 / 4.7 | 7.6 / 3.9 |
| `amber` | `#FFC24B` | Main action, current selection, new record | 12.0 / 5.5 | 10.6 / 5.1 | Not used |
| `cyan` | `#5CE1E6` | Player, links, last-played mark | 12.2 / 5.6 | 10.9 / 5.2 | Not used |
| `good` | `#8BE79A` | Correct, collected | 12.8 / 5.9 | 11.4 / 5.4 | Not used |
| `danger` | `#FFB3A9` | Obstacles, errors, *Erase records* | 11.2 / 5.2 | 10.0 / 4.8 | Not used |
| `violet` | `#D9C0FF` | Fifth category in games | 11.8 / 5.5 | 10.5 / 5.0 | Not used |
| `line` | `#97A3CE` | Outlines and dividers; never text | 7.7 / 3.7 | 6.9 / 3.4 | Not used |
| `disabled` | `#A3AAC4` | Text and symbols of a disabled control | 8.3 / 3.9 | 7.4 / 3.6 | Not used |

| Dark on bright | Contrast |
| --- | --- |
| `ink` on `amber` | 12.0 / 5.5 |
| `ink` on `text` | 17.0 / 7.7 |
| `ink` on `cyan` | 12.2 / 5.6 |
| `ink` on `danger` | 11.2 / 5.2 |
| `ink` on `good` | 12.8 / 5.9 |

Rules:

1. **Text needs 4.5:1 in the worst case, at every size.** The exception for large text is not used, because "large" depends on the phone. Therefore only `text` is used for text on `raised`.
2. Graphics that carry meaning need 3:1 in the worst case. `raised` against `bg` does not reach it, so a secondary button always has an outline in `line`, drawn on `bg` or `surface`.
3. A disabled control is exempt from rule 1 but keeps 3:1, and shows its state by a dashed outline as well.
4. A combination that is not in the tables is not used until it has been calculated and added.
5. No other colour appears in the app. Game art uses these tokens; a game may add at most two darker background colours, with their contrast in its own specification.

### Colour is never alone

Lightness (L\*, 0 to 100) of the foregrounds: `text` 95, `good` 84, `cyan` 83, `amber` 82, `danger` 80, `violet` 82, `line` 67. **Several are practically equal in greyscale**, so hue cannot separate two categories for everybody. In games each category has its own shape:

| Category | Colour | Shape |
| --- | --- | --- |
| Player | `cyan` | Filled, with a 4 u outline in `text` |
| Danger | `danger` | Pointed outline: triangle, spike or saw edge |
| Target or main object | `amber` | Filled square or circle with an inner mark |
| Good or collected | `good` | Round, with a plus or a check mark |
| Fifth category | `violet` | Diamond |

A game that needs other categories, such as numbers or pairs of symbols, tells them apart by the number or the symbol. Its specification proves it with a description of the greyscale picture.

## Effect budget

The contract that the [screen effects](#screen-effects) obey. The contrast tables are calculated from it, so they stay valid if the effects change inside it.

> At full strength, and for every pixel of a text or a control, the combination of all effects multiplies the linear luminance of the foreground by **at least 0.60** and adds **at most 0.02** to the linear luminance of its background.

The worst case is then

```text
light on dark:  (0.60 × L_fg + 0.05) / (L_bg + 0.02 + 0.05)
dark on light:  (0.60 × L_fill + 0.05) / (L_ink + 0.02 + 0.05)
```

where `L` is the relative luminance of WCAG 2. The background is not darkened in the formula, although effects would darken it too; the result is therefore on the safe side. An effect that does not fit is reduced, not the contrast. The outer 20 u of the display, which [contain no text or control](screens.md#common-regions), may be darkened without limit.

## Screen effects

Two static effects in one drawing: **scanlines** and **edge shading**. Glow, colour distortion, curvature and flicker are rejected; the reasons, the costs and the renderer are in [ADR-0013](../adr/ADR-0013-screen-effects-and-renderer.md). They cover every screen, dialog and game alike.

### Drawing

`EffectRect` ([node](../architecture/scene-architecture.md#effectlayer)) covers the whole display, including the area behind cutouts. For each pixel, in sRGB values from 0 to 1:

```text
p    = position in u from the top left corner of the display
q    = min(p, display_u - p)                       distance to the nearest edges
d    = edge_u - length(max(edge_u - q, 0))         0 at the edge, edge_u inside
e    = mix(edge_factor, 1, smoothstep(0, edge_u, d))
dark = (pixel row mod period_px) < dark_px

result = screen × (dark ? line_factor : 1) × e  +  (dark ? 0 : lift) × e
```

With `blend_premul_alpha` this is: colour = the second term, alpha = 1 minus the factor of the first. The pixel row is the integer part of `FRAGCOORD.y`. The lift makes the lines visible on the dark background, where darkening alone cannot be seen.

### Inputs

| Input | Type | Full | Reduced | Origin |
| --- | --- | --- | --- | --- |
| `line_factor` | float | 0.84 | 0.92 | Constant (H) |
| `lift` | vec3 | (6, 8, 12) / 255 | (3, 4, 6) / 255 | Constant (H) |
| `edge_factor` | float | 0.30 | 0.30 | Constant (H) |
| `edge_u` | float | 20 | 20 | Constant; may not grow |
| `display_u` | vec2 | Visible size in units | Same | Display |
| `period_px` | int | `max(3, round(4 × s))` | Same | Display |
| `dark_px` | int | `max(1, period_px / 3)`, integer division | Same | Display |

`s` = window width in pixels / visible width in units. Whole pixels avoid uneven bands. Results: 480 px wide, 3 and 1; 720 px, 4 and 1; 1080 px, 6 and 2. The shader's own defaults are the *Full* column for a display of 720 × 1280 px.

### Levels

| *Screen effects* | Scanlines | Edge shading | Drawing |
| --- | --- | --- | --- |
| **Full** (default) | Full | Yes | One |
| **Reduced** | Half | Yes | One; same cost as *Full* |
| **Off** | None | None | **None** |

A change applies at once, so *Settings* shows its own result. Motion follows its [own rules](interactions.md#when-motion-is-allowed). Nothing in either effect changes with time, so they cannot flash.

### Measuring the budget

**Effect card.** A test scene shows a filled rectangle of each foreground on each background it is used on, all at least 20 u from the edges. It is drawn with *Off* and then with each level, at 1080 × 2400, 720 × 1280, 480 × 854 and 1536 × 2048 px, and both pictures are compared pixel by pixel:

- smallest ratio of the luminance of a foreground to its value with *Off*: at least 0.60;
- largest difference of a background: at most 0.02;
- smallest contrast from any foreground pixel to any pixel of its background: the limits of [foregrounds and contrast](#foregrounds-and-contrast).

It needs a renderer, but a virtual display with software OpenGL is enough. Measured on 2026-12-22 with a trial of these values, equal at all four sizes:

| | Limit | Full | Reduced |
| --- | --- | --- | --- |
| Foreground, smallest ratio | 0.60 | 0.675 (`danger`) | 0.828 (`text_dim`) |
| Background, largest addition | 0.020 | 0.010 (`raised`) | 0.005 (`raised`) |
| Smallest text contrast (`text_dim` on `surface`) | 4.5 | 6.3 | 7.9 |
| `line` on `surface` | 3.0 | 4.5 | 5.6 |

Dark text on a bright fill is included, because `ink` has the value of `bg`: the pair of luminances is the same.

### Performance budget and fallback

| Limit | Value | Checked by |
| --- | --- | --- |
| Draw calls added | 1; 0 with *Off* | Effect card |
| Texture reads, screen copies, `SubViewport` | 0 | Automated search |
| Smooth frames with *Full* | At least 95 % (NFR-PERF-001) | DV-04 |
| Loss of smooth frames against *Off* | At most 2 percentage points (H) | DV-21 |

For a player with a slow phone the fallback is *Off*, which removes the whole drawing (NFR-PERF-005). If the **reference device** exceeds a limit, these steps are tried in order, and the first that passes is recorded in ADR-0013:

1. If *Off* also fails DV-04, the effects are not the cause: the game's drawing is examined first.
2. Hide the effects while a run is active, and keep them in the library and all other screens.
3. Measure the Mobile renderer.
4. Make *Off* the default and leave the others as a choice.

## Type

### Font

**Decision:** one font, **Share Tech Mono**, regular, for everything.

| Candidate | Average width | Digits of equal width | Finding |
| --- | --- | --- | --- |
| **Share Tech Mono** | 0.54 | Yes | Technical look, narrow, clear at 32 u. One weight |
| IBM Plex Mono, JetBrains Mono | 0.60 | Yes | Readable; look like a code editor; use the whole width budget |
| Space Mono | 0.61 | Yes | Exceeds the budget of [screens](screens.md#text-fitting) |
| Chakra Petch | 0.46 | **No** | Good titles, but a running score would jitter |
| Pixelify Sans | 0.51 | **No** | Pixel letters tire the eye in sentences |
| Press Start 2P | 1.00 | Yes | Far too wide; its look is that of well-known arcade machines |
| VT323 | 0.40 | Yes | Small letters for their size; modelled on one commercial terminal |

"Average width" is the mean advance over all texts of *screens* in the three drafted languages, relative to the text size. All candidates contain every letter and sign needed for Spanish, English and Portuguese, so later languages need no new font.

| Property | Value |
| --- | --- |
| Author | Carrois Type Design, Ralph du Carrois, 2012 |
| Licence | SIL Open Font License 1.1, which allows bundling with an application. The licence text ships in the app (SC-10) and next to the font file |
| Reserved name | "Share". A **modified** font may not keep it, so the original file is used: no subsetting, conversion or added letters |
| Source | Google Fonts repository, folder `ofl/sharetechmono`; the exact file and its checksum enter the [asset register](../product/store-and-ip.md#asset-register) |
| File | `shared/fonts/share_tech_mono.ttf` (renaming the file does not modify the font) |
| Fallback | The engine's default font for a missing sign. An automated test finds none missing in `texts.csv` |

### Sizes

| Token | Size | Line height | Use |
| --- | --- | --- | --- |
| `type_body` | 32 u | 40 u | Sentences, labels, genres |
| `type_value` | 40 u | 48 u | Entry titles, buttons, values, app title |
| `type_title` | 48 u | 56 u | Screen titles, "Game over", "New best!" |
| `type_score` | 96 u | 104 u | Score in *Result* |
| `type_count` | 192 u | 200 u | Countdown |

- 32 u is 14 sp or more on every supported phone ([minimum sizes](screens.md#minimum-sizes)).
- Emphasis comes from size and colour. There is no bold, no italic, no text in capitals only, no outline or shadow on text, and no artificial weight by the engine.
- Left-aligned in lists and sentences; centred in dialogs, buttons and results; numbers in a column are right-aligned.
- Games use the same tokens. A number inside a game piece may have another size from 32 u upwards.

**Widths checked** (0.54 × size × characters): "Faxavi Retro Experience" at 40 u = 497 of 568 u; "Opciones de privacidad" at 40 u = 475 of 624 u; "Configurações" at 48 u = 337 u; "Fin de la partida" at 48 u = 441 of 672 u; a score of 7 digits at 96 u = 363 u. In a library entry, whose column is 320 u, the longest genre (16 characters) needs 276 u and the longest title (13 characters) 281 u; the limits are in [data models](../architecture/data-models.md).

## Spacing and shape

| Token | Value | Use |
| --- | --- | --- |
| `space_1` | 8 u | Between a symbol and its text |
| `space_2` | 16 u | Between targets; padding of an entry |
| `space_3` | 24 u | Side margin; between stacked buttons; padding of a dialog |
| `space_4` | 32 u | Between groups |
| `space_5` | 48 u | Between sections of a screen |
| `line_thin` | 4 u | Outlines, dividers |
| `line_thick` | 8 u | Selected entry, focus of attention |
| `corner` | 0 | All corners are square |

Four units are at least 1.8 dp on the narrowest phone, so outlines never fall below one pixel.

### Controls

| Control | Normal | Pressed | Disabled |
| --- | --- | --- | --- |
| Main button | Fill `amber`, text `ink` | Fill `text`, text `ink` | Fill `surface`, text `disabled`, dashed outline |
| Secondary button | Fill `raised`, outline `line`, text `text` | Fill `text`, text `ink` | As above |
| Destructive button | Fill `bg`, outline and text `danger`, warning symbol | Fill `danger`, text `ink` | Does not occur |
| Symbol button | Symbol `text`, no fill | Fill `text`, symbol `ink` | Symbol `disabled` |
| Library entry | Fill `surface`, outline `line` | Outline `amber`, 8 u | Does not occur |
| Last played | As normal, outline `cyan` 8 u and the marker symbol | As above | |

The engine leaves a button in the state *hover* after a touch. The styles for *hover* and *hover pressed* are therefore equal to *normal* and *pressed*. No control shows a focus frame, because none takes the [focus](../architecture/contracts.md#rules-for-nodes).

A dialog is `surface` with an outline in `line`; everything behind it is covered by `bg` at 80 % opacity.

### Background

`Background` in [scene architecture](../architecture/scene-architecture.md#runtime-tree) is a full-display `ColorRect` in `bg`. It has no image and no movement. The area outside the content column and the playfield shows it. The edge of the playfield is a 4 u line in `line`, drawn outside its 672 × 960 u.

## Symbols

Drawn for this project on a grid of 16 × 16 cells, in one colour, with square ends. They are delivered as white images of 128 × 128 px with transparency, coloured by the control, shown at 56 × 56 u in the middle of the 112 u target.

| Symbol | Shape | File in `shared/icons/` |
| --- | --- | --- |
| Settings | Three horizontal bars, each with a square knob at another position | `settings.png` |
| Pause | Two vertical bars | `pause.png` |
| Library | Four squares, two by two | `library.png` |
| Close | Two crossed diagonals | `close.png` |
| Previous, next | Triangle to the left, to the right | `previous.png`, `next.png` |
| Last played | Solid triangle inside a square outline, 40 u, in the top left corner of the entry | `last_played.png` |
| New record | Chevron pointing up above a bar, 56 u | `new_record.png` |
| Warning | Triangle with a vertical bar and a dot, 40 u | `warning.png` |

The symbol drawing of a top bar button keeps 28 u from the edges of its target. A rounded display corner with a radius up to 95 u (47 dp at 360 dp width) cannot cover it. DV-18 checks the reference device.

## Game icons and art

- **Icon of a game:** 480 × 480 px, PNG, opaque, background `surface`, an outline of its own subject in at most three tokens, no text. Mipmaps and linear filtering are on, because it is shown at 120 and 240 u. The five icons together take about 6 MB of memory with mipmaps, uncompressed.
- **Subject:** an abstract scene of the game's own mechanic, made of the category shapes above. No faces, creatures or characters ([privacy](../product/privacy-and-compliance.md#what-follows-for-the-design)).
- **Game art** is built from cells of **8 × 8 u**: the playfield has 84 × 120 cells. Shapes align to cells when at rest; moving objects may be at any position. Images are drawn at one pixel per cell and enlarged with nearest-neighbour filtering, or drawn directly as rectangles and polygons.
- Text, symbols and interface are never drawn at low resolution.
- **App icon and logo:** the letters "FR" built from 8 × 8 cells, in `amber` on `bg`, with one horizontal gap through both letters. The bitmap, files and sizes are in [the mark](../product/store-and-ip.md#the-mark); the splash shows the same.

## Theme resource

- One `Theme`, `shared/theme/console_theme.tres`, holds font, sizes, colours and the `StyleBoxFlat` of each control. `Shell` sets it on itself, and all screens and games inherit it.
- Names follow the tokens. A scene has no colour or size of its own; an automated check searches scenes and scripts for colour values outside `shared/theme/`.
- Colours needed by drawing code are read from the theme, type `Console`, for example `get_theme_color(&"amber", &"Console")`.
- A dashed outline is not offered by `StyleBoxFlat`; it is a small nine-patch image in `shared/theme/`.

## Originality checklist

Applied to every image, font, sound and text before it enters the repository, and to the whole app and its store graphics before release. Each answer must be *yes*.

- [ ] Made for this project, or its licence allows commercial use inside an app and is in the asset register
- [ ] Contains no logo, name, colour scheme, body, controller, cartridge or start-up sequence of a real console, computer or arcade machine
- [ ] Contains no character, level, sprite, tile set or sound of an existing game, also not redrawn or "in the style of"
- [ ] Was not traced or sampled from a screenshot, photo or recording
- [ ] The game does not repeat the characteristic combination of name, colours, layout and numbers of a known title. *Number Merge* is checked with special care
- [ ] A person who does not know the project is asked which product it reminds them of; a specific answer leads to a change
- [ ] Does not address children: no mascot, toy or child
- [ ] If a tool generated it, the tool's terms allow this use and the register says so

This list reduces risk. It is not a legal opinion.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| The contrast of every pair in the tables is recalculated from the theme's colours | Unit | NFR-ACC-001, NFR-ACC-002 |
| The [effect card](#measuring-the-budget) at four sizes and both levels | Review, on a computer | NFR-ACC-001 |
| `period_px`, `dark_px` for windows 480, 720, 1080 and 1440 px wide | Unit | NFR-ACC-001 |
| *Off* hides `EffectLayer`; *Full* and *Reduced* show it, with their values | Scene | NFR-PERF-005, NFR-ACC-006 |
| The shader of the effects does not use `TIME` | Automated search | NFR-ACC-005 |
| No colour value outside the theme | Automated search | NFR-ACC-001 |
| No text below 32 u | Scene | NFR-ACC-008 |
| Every character of `texts.csv` exists in the font | Unit | FR-LOC-001 |
| Every screen in every active language: nothing cut | Scene | FR-LOC-004 |
| Greyscale picture of each screen and game: categories can be told apart | Review | NFR-ACC-004 |
| Each asset has a line in the register and a completed checklist | Review | NFR-IP-001 |

## Evidence and assumptions

**Calculated, 2026-12-22.** The contrast tables, with the WCAG 2 formula, by a script. Widths, digits and character coverage were measured in the font files of the Fontsource packages 5.3.1 (IBM Plex Mono: 5.3.2), in the Latin subset. The licence and copyright lines come from the licence files of those packages.

**Added on 2026-12-26 (#46):** the original font file of the Google Fonts repository at a fixed commit, with its checksum in the [asset register](../product/store-and-ip.md#asset-register). Godot 4.7.2 measures an advance of 0.54 of the size for digits (at 48 u and above; 0.53 to 0.55 at 32 and 40 u, by rounding to whole units), as the packaged file did, and every character of `texts.csv` is in it (test).

**Not verified:** the origin of the look of Press Start 2P and VT323, which is general knowledge.

**Assumptions:** the strength of the effects is attractive on a phone, where the lines are about 0.4 mm apart; the palette and the font are pleasant and evoke the era; `amber` and `cyan` keep their effect on the reference display. The owner sees both in the first development build and can change any value in the theme, if the contrast table is recalculated.
