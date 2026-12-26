# Scene architecture

- **Issue:** #12
- **Decision:** [ADR-0004](../adr/ADR-0004-scene-architecture.md)
- **Depends on:** [user flows](../product/user-flows.md), [screens](../design/screens.md), [component responsibilities](component-responsibilities.md)

This document defines which scenes exist, what they contain, who owns them and how the app moves between them. What happens inside an open game is in [game lifecycle](game-lifecycle.md). File locations are in [project structure](project-structure.md), colours in the [visual system](../design/visual-system.md), motion and sound cues in [interactions](../design/interactions.md). Signatures are contract illustrations, not product code.

## Runtime tree

`[n..m]` is the number of instances. Everything else is always present in its scene.

```text
root (Window)
└── App                    Node, process mode ALWAYS, main scene
    ├── Services           Node; holds AudioService and AdsService
    └── Shell              Control, full display
        ├── GameLoader     Node; loads game scenes, see game-loading.md
        ├── Background     ColorRect, full display, see visual-system.md
        ├── ScreenColumn   SafeColumn
        │   ├── base       [1]    LibraryScreen or GameSession
        │   └── covers     [0..2] SettingsScreen, then CreditsScreen
        ├── ModalBlocker   ColorRect, full display, stops touches; visible only with a modal
        ├── ModalColumn    SafeColumn, ignores touches itself
        │   └── modal      [0..1] LoadingPanel or DialogPanel
        └── EffectLayer    CanvasLayer, layer 1, above everything
            └── EffectRect ColorRect, full display, ignores touches

GameSession                Control, fills ScreenColumn
├── PlayView               Control (SC-05)
│   ├── Hud                HBoxContainer: ScoreView, StatusView, PauseButton
│   ├── Playfield          Control, 672 × 960, process mode PAUSABLE, clips its content
│   │   └── game           [0..1] MiniGame
│   ├── CountdownView      Control, hidden unless counting (SC-07)
│   └── RunOverView        Control, hidden except before an ad (SC-12)
└── SessionScreen          Control, holds [0..1] ReadyScreen, PauseScreen or ResultScreen
```

- All nodes inherit `ALWAYS` from `App` except the content of `Playfield`. Pausing the tree therefore freezes the game only, and the HUD and the countdown keep working.
- `base`, `covers`, `modal` and `game` are positions, not nodes. The owner keeps a typed variable for each.
- `Shell` keeps exactly one of `base` and `covers` visible: the last. `GameSession` hides `PlayView` while a session screen exists. The pause screen is opaque for this reason.
- The splash (SC-01) is drawn by the engine and has no scene.

### `SafeColumn`

A `Control` script, not a scene, used twice because `ModalBlocker` must cover the display between both. It sets its own rectangle and needs no other node. The rectangle comes from a pure static function, so that it can be unit tested:

```text
column_rect(visible: Vector2, margins) -> Rect2      # all in units
    side  = max(0, (visible.x - 720) / 2)
    left  = max(side, margins.left)
    right = max(side, margins.right)
    return Rect2(left, margins.top,
                 visible.x - left - right,
                 visible.y - margins.top - margins.bottom)
```

