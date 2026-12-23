# Screens and responsive layout

- **Issue:** #6
- **Depends on:** [requirements](../product/requirements.md), [user flows](../product/user-flows.md)
- **Used by:** #7 (visual system), #8 (CRT), #9 (interactions), #12 (scenes), #26 to #31 (games)

This document fixes what each screen contains, where it goes and how it adapts. Colours, fonts and decoration are in the [visual system](visual-system.md); motion and sound cues in [interactions](interactions.md); scene trees to #12. **(H)** marks a project hypothesis. Sizes are in **units** (u), the coordinates of the reference resolution.

## Layout system

### Reference and stretch settings

| Project setting | Value |
| --- | --- |
| `display/window/size/viewport_width` × `viewport_height` | 720 × 1280 |
| `display/window/stretch/mode` | `canvas_items` |
| `display/window/stretch/aspect` | `expand` |
| `display/window/stretch/scale`, `scale_mode` | 1.0, `fractional` |
| `display/window/handheld/orientation` | portrait (1) |

These are the values that the Godot documentation recommends for a portrait mobile game.

**Alternatives rejected.** `keep` adds black bars on every modern phone. `viewport` mode renders everything at 720 × 1280 and enlarges it, which blurs text; a low-resolution look is limited to [game art](visual-system.md#game-icons-and-art). A base of 960 × 1280 favours tablets, but phones would show it at a smaller scale, so text and targets would need larger numbers for no gain. Adapting sizes to screen density at run time is unnecessary, as the next section shows.

### Minimum sizes

On a display at least as tall as 16:9, 1 u equals the screen width in dp divided by 720.

| Screen width | 1 u | 48 dp | 14 sp at default font size |
| --- | --- | --- | --- |
| 320 dp, narrowest supported (H) | 0.444 dp | 108 u | 31.5 u |
| 360 dp | 0.500 dp | 96 u | 28 u |
| 411 dp | 0.571 dp | 84 u | 24.5 u |

Fixed sizes therefore satisfy NFR-ACC-003 and NFR-ACC-008 on every supported phone:

- **Touch target:** at least **112 × 112 u**, with at least 16 u between targets. A smaller drawing is allowed if its touch area keeps this size.
- **Body text:** at least **32 u**. Nothing is smaller.
- **Main action button:** 144 u high.

Godot does not apply Android's font size setting to its text. The app accepts this in the MVP; the [type sizes](visual-system.md#sizes) are fixed.

### Behaviour by aspect ratio

| Display | Example | Visible area | What changes |
| --- | --- | --- | --- |
| 16:9 | 1080 × 1920 | 720 × 1280 u | Reference |
| 20:9 | 1080 × 2400, the reference device | 720 × 1600 u | 320 u more height |
| 21:9 | 1080 × 2520 | 720 × 1680 u | 400 u more height |
| 4:3 | 1536 × 2048, tablet | 960 × 1280 u | 240 u more width |
| 6:5 | Unfolded foldable, approximate | 1067 × 1280 u | 347 u more width |

- **Content column.** All content lives in a column 720 u wide, centred horizontally. Extra width shows only background.
- **Extra height.** The top bar stays at the top and the actions stay at the bottom, within reach of the thumb. The middle region takes the extra height: lists show more, other content is centred in it.
- **Backgrounds** fill the whole display, including behind cutouts.

### Safe area

Controls, text and the playfield stay inside the safe area; only backgrounds leave it.

1. Read `DisplayServer.get_display_safe_area()`, in window pixels.
2. The margins in pixels are: left = `position.x`, top = `position.y`, right = window width − `end.x`, bottom = window height − `end.y`. Negative values become 0.
3. Convert to units: multiply by the visible width in units divided by the window width in pixels.
4. Apply them in `SafeColumn`, the one component that positions screens and dialogs, so no screen handles them itself. See [scene architecture](../architecture/scene-architecture.md#safecolumn).
5. The left and right margins are absorbed by the space beside the content column when there is any. The column narrows only if they are larger than that space.

The function returns a rectangle of size zero while Android has not yet delivered its insets. In that case use zero margins and read again in the next frame, for at most 30 frames (H). Read it again when the root window emits `size_changed` and when the app regains the foreground.

**System bars.** The app hides them (`screen/immersive_mode`) and also sets `screen/edge_to_edge` ([decision](../android/configuration.md#system-bars-and-safe-area)). The layout also works with visible bars, because it depends only on the safe area.

**Minimum safe height.** Every screen fits in **720 × 1120 u**. That covers a 16:9 phone of 360 dp width with a 24 dp status bar and a 48 dp navigation bar (1136 u). If the safe area is ever smaller, middle regions scroll and the playfield shrinks as defined below; actions stay visible.

### Common regions

| Region | Position and size | Content |
| --- | --- | --- |
| Top bar | Top of the safe area, 112 u high | One target at the left or right edge, title or score |
| Middle | Between the other two | Screen content, side margins 24 u |
| Actions | Bottom of the safe area, margin 24 u | Buttons 672 u wide, stacked, 24 u apart |

**Edge zone.** The outer 20 u of the display belong to the [edge shading](visual-system.md#screen-effects). No text, symbol or outline of a control enters them. A screen without actions, such as *Settings* and *Credits*, ends its scrolling region 24 u above the bottom of the safe area. The pressed fill of a top bar button may enter the zone, because its symbol does not.

### Playfield

All games play inside one logical rectangle of **672 × 960 u**, whatever the device.

- It is centred in the area between the HUD and the bottom of the safe area. HUD, a gap of 16 u, playfield and a bottom margin of 16 u add up to 1104 u, which fits the minimum height.
- Extra space is decoration. It never enlarges the playfield, so all players face the same distances and scores are comparable, and the same seed gives the same run on any device (FR-GAME-009).
- If less space is available, the playfield is scaled down uniformly by `min(1, width / 672, height / 960)`. It is never scaled up. Game logic always uses the 672 × 960 coordinates.
- A game may leave part of it unused. Its own specification states the area it uses.

### Text fitting

- Layouts reserve width with this budget: number of characters × 0.6 × text size. The [chosen font](visual-system.md#font) has a fixed advance of 0.54.
- A label may wrap to two lines where this document says so. Text is never cut, shrunk or shortened with an ellipsis.
- Every screen is checked in every active language at 720 × 1120 u (FR-LOC-004). The MVP has only Spanish; the layouts were planned with the English and Portuguese drafts too, so there is room for them.

## Screen inventory

*Full* covers everything below it. *Overlay* leaves the state below it in place. *Modal* also blocks touches to what is below.

| ID | Screen | Kind | State in user flows | Flows |
| --- | --- | --- | --- | --- |
| SC-01 | Splash | Full | Starting | UF-01, UF-02 |
| SC-02 | Library | Full | Library | UF-01, UF-02, UF-03, UF-07, UF-10, UF-11 |
| SC-03 | Loading indicator | Modal over SC-02 | Loading | UF-03 |
| SC-04 | Ready | Full | Ready | UF-03 |
| SC-05 | Play | Full | Playing | UF-03 to UF-06 |
| SC-06 | Pause | Modal over SC-05, opaque | Paused | UF-04 |
| SC-07 | Countdown | Overlay on SC-05 | Countdown | UF-04 |
| SC-08 | Result | Full | Result | UF-05, UF-06, UF-07 |
| SC-12 | Run over | Overlay on SC-05 | Run over | UF-05 |
| SC-09 | Settings | Full, over SC-02 or SC-06 | Settings | UF-08 |
| SC-10 | Credits | Full, over SC-09 | Credits | UF-08 |
| SC-11 | Dialog | Modal over any screen except SC-05, SC-07 and SC-12 | Erase confirmation, Error message, Notice | UF-03, UF-04, UF-05, UF-08, UF-09 |

The ad, the consent form and the browser are external surfaces and have no screen here.

```mermaid
flowchart TD
    SC01[SC-01 Splash] --> SC02[SC-02 Library]
    SC02 --> SC03[SC-03 Loading]
    SC03 --> SC04[SC-04 Ready]
    SC04 --> SC05[SC-05 Play]
    SC05 --> SC06[SC-06 Pause]
    SC06 --> SC07[SC-07 Countdown]
    SC07 --> SC05
    SC05 --> SC08[SC-08 Result]
    SC08 --> SC05
    SC05 -->|before an ad| SC12[SC-12 Run over]
    SC12 --> SC08
    SC08 --> SC02
    SC02 --> SC09[SC-09 Settings]
    SC06 --> SC09
    SC09 --> SC10[SC-10 Credits]
```

SC-12 is followed by the ad, which is not a screen of the app. The full list of transitions, with Back and failures, is in the [user flows](../product/user-flows.md).

## Screen specifications

### SC-01 Splash

- **Purpose:** cover engine start-up.
- **Elements:** the engine's static boot splash with the app logo, on the background colour of the library. No text, progress bar or interaction.
- **States:** one.
- **Entry:** process start. **Exit:** first frame of SC-02. There is no artificial minimum time.

### SC-02 Library

- **Purpose:** choose a game.
- **Elements:**

| Element | Size and position | Behaviour |
| --- | --- | --- |
| App title, "Faxavi Retro Experience" (Q-003) | Top bar, left, 40 u | Not interactive; not translated |
| Settings button | Top bar, right, 112 × 112 u | Opens SC-09 |
| Game list | Middle, scrolls vertically if needed | Registry order |
| Game entry | 672 × 168 u, 16 u apart; the whole entry is the target | Opens the game |

Inside an entry, with 16 u padding: icon 120 × 120 u at the left; title (40 u) and genre (32 u) in a column of 320 u; "Best" label and value (32 u and 40 u) in a column of 176 u at the right. "No record yet" replaces both and may wrap to two lines. Records are shown in full up to 7 digits; no game may exceed 9,999,999 points.

Five entries need 904 u, and the middle region has at least 1008 u, so the MVP list does not scroll on any supported phone.

- **States:** *normal*; *last played*, where that entry has a marker symbol and an outline and is scrolled into view (FR-LIB-004); *empty*, where a centred message replaces the list and the Settings button still works (FR-ERR-003).
- **Entry:** SC-01, SC-04, SC-06, SC-08, or a closed dialog after a game failure. **Exit:** SC-03, SC-09 or leaving the app.

### SC-03 Loading indicator

- **Purpose:** show that a tap was accepted.
- **Elements:** "Loading" and the name of the game in a centred panel 608 u wide.
- **States:** *hidden* for the first 300 ms (H), then *visible*. In both, touches are blocked and Back cancels.
- **Entry:** a game is chosen. **Exit:** SC-04 when loaded, SC-02 when cancelled, SC-11 when it fails.

### SC-04 Ready

- **Purpose:** explain the game before the first run.
- **Elements:**

| Element | Size and position |
| --- | --- |
| Library button | Top bar, left, 112 × 112 u |
| Game title | Top bar, 48 u |
| Game icon | Middle, 240 × 240 u |
| Goal | Middle, one sentence of at most 90 characters, 32 u, up to 3 lines |
| Controls | Middle, one sentence of at most 90 characters, 32 u, up to 3 lines |
| Record | Middle, "Best" and value, or "No record yet" |
| *Play* button | Actions, 144 u high |

- **States:** *with record*, *without record*.
- **Entry:** SC-03. **Exit:** SC-05 by *Play*; SC-02 by the button or Back.
- The two sentences come from each game's specification.

### SC-05 Play

- **Purpose:** host the active game.
- **Elements:**

| Element | Size and position | Owner |
| --- | --- | --- |
| Score, with its label | HUD (top bar), left, 40 u, up to 7 digits | Shell |
| Status | HUD, centre, at most 240 × 112 u: a label of 32 u and a value of 40 u | Shell; the game supplies the text; optional, for example time left ([contract](../architecture/contracts.md#signals)) |
| Pause button | HUD, right, 112 × 112 u | Shell |
| Playfield | 672 × 960 u, see above | Game |

The record is not shown during play, to keep the HUD simple. The game receives no touch that begins on the pause button.

- **States:** *active*; *frozen* under SC-06 or SC-07; *empty* under SC-12.
- **Entry:** SC-04, SC-07, or SC-08 through *Play again*. **Exit:** SC-06, SC-08, SC-12, or SC-11 when the game fails.

### SC-06 Pause

- **Purpose:** hold the run safely.
- **Elements:** title "Pause"; current score; the warning that restarting or exiting discards it; and in the actions region, from top to bottom, *Resume* (144 u), *Restart*, *Settings* and *Exit to library* (112 u each).
- The background is **opaque**. Seeing the playfield while paused would let the player study a memory board or plan a path without time pressure.
- **States:** one.
- **Entry:** SC-05 or SC-07, by the pause button, Back or loss of the foreground. **Exit:** SC-07 by *Resume* or Back; SC-05 by *Restart*; SC-09; SC-02 by *Exit to library*.

### SC-07 Countdown

- **Purpose:** give time to react.
- **Elements:** a number, 2 then 1, at least 160 u high, centred over the visible, frozen playfield. The HUD stays visible and its pause button works. Touches on the playfield do nothing.
- **States:** *2* and *1*, 1 s each (H).
- **Entry:** SC-06 by *Resume* or Back. **Exit:** SC-05 at zero; SC-06 by pause, Back or loss of the foreground.

### SC-08 Result

- **Purpose:** show the outcome and offer another run.
- **Elements:**

| Element | Size and position |
| --- | --- |
| Game title | Top bar, 48 u |
| Score, with its label | Middle, value 96 u |
| "New best!" | Middle, below the score, with a symbol; only for a new record |
| Record | Middle, 40 u |
| Details | Middle, up to 3 lines of label and value, 32 u; optional and supplied by the game |
| *Play again* button | Actions, 144 u |
| *Library* button | Actions, 112 u |

Details hold secondary measurements such as accuracy. They are not stored. The game supplies them in its [result](../architecture/contracts.md#values).

- **States:** *guard*, the first 0.5 s (H), when buttons look disabled and ignore touches; *normal*; *new record*.
- **Entry:** SC-05 when the run ends, or SC-12 and the ad. **Exit:** SC-05 by *Play again*, SC-02 by *Library* or Back. No ad follows either.

### SC-09 Settings

- **Purpose:** change preferences.
- **Elements:** a close button at the left of the top bar, the title, and this list, which scrolls vertically:

| # | Item | Control | Values |
| --- | --- | --- | --- |
| 1 | Music | Selector | 0 to 10 |
| 2 | Sound effects | Selector | 0 to 10 |
| 3 | Screen effects | Selector | Full, Reduced, Off |
| 4 | Language | Selector | *Automatic* and each active language by its own name. **Absent while only one is active**, as in the MVP |
| 5 | Privacy options | Button | Opens the provider's form. Absent only when the provider says that it is not needed |
| 6 | Privacy policy | Button | Opens the browser |
| 7 | Credits | Button | Opens SC-10 |
| 8 | Erase records | Button | Opens SC-11 |

A **selector** is 672 × 176 u: the label on the first line, and below it a previous button (112 × 112 u), the current value and a next button (112 × 112 u). At each end the matching button is disabled. One control for all four items avoids sliders, which conflict with scrolling and need precision. Buttons are 672 × 112 u. Items are 16 u apart.

Default values are in [data models](../architecture/data-models.md#settings).

- **States:** with or without item 4; with or without item 5.
- **Entry:** SC-02 or SC-06. **Exit:** the screen that opened it, by the close button or Back; SC-10; SC-11.

### SC-10 Credits

- **Purpose:** show the app version, authorship and licences.
- **Elements:** a close button, the title and scrolling text: app title and version, publisher, credits of assets and the licences of Godot and other components, in the [order and manner](../product/store-and-ip.md#credits-and-licences) stated there.
- **States:** one.
- **Entry:** SC-09. **Exit:** SC-09.

### SC-11 Dialog

- **Purpose:** the single form for messages and confirmations.
- **Elements:** a panel 608 u wide, centred, with a message of at most 120 characters at 32 u and one or two stacked buttons of 112 u. The rest of the screen is dimmed. Touching outside does nothing.
- **States:**

| Variant | Message | Buttons | After closing |
| --- | --- | --- | --- |
| Erase confirmation | TX-08 | *Cancel*, *Erase records* | SC-09 |
| Error message, load failure (ES-04) | TX-04 | *OK* | SC-02 |
| Error message, game failure (ES-05) | TX-05 | *OK* | SC-02 |
| Notice, storage (ES-06) | TX-06 | *OK* | Same screen |
| Notice, records only erased in memory (UF-09) | TX-09 | *OK* | SC-09 |
| Notice, no browser (ES-08) | TX-07 and the address | *Close* | SC-09 |
| Notice, no privacy form (ES-09) | TX-10 | *Close* | SC-09 |

- **Entry and exit:** as the table shows. Only one dialog is visible at a time; a storage notice waits until the others are closed.

### SC-12 Run over

- **Purpose:** separate the last touches of a run from an ad.
- **Elements:** the text "Game over" at 48 u, centred over the empty playfield. The HUD stays visible with the final score; its pause button does nothing. No countdown, no button and no mention of an ad.
- **States:** one, 1 s (H).
- **Entry:** SC-05 when the run ends and an ad is allowed. **Exit:** the ad and then SC-08, or SC-08 directly.

## Texts

Terms already in the [glossary](../product/requirements.md#user-facing-terms) are not repeated. **The MVP ships the Spanish column only**; the others are drafts for later. Their keys are in [project structure](../architecture/project-structure.md#text-keys). Game goals, controls, genres and detail labels belong to the game specifications.

| ID | Use | English | Spanish | Brazilian Portuguese |
| --- | --- | --- | --- | --- |
| TX-01 | SC-03 | Loading | Cargando | Carregando |
| TX-02 | SC-02 empty | No games are available. Try reinstalling the app. | No hay juegos disponibles. Prueba a reinstalar la app. | Não há jogos disponíveis. Tente reinstalar o app. |
| TX-03 | SC-06 warning | If you restart or exit, this score is lost. | Si reinicias o sales, pierdes estos puntos. | Se você reiniciar ou sair, perderá estes pontos. |
| TX-04 | ES-04 | This game could not be opened. | No se pudo abrir este juego. | Não foi possível abrir este jogo. |
| TX-05 | ES-05 | The game stopped. This run was not saved. | El juego se detuvo. Esta partida no se guardó. | O jogo parou. Esta partida não foi salva. |
| TX-06 | ES-06 | Your progress may not be saved on this device. | Es posible que tu progreso no se guarde en este dispositivo. | Talvez seu progresso não seja salvo neste aparelho. |
| TX-07 | ES-08 | Open this address in a browser: | Abre esta dirección en un navegador: | Abra este endereço em um navegador: |
| TX-08 | Erase confirmation | Erase all records? This cannot be undone. | ¿Borrar todos los récords? No se puede deshacer. | Apagar todos os recordes? Não é possível desfazer. |
| TX-09 | UF-09 failure | Records were erased, but they may return when you restart the app. | Se borraron los récords, pero podrían volver al reiniciar la app. | Os recordes foram apagados, mas podem voltar ao reiniciar o app. |
| TX-10 | ES-09 | Privacy options are not available now. Try again later. | Las opciones de privacidad no están disponibles ahora. Inténtalo más tarde. | As opções de privacidade não estão disponíveis agora. Tente mais tarde. |
| TX-11 | SC-06 action | Exit to library | Salir a la biblioteca | Sair para a biblioteca |
| TX-12 | SC-09 | Language | Idioma | Idioma |
| TX-13 | SC-09 | Automatic | Automático | Automático |
| TX-14 | SC-09 | Full / Reduced / Off | Completos / Reducidos / Desactivados | Completos / Reduzidos / Desativados |
| TX-15 | SC-09 | Privacy policy | Política de privacidad | Política de privacidade |
| TX-16 | SC-09, SC-10 | Credits | Créditos | Créditos |
| TX-17 | Dialog buttons | OK / Cancel / Close | Aceptar / Cancelar / Cerrar | OK / Cancelar / Fechar |
| TX-18 | SC-10 | Games, images and sounds made for this app by Faxavi Games, except those listed below. | Juegos, imágenes y sonidos creados para esta app por Faxavi Games, salvo los que se indican abajo. | Jogos, imagens e sons criados para este app pela Faxavi Games, exceto os indicados abaixo. |
| TX-19 | SC-10 heading | Other components and licences | Otros componentes y licencias | Outros componentes e licenças |

Buttons drawn only with a symbol (settings, pause, library, close, previous, next) use the [symbols](visual-system.md#symbols) of the visual system.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Every screen at 720 × 1120, 720 × 1280, 720 × 1680 and 960 × 1280 u, in every active language: nothing cut, overlapping or outside the safe area | Scene | NFR-COMPAT-002, NFR-COMPAT-003, FR-LOC-004 |
| Every interactive control is at least 112 × 112 u and 16 u from the next | Scene | NFR-ACC-003 |
| No text is smaller than 32 u | Scene | NFR-ACC-008 |
| A simulated top margin of 100 u and a bottom margin of 60 u move controls, not backgrounds | Scene | NFR-COMPAT-002 |
| A safe area of size zero gives zero margins | Unit | NFR-COMPAT-002 |
| Playfield coordinates are identical at all four sizes | Unit | FR-GAME-009 |

## Verified platform facts (2026-12-22)

- The Godot 4.7 documentation recommends 720 × 1280, portrait, `canvas_items` and `expand` for portrait mobile games. ([Multiple resolutions](https://github.com/godotengine/godot-docs/blob/4.7/tutorials/rendering/multiple_resolutions.rst))
- With `expand`, a narrower display keeps the base width and grows in height, and a wider one keeps the base height and grows in width. The table of aspect ratios follows from this. ([window.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/main/window.cpp))
- In 4.7.2, the safe area on Android excludes the display cutout and, when the bars are visible, the system bars. It returns zeros until window insets exist. ([GodotIO](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/lib/src/main/java/org/godotengine/godot/GodotIO.java))
- Immersive mode is on by default in the export preset, and edge-to-edge is off. ([export_plugin.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/export/export_plugin.cpp))
- Android's core quality guidelines ask for targets of 48 dp. See the [requirements](../product/requirements.md#verified-platform-facts-2026-12-22).

**Assumptions:** 320 dp is the narrowest phone supported; rounded screen corners do not hide controls, because every control is at least 24 u from the display edge except top bar buttons, whose [symbols](visual-system.md#symbols) keep 28 u; DV-18 checks it on the reference device.
