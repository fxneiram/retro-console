# Audio

- **Issue:** #19
- **Depends on:** [interactions](../design/interactions.md#sound-cues) (cues), [game lifecycle](../architecture/game-lifecycle.md), [data models](../architecture/data-models.md), [Android configuration](../android/configuration.md#audio-focus)
- **Requirements:** FR-AUD-001 to FR-AUD-004, NFR-IP-001
- **Used by:** #24, #27 to #31 (games), #36 (tests), #38 (asset register)

This document defines how sound is played, when, and from which files. Code blocks are contract illustrations, not product code. **(H)** marks a project hypothesis: nobody has heard any of this yet.

## Principles

1. `AudioService` owns every audio player and is the only component that calls `AudioServer`. Nobody else decides about levels, voices or files.
2. It never decides **that** something deserves a sound. `Shell` and `GameSession` ask for it.
3. **An open game is silent except while it is played.** Pause, countdown, result and ad therefore need no special treatment.
4. Sound can fail or be absent without any other effect. No caller waits for it or receives an answer.

## Buses and levels

The file `res://default_bus_layout.tres`, which the engine loads by itself, contains three buses and no effects:

| Bus | Sends to | Volume set by |
| --- | --- | --- |
| `Master` | Output | Never changed; stays at 0 dB. Muted while [suspended or in a call](#interruptions) |
| `Music` | `Master` | `Settings.music_level` |
| `Effects` | `Master` | `Settings.effects_level` |

A level from 0 to 10 becomes a linear volume with `(level / 10)²`, because equal steps of amplitude would sound uneven (H).

| Level | 0 | 1 | 2 | 4 | 6 (music default) | 8 (effects default) | 10 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Linear | Bus muted | 0.01 | 0.04 | 0.16 | 0.36 | 0.64 | 1 |
| dB | none | −40.0 | −28.0 | −15.9 | −8.9 | −3.9 | 0 |

- Level 0 mutes the bus. Any other level removes the mute and sets the volume.
- The levels are applied at creation and on `Settings.changed` for these two properties, at once and without a fade. `Settings` stores them ([persistence](persistence.md)); there is no separate mute setting.

## Interface

```gdscript
class_name AudioService
extends Node

enum Music { NONE, LIBRARY, GAME }

func setup(settings: Settings, call_active: Callable = Callable()) -> void

func play_cue(cue: StringName) -> void                 # cues of the console
func set_music(track: Music, restart: bool = false) -> void

func open_game(definition: GameDefinition) -> void     # loads the cues of one game
func play_game_cue(cue: StringName) -> void
func stop_game_cues() -> void
func close_game() -> void                              # stops and releases them

func suspend() -> void                                 # foreground lost
func restore() -> void                                 # foreground gained
```

`call_active` returns a `bool` and is the replaceable source of [calls](#calls). Without it, the service uses its own.

### Nodes

All are `AudioStreamPlayer` children created by the service. They inherit `ALWAYS`, so the paused tree does not stop them.

| Group | Number | Bus | Use |
| --- | --- | --- | --- |
| `ConsoleVoice` | 3 | `Effects` | `play_cue` |
| `GameVoice` | 6 (H) | `Effects` | `play_game_cue` |
| `LibraryMusic`, `GameMusic` | 1 each | `Music` | `set_music` |

**Playing a cue**

1. While suspended or in a call: nothing. The request is not kept for later.
2. The same cue was already requested in this frame: nothing. After a slow frame, up to 8 ticks can ask for one cue together, and equal sounds would add up to a much louder one.
3. Take the first player of the group that is not playing. If all are busy: nothing. Sounds that have begun are not cut.
4. Set its stream and play.

An unknown cue is a programming fault: an assertion stops a debug build, and a release build stays silent.

**Rejected:** one `AudioStreamPolyphonic` for each group. It saves seven nodes, but ending the cues of a game means replacing its playback object, and a test cannot see the state of each voice as directly. **Rejected:** an audio pool in the games, against the [contract](../architecture/contracts.md#what-a-game-may-use).

## Which music plays when

| Situation | Track | Requested by |
| --- | --- | --- |
| Library, with *Settings*, *Credits*, *Loading* or a dialog over it | `LIBRARY` | `Shell`, whenever it creates `LibraryScreen` (N1, N6, N7) |
| A session is created: *Ready* | `NONE` | `GameSession`, on entering the tree |
| *Playing* | `GAME`; from the beginning in a new run, from where it stopped after a pause | `GameSession`, in **go**: `set_music(GAME, not run_started)`, before `run_started` changes |
| *Paused*, *Countdown*, *Ending*, *Run over*, *Ad*, *Result* | `NONE` | `GameSession`, in **freeze** and **latch** |
| *Settings* over a paused game | `LIBRARY`, so that the music level can be heard | `Shell`, in N8, if the base is a session |
| Back to the paused game | `NONE` | `GameSession.settings_closed()` |

- `set_music` pauses the other player and starts or continues the wanted one. `LIBRARY` continues where it stopped, so short visits do not always repeat its beginning. `restart` begins at 0.
- The same track without `restart` changes nothing.
- Changes are cuts, without a fade. Reason: the state has already changed, and a fade would play music over a paused game.
- There is **one** game track for all five games (H). Five tracks would multiply the work and the download for little effect in runs of one to three minutes.

## Cues of games

A cue named in [`sound_cues`](../architecture/data-models.md#gamedefinition-resource) finds its file by name. `open_game` looks in this order and loads the first that exists:

1. `<folder of scene_path>/sounds/<cue>.wav`
2. `res://shared/sounds/<cue>.wav`

The shared cues `good`, `bad`, `level_up` and `warning` thus sound the same in every game, unless a game brings its own file.

| Option | Finding |
| --- | --- |
| **Path from the name** | The definition stays small, only the open game uses memory, and adding a cue is one file and one name |
| Streams as fields of `GameDefinition` | The library would load the sounds of all games, and one damaged file would exclude the game |
| Streams exported by the game's scene | The game would have to pass them through the contract |

- `GameSession` calls `open_game` once, before its first **prepare**, and `close_game` when it enters CLOSED. Nothing else holds the streams, so the [leak check](../architecture/game-lifecycle.md#leak-check) covers them.
- Loading is synchronous. The limit of 16 cues with 300 ms or less each is at most about 0.4 MB. The time is part of NFR-PERF-003 and is measured in DV-03.
- A cue without a file stays silent and prints an error; an automated test finds it first.
- `GameSession` forwards `sound_requested` to `play_game_cue` in PLAYING only. It calls `stop_game_cues` in **freeze**, **discard** and **conclude**, so nothing of a run is heard after it.

## Interruptions

| Event | What the service does | Afterwards |
| --- | --- | --- |
| Foreground lost | `suspend()`: mute `Master`, stop all cues, pause both music players. The engine also pauses its audio driver ([fact](../architecture/game-lifecycle.md#verified-facts-2026-12-22-godot-472)) | `restore()`: remove the mute and continue the track wanted **now**. `set_music` calls made meanwhile are remembered; cues are not |
| Ad | Nothing special: the session is already in `NONE`, and `run_over` ends before the ad is requested. So the app is silent during an ad even if the ad does not take the foreground (FR-AUD-003) | *Result* is silent except for its cues |
| Consent or privacy form | Nothing. It continues over the library unless the form takes the foreground | |
| Full-screen call, Home, lock | Foreground lost | |
| Call shown as a banner | [Calls](#calls) | |
| Headphones unplugged, other player's music | Nothing ([decision](../android/configuration.md#audio-focus)) | |

After a pause caused by the foreground the session is in *Paused*, so returning is silent until the player resumes.

### Calls

**Problem.** A call shown as a banner leaves the activity in front, and Android's own muting applies only to apps that hold audio focus, which this app does not request.

| Option | Finding |
| --- | --- |
| Do nothing | The game plays over the ringtone and the call. FR-AUD-002 would not hold |
| Request audio focus | Also stops the user's own music, and needs a listener that nobody has tried on this engine |
| **Ask for the audio mode** | One read-only call without a listener. `AudioManager.getMode()` says whether the phone is ringing or in a call |

**Decision:** while the app has the foreground, a `Timer` of 1 s (H) asks `call_active`. The default source reads the mode through the engine's `AndroidRuntime` singleton:

```text
context = AndroidRuntime.getApplicationContext()
in call = context.getSystemService("audio").getMode() != MODE_NORMAL (0)
```

- True: mute `Master` and refuse new cues. Music keeps its position by continuing unheard. False: remove the mute, unless suspended.
- The game is **not** paused: the player can still see it and pause it. Silence takes at most 1 s.
- Every mode except *normal* counts, so the app is also silent during an internet call in another app (H).
- No singleton, as on a computer, or no service: the timer is not started, and there is no call.
- [Observed](../android/compatibility-experiment.md#calls): while the phone rings, the call works without a permission and takes less than 1 ms. The mode during a conversation was not seen.
- If DV-09 shows that it does not work during a conversation, the timer is removed and FR-AUD-002 returns to the owner with the other two options.

## Files

| | Cues | Music |
| --- | --- | --- |
| Format in the project | WAV, 16 bit, 44,100 Hz, mono | Ogg Vorbis, 44,100 Hz, mono or stereo, about 96 kbit/s |
| Import | `compress/mode` = PCM (0), because the files are small and need no decoding; `edit/loop_mode` = *Disabled* (1); no trim, no normalize | `loop` = true, `loop_offset` = 0. The default is false |
| Highest peak | −9 dBFS | −12 dBFS |
| Length | [Limits of the cues](../design/interactions.md#sound-cues): `ui_` 150 ms, others 900 ms, frequent game cues 300 ms | 30 to 60 s |
| Size | Up to 80 kB | Up to 1 MB each (H) |
| Ends | 5 ms rise and fall, so that no click is heard | First and last sample join |
| Place | `shared/sounds/<cue>.wav`, `games/<id>/sounds/<cue>.wav` | `shared/music/library_theme.ogg`, `shared/music/game_theme.ogg` |
| Name | Exactly the cue, `snake_case` | As shown |

At level 10, two cues and music have together a peak of at most 0.355 + 0.355 + 0.251 = 0.96, so they cannot distort. More voices at the same peak are possible but rare; if distortion is heard in DV-22, a limiter is added to `Master`.

### Origin and licence

- Every file is made for this project, or has a licence that allows commercial use inside an app without a condition the app cannot meet. CC0 is accepted. Licences that forbid commercial use or changes, and recordings or imitations of existing games, are not. The [originality checklist](../design/visual-system.md#originality-checklist) applies.
- Each file has a line in the [asset register](../product/store-and-ip.md#asset-register). Editable originals and the generator are in `source_assets/sounds/`.
- **Provisional (Q-012):** all sounds are generated by a small script from the recipes below. The owner may replace any file later; the names, limits and code stay.

### Recipes

*Pulse* is a square wave that is high for 25 % of its period. Notes are Hz × ms, in sequence, with the phase restarted at each note. Each note falls linearly to 30 % of its start. The whole is scaled to the peak above.

| Cue | Wave | Notes | Length |
| --- | --- | --- | --- |
| `ui_press` | Pulse | 660 × 40 | 40 ms |
| `ui_step` | Pulse | 880 × 40 | 40 ms |
| `ui_back` | Pulse | 660 × 30, 440 × 30 | 60 ms |
| `ui_error` | Triangle | 220 × 70, 165 × 80 | 150 ms |
| `run_start` | Pulse | 440 × 80, 554 × 80, 659 × 80, 880 × 160 | 400 ms |
| `run_pause` | Pulse | 659 × 80, 440 × 120 | 200 ms |
| `count_step` | Pulse | 523 × 100 | 100 ms |
| `run_over` | Triangle | 659 × 160, 523 × 160, 440 × 160, 330 × 320 | 800 ms |
| `new_record` | Pulse | 659 × 100, 784 × 100, 988 × 100, 1,319 × 300 | 600 ms |
| `good` | Pulse | 784 × 50, 1,047 × 70 | 120 ms |
| `bad` | Triangle | 196 × 160 | 160 ms |
| `level_up` | Pulse | 523 × 80, 659 × 80, 784 × 80 | 240 ms |
| `warning` | Pulse | 392 × 90, silence × 30, 392 × 90 | 210 ms |

| Music | Tempo | Bars of 4 beats | Chords, one bar each, repeated | Bass, triangle | Upper voice, pulse at half the bass amplitude |
| --- | --- | --- | --- | --- | --- |
| `library_theme` | 96 | 16 = 40 s | A minor, F, C, G; bars 9 to 16: F, G, A minor, A minor | Root in octave 2, on beats 1 and 3, one beat long | Eighth notes over the chord in octave 4, tones 1 3 5 3 8 5 3 5; bars 9 to 16: 8 5 3 5 1 3 5 3 |
| `game_theme` | 120 | 16 = 32 s | D minor, B flat, C, D minor; bars 9 to 16: G minor, A minor, B flat, C | Root in octave 2, every eighth note, half as long | Sixteenth notes in octave 4, tones 1 5 8 5 3 5 8 5, twice for each bar; silent in bars 1, 2, 9 and 10 |

"Tones" are the degrees of the chord; 8 is the root one octave higher. Tuning: A4 = 440 Hz, equal temperament.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Levels 0 to 10 give the mute and the volume of the formula; the buses are independent | Unit | FR-AUD-001 |
| Each row of *Which music plays when*, in a scripted session; with a pause, the position of `GameMusic` afterwards is not earlier, and with *Restart* it is 0 | Scene | FR-AUD-003 |
| 8 requests of one cue in one frame use one voice; 7 different ones use 6 voices | Scene | FR-AUD-004 |
| **freeze**, **discard** and **conclude** leave no `GameVoice` playing | Scene | FR-AUD-003 |
| `FOCUS_OUT` in *Library* and *Playing*: `Master` muted and no player active; `set_music` meanwhile; `FOCUS_IN` plays the last wanted track and no old cue | Scene | FR-AUD-002 |
| `call_active` true, then a request, then false: muted within 1 s, no late cue, sound again; also together with `suspend` in both orders | Scene | FR-AUD-002 |
| During AD no player is active, with an ad that reports no loss of the foreground | Scene | FR-AUD-003 |
| Every cue of the console and of each definition has a file; format, length and peak are within the limits; both music files loop | Automated check | FR-AUD-004, NFR-IP-001 |
| `AudioServer` and `AudioStreamPlayer` appear only in `services/audio/` | Automated search | NFR-MAINT-002 |
| Home, lock, full-screen call: silent | Device, DV-08 | FR-AUD-002 |
| Call banner, ringing and answered: silent within 1 s, sound returns afterwards | Device, DV-09 | FR-AUD-002 |
| Listening: every cue and both tracks at levels 1, 6 and 10; no distortion, click or gap in the loop; the delay between touch and sound does not disturb | Device, DV-22 | FR-AUD-001 |

## Evidence and assumptions

**Verified, 2026-12-23,** in the Godot documentation, read through a summarizing tool. *Stable* is not marked with a number, so agreement with 4.7.2 is assumed for those pages.

- `res://default_bus_layout.tres` is the automatic layout; a player whose bus was renamed plays on `Master`; output above 0 dB is distorted. ([Audio buses, 4.7](https://docs.godotengine.org/en/4.7/tutorials/audio/audio_buses.html))
- `stream_paused` pauses and resumes the sounds of a player, and `stop()` ends all of them. ([AudioStreamPlayer, 4.7](https://docs.godotengine.org/en/4.7/classes/class_audiostreamplayer.html))
- `set_bus_mute` and `set_bus_volume_linear`. ([AudioServer, stable](https://docs.godotengine.org/en/stable/classes/class_audioserver.html))
- Import options and defaults: WAV uses Quite OK Audio (2) unless changed; the loop of Ogg Vorbis is off. ([WAV](https://docs.godotengine.org/en/stable/classes/class_resourceimporterwav.html), [Ogg Vorbis](https://docs.godotengine.org/en/stable/classes/class_resourceimporteroggvorbis.html))
- The documentation of `AndroidRuntime` contains an example that uses a system service, the vibrator. ([Android APIs](https://docs.godotengine.org/en/stable/tutorials/platform/android/javaclasswrapper_and_androidruntimeplugin.html))
- Android mutes other apps during an incoming call only if they use the media or game usage **and** obtained audio focus. ([Audio focus](https://developer.android.com/media/optimize/audio-focus))
- `getMode()` returns the current mode, among them *normal*, *ringing*, *in call*, *in communication* and *call screening*. ([AudioManager](https://developer.android.com/reference/android/media/AudioManager?hl=en))

**Calculated, 2026-12-23.** All 13 cues and both tracks were generated from the recipes with a throwaway script outside the repository: lengths as stated, peaks −9.0 dBFS, the largest cue 71 kB, the tracks 587 and 391 kB with loop points at silence. Compression raised the peak of the tracks to −11.5 dBFS, so the automated check accepts up to −11. Nobody listened to them.

**Assumptions**

| Assumption | Checked by |
| --- | --- |
| `MODE_NORMAL` is 0 and `getMode()` needs no permission | Observed in #3: 0 at rest, 1 while ringing, no permission. During a conversation: DV-09 |
| A phone that shows a call banner reports *ringing* | DV-09 |
| Stopping and pausing a player makes no audible click | DV-22 |
| The engine's default delay on Android is acceptable for *Reflex Grid*; it was not measured | DV-22 |