How and when the margins are read is in [screens](../design/screens.md#safe-area). `App` calls `Shell.refresh_safe_area()` when the foreground returns.

### Playfield placement

`PlayView` computes the scale and position given in [screens](../design/screens.md#playfield) and sets them on `Playfield`, whose own size is always 672 × 960. A game never reads the display size.

## Ownership

| Scene | Screen | Created and freed by | When freed |
| --- | --- | --- | --- |
| `App` | | Engine | Process end |
| `Shell` | | `App` | Process end |
| `LibraryScreen` | SC-02 | `Shell` | A session is ready to replace it |
| `LibraryEntry` | SC-02 | `LibraryScreen` | With it |
| `LoadingPanel` | SC-03 | `Shell` | Loaded, failed or cancelled |
| `GameSession` | SC-05, SC-07, SC-12 | `Shell` | It reports `closed` or `failed` |
| `MiniGame` scenes (five) | Playfield of SC-05 | `GameSession` | The run ends or is discarded, or with the session |
| `ReadyScreen`, `PauseScreen`, `ResultScreen` | SC-04, SC-06, SC-08 | `GameSession` | The session leaves the matching state |
| `SettingsScreen`, `CreditsScreen` | SC-09, SC-10 | `Shell` | Closed |
| `SettingSelector` | SC-09 | `SettingsScreen` | With it |
| `DialogPanel` | SC-11 | `Shell` | A button or Back |

Freeing an owner frees everything below it. Nodes that belong to a scene file, such as `CountdownView` and `RunOverView`, are never freed separately.

## Common rules for screens

`LibraryScreen`, `ReadyScreen`, `PauseScreen`, `ResultScreen`, `SettingsScreen`, `CreditsScreen`, `LoadingPanel` and `DialogPanel` extend one small base class:

```text
@abstract class_name Screen extends Control
var accepts_input: bool = false        # set only by Screen
var animated: bool = false             # set by the owner before add_child: not Settings.reduced_motion()
@abstract func handle_back() -> void   # called by the owner, only if accepts_input
```

1. **Order of creation:** instantiate, connect signals, `setup(...)`, `add_child`.
2. `accepts_input` becomes true in the next frame, or after 0.5 s for `ResultScreen`. The [entrance motion](../design/interactions.md#transitions) does not delay it. While it is false, pointer input is disabled for the whole screen (`mouse_behavior_recursive`) and the owner drops Back.
3. A screen emits at most one navigation signal in its life, except those that open a cover or a dialog. After emitting, it sets `accepts_input` to false. The owner restores it with `restore_input()` when the screen is uncovered or an action is cancelled.
4. Leaving is immediate. Motion belongs to the arriving screen and never delays the removal of the old one.
5. Mouse filters, focus and held touches follow the [input rules](contracts.md#input).
6. A missing `setup` is detected by an assertion in `_ready` (ADR-0003).

## Scene specifications

*Lifecycle* is given in the ownership table. Every signal goes from the scene to its owner. Element sizes and contents are in [screens](../design/screens.md). `GameDefinition`, `GameResult`, `GameError` and `RecordView` are defined in [data models](data-models.md).

### `App`

| | |
| --- | --- |
| Purpose | Composition root |
| Root and script | `Node`, `app.gd` |
| Children in the file | `Services` only |
| Emits | Nothing |
| Consumes | Engine notifications for Back and the foreground; `Shell.leave_requested`; `Settings` changes, to apply the language |
| Dependencies | Creates all services |
| Entry, exit | Process start, process end |

It translates notifications into `Shell.handle_back()`, `Shell.foreground_lost()` and `Shell.foreground_gained()`, and informs `AudioService`. Which notifications are used and how `leave_requested` leaves the app is in [game lifecycle](game-lifecycle.md#foreground-screen-and-back).

### `Shell`

| | |
| --- | --- |
| Purpose | App-level navigation, dialogs and safe area |
| Root and script | `Control`, `shell.gd` |
| Dependencies | `setup(services: AppServices)` |
| Emits | `leave_requested()` |
| Consumes | All signals of the scenes it creates; `Settings.changed`, for the cue `ui_step` while *Settings* is open; storage failure from `LocalStore`, also checked once at creation ([persistence](../services/persistence.md#who-hears-about-a-failure)); `loaded` and `failed` of [`GameLoader`](game-loading.md#loading); `consent_form_ready` and `privacy_options_finished` of [`AdsService`](../services/advertising.md#adsservice) |
| State | `base`, `covers`, `modal`, last played game ID, one pending storage notice |
| Entry, exit | Step 8 of the [initialization order](component-responsibilities.md#initialization-order); process end |

### `EffectLayer`

| | |
| --- | --- |
| Purpose | Draw the [screen effects](../design/visual-system.md#screen-effects) ([ADR-0013](../adr/ADR-0013-screen-effects-and-renderer.md)) |
| Root and script | `CanvasLayer`, `effect_layer.tscn` and `effect_layer.gd`; an instance in the scene of `Shell`, so that it can be tested alone |
| Nodes | `EffectRect`: `ColorRect`, colour `Color(0, 0, 0, 0)`, `mouse_filter` *Ignore*, material with `shared/shaders/screen_effects.gdshader` |
| Dependencies | `setup(settings: Settings)`, called by `Shell` |
| Emits | Nothing |
| Consumes | `Settings.changed` for `screen_effects`; `size_changed` of the root window, to calculate the display inputs again |
| Entry, exit | As `Shell` |

It sets `visible` and the shader inputs, nothing else. It is the only `CanvasLayer` of the app. The transparent colour matters: if the shader cannot be compiled, the engine draws the rectangle in its own colour.

### `LibraryScreen`

| | |
| --- | --- |
| Root and script | `Control`, `library_screen.gd` |
| Nodes | `TopBar` (title, settings button), `List` (`ScrollContainer` › `VBoxContainer` › `LibraryEntry`), `EmptyMessage` |
| Dependencies | `setup(games: Array[GameDefinition], records: Records, last_played: StringName)` |
| Emits | `play_requested(game_id: StringName)`, `settings_requested()`, `leave_requested()` on Back |
| Consumes | `LibraryEntry.pressed`; `Records` changes, because records can be erased while it is covered |
| Entry, exit | Start, session closed or failed; session ready |

`LibraryEntry` (`Button`, `library_entry.gd`): `setup(definition, best_score, highlighted)`. It shows one game and holds no logic.

### `LoadingPanel`

| | |
| --- | --- |
| Root and script | `Control`, `loading_panel.gd` |
| Nodes | `Panel` › label; a `Timer` of 0.3 s that makes the panel visible |
| Dependencies | `setup(title_key: StringName)` |
| Emits | `cancelled()` on Back |
| Entry, exit | A game was chosen; loaded, failed or cancelled |

`ModalBlocker` is transparent while this modal is shown and dimmed for a dialog.

### `GameSession`

| | |
| --- | --- |
| Purpose | One open game, from *Ready* until the library |
| Root and script | `Control`, `game_session.gd` |
| Nodes | See the runtime tree |
| Dependencies | `setup(definition: GameDefinition, game_scene: PackedScene, services: AppServices)` |
| Emits | `closed()`, `failed(error: GameError, before_first_run: bool)`, `settings_requested()`, `notice_allowed_changed(allowed: bool)` |
| Consumes | Signals of its screens, `PauseButton`, `CountdownView`, `RunOverView`, the active `MiniGame` and `AdsService` |
| Called by `Shell` | `handle_back()`, `foreground_lost()`, `foreground_gained()`, `settings_closed()` |
| Entry, exit | The loader delivered a scene; `closed` or `failed`, exactly one of them, once |

Its states and rules are in [game lifecycle](game-lifecycle.md). It is not a `Screen`, because it decides about Back by itself in every state.

`CountdownView` (part of the scene, `countdown_view.gd`): `begin(animated: bool)`, `cancel()`, emits `elapsed()`, and `number_shown(number: int)` for each number, on which the session requests `count_step`. `RunOverView` (`run_over_view.gd`) has `begin`, `cancel` and `elapsed`; it lasts 1 s (H). `Hud` (`hud.gd`) passes the press of `PauseButton` on as `pause_pressed()`. Both views and the session count with `Timer` children: `StepTimer`, `CardTimer`, and in `GameSession` the `ReturnTimer` of the ad and the `NewRecordTimer` of the cue `new_record`.

### Session screens

| | `ReadyScreen` | `PauseScreen` | `ResultScreen` |
| --- | --- | --- | --- |
| Root | `Control` | `Control` | `Control` |
| Script | `ready_screen.gd` | `pause_screen.gd` | `result_screen.gd` |
| Nodes | `TopBar`, `Middle` (icon, goal, controls, record), `Actions` | `Middle` (title, score, warning), `Actions` | `TopBar`, `Middle` (score, new-best mark, record, details), `Actions` |
| `setup` | `definition, best_score` | `score` | `definition, result, record_view` |
| Emits | `play_pressed()`, `library_pressed()` | `resume_pressed()`, `restart_pressed()`, `settings_pressed()`, `library_pressed()` | `play_again_pressed()`, `library_pressed()` |
| Back emits | `library_pressed` | `resume_pressed` | `library_pressed` |
| Entry, exit | State READY | State PAUSED | State RESULT |

`best_score` is `Records.NO_RECORD` when there is no record, so that 0 is never shown as one.

### `SettingsScreen`

| | |
| --- | --- |
| Root and script | `Control`, `settings_screen.gd` |
| Nodes | `TopBar`, `List` (`ScrollContainer` › `VBoxContainer` with four `SettingSelector` and four buttons; the language selector is created only with two or more [active languages](project-structure.md#languages)) |
| Dependencies | `setup(settings: Settings, show_privacy_options: bool)` |
| Emits | `closed()`, `credits_requested()`, `erase_requested()`, `policy_requested()`, `privacy_options_requested()` |
| Consumes | `SettingSelector.value_changed(index: int)`, written to `Settings` at once |
| Entry, exit | Settings button in SC-02 or SC-06; close button or Back |

`SettingSelector` (`Control`, `setting_selector.gd`): `setup(label_key: StringName, options: PackedStringArray, index: int)`.

### `CreditsScreen` and `DialogPanel`

| | `CreditsScreen` | `DialogPanel` |
| --- | --- | --- |
| Root and script | `Control`, `credits_screen.gd` | `Control`, `dialog_panel.gd` |
| Nodes | `TopBar`, `ScrollContainer` › `VBoxContainer` with one label for each section | `Panel` › message, one or two buttons |
| `setup` | none; reads the settings of the project, `credits.txt` and the [licences of the engine](../product/store-and-ip.md#credits-and-licences), one section in each frame | `message: String, confirm_key: StringName, cancel_key: StringName = &""` |
| Emits | `closed()` | `confirmed()`, `cancelled()` |
| Back emits | `closed` | `cancelled`, or `confirmed` when there is only one button |
| Entry, exit | From *Settings*; closed | Rows N4, N7 and N11 to N16 |

## Navigation transitions

These are all transitions that `Shell` performs. An event not listed for a state cannot occur, because its source does not exist or does not accept input. "Free" means the form fixed in ADR-0004.

| # | State | Event | Effect | New state |
| --- | --- | --- | --- | --- |
| N1 | Start | `App` step 8 | Create `LibraryScreen`; [library music](../services/audio.md#which-music-plays-when), as in N6 and N7 | Library |
| N2 | Library | `play_requested` | Create `LoadingPanel`; start the loader | Loading |
| N3 | Loading | Loader succeeded | Free `LoadingPanel` and `LibraryScreen`; create `GameSession` | Session |
| N4 | Loading | Loader failed | Free `LoadingPanel`; record the error; dialog ES-04 | Library with dialog |
| N5 | Loading | `cancelled` | Cancel the loader; free `LoadingPanel`; restore the library's input | Library |
| N6 | Session | `closed` | Remember the game ID; free the session; create `LibraryScreen` | Library |
| N7 | Session | `failed` | As N6, and record the error; dialog ES-04 if `before_first_run`, otherwise ES-05 | Library with dialog |
| N8 | Library or Session | `settings_requested` | Create `SettingsScreen` as cover; library music, also over a session | Settings |
| N9 | Settings | `closed` | Free it; reveal the base; restore its input, or call `settings_closed()` | As before N8 |
| N10 | Settings | `credits_requested`; later `closed` | Create `CreditsScreen` as cover; free it when closed | Credits; Settings |
| N11 | Settings | `erase_requested` | Dialog TX-08 with *Cancel* and *Erase records* | Settings with dialog |
| N12 | Dialog of N11 | `confirmed` | Erase `Records` and `Diagnostics`; if storage fails, dialog TX-09 | Settings |
| N13 | Settings | `policy_requested` | Open the browser at the [policy address](../product/privacy-and-compliance.md#privacy-policy), a constant of `Shell`; if that fails, dialog ES-08 | Settings |
| N14 | Settings | `privacy_options_requested` | `AdsService.open_privacy_options()`; on `privacy_options_finished(false)`, dialog ES-09 if *Settings* is still open | Settings |
| N15 | Any dialog except N12 | `confirmed` or `cancelled` | Free it; restore input below | State below |
| N16 | Notice allowed | Storage failure pending | Dialog ES-06; clear the pending notice for the rest of the process | Same, with dialog |
| N17 | Library, no cover or modal | `is_consent_form_ready()` | `AdsService.present_consent_form()` | Library |
| N18 | Library | `leave_requested` | Forward it to `App`, then restore the library's input | Library, in the background |

- **Notice allowed (N16)** means: no modal, and the visible screen is the library, *Settings*, or a session whose last `notice_allowed_changed` was true. *Credits* does not qualify, so the notice appears after it closes.
- N16 and N17 are evaluated after every other row and when the notice or the form becomes pending. If both apply, N16 goes first.
- A dialog that replaces another, as in N12, frees the first one before it creates the second.
- The session's own transitions, including the ad, are in the [state table](game-lifecycle.md#state-and-event-table).

### Back

`Shell.handle_back()` delivers the event to the first that exists: modal, last cover, base. A `Screen` with `accepts_input` false drops it. The outcome per state is in the [user flows](../product/user-flows.md#android-back).

## Why two games cannot be active

1. `play_requested` comes only from `LibraryScreen`, which stops accepting input after its first signal. Ten taps in one frame produce one load.
2. A session is created only in N3, only from *Loading*, and only after the library has left the single `base` position.
3. `GameSession` creates a game only after its `game` position has been emptied by `remove_child`. A freed game may exist until the end of the frame, but outside the tree, where it receives neither processing nor input.
4. A cancelled load cannot deliver a scene: [`GameLoader`](game-loading.md#behaviour) emits nothing after `cancel`. `Shell` also ignores results outside *Loading*.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Each row N1 to N18 leaves the stated number of nodes in every position | Scene | FR-NAV-001, FR-SET-001 |
| Ten taps in one frame, on the same and on different entries, create one session | Scene | FR-NAV-005 |
| Back in each state has the outcome of the user flows | Scene | FR-NAV-002 |
| With *Settings* and *Credits* opened and closed over a paused game, the game and its score are unchanged | Scene | FR-SET-001 |
| `column_rect` for the four sizes in [screens](../design/screens.md#validation), with and without margins | Unit | NFR-COMPAT-002, NFR-COMPAT-003 |
| `App` starts with fake services and reaches the library | Scene | FR-LIB-001 |
| No node remains outside the tree one frame after any transition | Scene | NFR-PERF-004 |
