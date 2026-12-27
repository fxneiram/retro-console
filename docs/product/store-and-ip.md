# Store listing, asset register and names

- **Issue:** #38
- **Requirements:** NFR-IP-001, FR-PRIV-001
- **Depends on:** [visual system](../design/visual-system.md), [audio](../services/audio.md), [privacy](privacy-and-compliance.md), [release process](../android/release-process.md)
- **Used by:** release checklist, part C; TC-CHK-20, TC-SET-05, RV-07, RV-20

This document lists what the store entry needs, how the origin of every asset is proved, and what was found about the names. No image, account or listing exists yet. The findings on names are **not a legal opinion**. **(H)** marks a project hypothesis.

## Listing

### Texts

Limits: title 30, short description 80, full description 4,000 characters ([Google](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en)). Spanish only (Q-002).

| Field | Text |
| --- | --- |
| Title | `Faxavi Retro Experience` |
| Short description | `Cinco minijuegos originales en una pantalla retro. Sin cuenta y sin conexión.` |
| Category | Game, *Arcade*. Tags are chosen in the console from its own list, at most those that describe a game in the app |
| Contact e-mail (required), website | Q-011. The website is needed for [`app-ads.txt`](../android/release-process.md#website). No telephone number |

Full description:

```text
Enciende la pantalla y elige un juego. Faxavi Retro Experience reúne cinco minijuegos originales en una biblioteca con líneas de barrido y colores de otra época. Las partidas son cortas y tu récord te espera en la portada.

LOS JUEGOS
• Reflex Grid: toca cada cuadrado antes de que se apague y no caigas en los triángulos.
• Memory Grid: encuentra las parejas de símbolos antes de quedarte sin intentos.
• Pixel Runner: salta, déjate caer y llega lo más lejos posible.
• Number Merge: une números iguales hasta llegar a 7 sin que se llene el tablero.
• Neon Dodge: esquiva lo que cruza la arena y recoge los discos.

CÓMO ES
• Se juega con un dedo y con el teléfono en vertical.
• Funciona sin conexión y sin crear una cuenta.
• Los récords y ajustes se guardan solo en tu dispositivo.
• Puedes reducir o quitar los efectos de pantalla y ajustar por separado la música y los sonidos.

ANTES DE INSTALAR
• La app contiene anuncios. Pueden aparecer al terminar una partida, nunca durante el juego.
• No hay compras.
• Está pensada para mayores de 13 años.
• Esta versión no es compatible con lectores de pantalla como TalkBack.
```

Release notes of 1.0.0: `Primera versión: cinco minijuegos, récords en el dispositivo y efectos de pantalla ajustables.`

**Rules for every text and image**

1. It describes only what the uploaded version does. A changed function changes the text in the same release.
2. No emoji, no capitals for emphasis in the title, no ranking, award, price or promotion, no "new" or "best", no call such as "install now", no quoted reviews, no repeated keywords ([metadata policy](https://support.google.com/googleplay/android-developer/answer/9898842?hl=en), [images](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en)).
3. No name, picture or comparison of another game, app, console or brand, also not "like …".
4. Nothing that appeals to children in particular ([audience](privacy-and-compliance.md#what-follows-for-the-design)).

### Images

Sizes from the [Play Console Help](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en) and the [icon specification](https://developer.android.com/distribute/google-play/resources/icon-design-specifications). The first three rows are required to publish.

| Asset | Google's rule | Ours | File in `source_assets/store/` |
| --- | --- | --- | --- |
| App icon | 512 × 512 px, 32-bit PNG, sRGB, at most 1,024 KB; full square, no rounded corners and no outer shadow | [The mark](#the-mark), opaque `bg` | `icon_512.png` |
| Feature graphic | 1,024 × 500 px, JPEG or 24-bit PNG without alpha | The mark in the centre, the five game icons in one row below; `bg`; no text; nothing important within 64 px of an edge (H) | `feature_1024x500.png` |
| Phone screenshots | 2 to 8; JPEG or 24-bit PNG without alpha; up to 8 MB; each side 320 to 3,840 px; 9:16 or 16:9. For games, at least 3 of 1,080 × 1,920 px or more that show play, to be eligible for recommendation | **Six** of 1,080 × 1,920 px: library, then one of each game in play | `phone_1.png` to `phone_6.png` |
| Tablet screenshots | Suggested, not required to publish | None in the first release | |
| Video | Optional | None | |
| Alternative text | Up to 140 characters for each image; does not begin with "image of" | [Below](#alternative-texts) | In this document |

**Screenshots are real.** They are taken from the released version on a computer, in a window of 1,080 × 1,920 px, in Spanish, with *Full* effects, at a moment that a player can reach within two minutes. No frame of a phone, finger, added slogan or retouching; no ad and no status bar. A visible change of a screen means a new picture in the same release.

### Alternative texts

| Image | Text |
| --- | --- |
| Feature graphic | `Letras FR de color ámbar sobre fondo oscuro, con los iconos de los cinco minijuegos` |
| 1 | `Biblioteca con los cinco minijuegos y el récord de cada uno` |
| 2 | `Reflex Grid: un cuadrado encendido y un triángulo en una cuadrícula` |
| 3 | `Memory Grid: tablero de cartas con varias parejas de símbolos abiertas` |
| 4 | `Pixel Runner: el corredor salta un obstáculo en un pasillo` |
| 5 | `Number Merge: tablero de números con los que pueden unirse resaltados` |
| 6 | `Neon Dodge: un círculo esquiva piezas que cruzan la arena` |

### The mark

One bitmap of 11 × 8 cells for the launcher, the splash and the store. `#` is a cell in `amber`; the fifth row is the gap.

```text
#####.####.
#.....#...#
#.....#...#
####..####.
...........
#.....#.#..
#.....#..#.
#.....#...#
```

| File | Size | Cell | Mark | Background |
| --- | --- | --- | --- | --- |
| `icon_512.png` (store) | 512 px | 28 px | 308 × 224 px | Opaque `bg` |
| `launcher_192.png` | 192 px | 12 px | 132 × 96 px | Opaque `bg` |
| `launcher_foreground_432.png` | 432 px | 19 px | 209 × 152 px | Transparent |
| `launcher_background_432.png` | 432 px | | None | Opaque `bg` |
| `launcher_monochrome_432.png` | 432 px | 19 px | 209 × 152 px, white | Transparent |
| `boot_splash.png` | 720 × 720 px | 28 px | 308 × 224 px | Transparent; the colour comes from the setting |

- The mark is centred; an odd remainder goes to the right and below. Edges are sharp, without smoothing.
- **Why 19 px.** An adaptive layer is 108 dp wide, here 4 px for each dp. Only a circle of 66 dp (264 px) is safe from every mask, and the mark must be at least 48 dp ([Android](https://developer.android.com/develop/ui/views/launch/icon_design_adaptive)). The diagonal of the mark is 258 px and its width 52 dp. With 20 px the diagonal would be 272 px.
- The five files other than the store icon are in `shared/icons/app/` and are named in the [preset](../android/configuration.md#common-values) and in `application/boot_splash/image`.

### Declaration of AI-generated images

**Fact:** for each image or video of the listing the console offers a box that declares AI-generated or AI-edited content; Google Play then shows a label on it. The page says that regulations require this "under certain circumstances", and neither defines them nor mentions sounds, texts or content inside the app ([Google](https://support.google.com/googleplay/android-developer/answer/17262077?hl=en)).

**Provisional (Q-015):** the box is ticked for the icon and the feature graphic if Claude made them, also by means of a script, and not for screenshots, which record what the app draws. The owner answers the form, truthfully for the file that is uploaded. The [register](#asset-register) shows how each was made.

### Content rating and ads

- The owner answers the rating questionnaire in the console, truthfully, and again when an update changes an answer. The result comes from ESRB in the countries of the first release ([Google](https://support.google.com/googleplay/android-developer/answer/9859655?hl=en)). The games contain no violence against living beings, fear, sexual content, language, drugs, gambling, purchases or contact between users, so the lowest rating is **expected, not known**.
- **Ads must fit the rating of the app** (same page). AdMob equates its label `G` with Google Play 3+ and `PG` with 7+ ([AdMob](https://support.google.com/admob/answer/10478094?hl=en)).
- **Decision:** the highest ad rating is **`G`**, not `PG` as assumed before. It fits every possible result. It probably removes some ads; how many is unknown. If the app is rated for 7 years or more, the owner may raise it to `PG`.
- The rating describes the content. It does not change the [declared audience](privacy-and-compliance.md#audience) of 13 and over.

### Declarations

The other answers for the console are in [privacy](privacy-and-compliance.md#store-declarations), and the order of the work in the [release checklist](../android/release-process.md#c-store-declarations). The draft of the policy is [here](privacy-policy-es.md).

## Asset register

**Decision:** one file, `source_assets/register.csv`, UTF-8, one line for each file that somebody could see or hear and that is not code: every image, font, sound, music track and store graphic. It is created with the first asset. An asset and its line enter in the same pull request.

| Column | Content | Rule |
| --- | --- | --- |
| `path` | Path in the repository | Unique; the file exists |
| `title` | What it is, in a few words | Not empty |
| `author` | Person, or tool for a generated file | Not empty |
| `origin` | `made`, `generated` or `licensed` | One of the three. `generated`: the output of a script or an AI tool |
| `source` | `made`, `generated`: path of the editable original or script in `source_assets/`. `licensed`: address of the exact file or release | Not empty; a path exists |
| `tool` | Program or AI model with version | Required for `generated` |
| `license` | `own`, or an SPDX identifier such as `OFL-1.1` | `licensed` never has `own`; no identifier containing `NC` or `ND` |
| `notice` | Heading of its notice in `credits.txt` | Required unless `own` or `CC0-1.0` |
| `sha256` | Of the file as received | Required for `licensed`; must match |
| `checked` | Date and person of the [originality checklist](../design/visual-system.md#originality-checklist) | `YYYY-MM-DD name`; not empty |

Example:

```csv
path,title,author,origin,source,tool,license,notice,sha256,checked
shared/fonts/share_tech_mono.ttf,Interface font,Carrois Type Design,licensed,<address of the file at a commit>,,OFL-1.1,Share Tech Mono,<hash>,2027-01-15 Name
shared/sounds/run_start.wav,Start of a run,generate_sounds.py,generated,source_assets/sounds/generate_sounds.py,<version>,own,,,2027-01-15 Name
games/pixel_runner/icon.png,Icon of Pixel Runner,<person>,made,source_assets/images/pixel_runner_icon.svg,,own,,,2027-01-15 Name
```

- **`own`** means that no third party has a claim known to us. Whether a file made by an AI tool is protected by copyright, and for whom, is not answered here.
- **A licence is accepted** by the rule of [audio](../services/audio.md#origin-and-licence): commercial use in an app, without a condition that the app cannot meet. Anything unclear stays out. Written permission outside a public licence is stored by the owner, because Google may ask for proof ([Google](https://support.google.com/googleplay/android-developer/answer/9888072?hl=en)).
- **Third-party code** is not here but in `addons/VERSIONS.md` ([workflow](../development/workflow.md)). Its notice is in `credits.txt` as well.
- **TC-CHK-20** compares the register with the files. It proves that lines exist and agree, not that they are true. That remains RV-07.

### Planned lines

| Files | Number | Origin expected |
| --- | --- | --- |
| `shared/fonts/share_tech_mono.ttf` | 1 | `licensed`, OFL-1.1 |
| [Symbols](../design/visual-system.md#symbols) in `shared/icons/`, and the dashed outline in `shared/theme/` | 10 | `made` or `generated` |
| Mark: `shared/icons/app/` | 5 | `generated` from the bitmap above |
| `icon.png` of each game; `symbols.png` of Memory Grid | 6 | `made` or `generated` |
| Console [cues](../services/audio.md#recipes) and two music tracks | 15 | `generated`, provisional (Q-012) |
| Game cues: `empty`, `flip`, `jump`, `drop`, `seven` | 5 | As above |
| Store: icon, feature graphic, six screenshots | 8 | `generated`; screenshots: tool = version of the app |

## Credits and licences

`CreditsScreen` (SC-10) shows, in this order:

1. App title and version from the project settings, and *Faxavi Games*.
2. TX-18: that the games, images and sounds were made for this app.
3. TX-19 as a heading, then `shell/credits/credits.txt`: the notices of other people's assets and of the plugin, in their original language. For each: a line `== <name>`, author, source and the complete licence text. Without other people's assets in a group, nothing is said about it.
4. `Engine.get_license_text()`: the licence of Godot, which is the one condition of using it ([Godot](https://github.com/godotengine/godot-docs/blob/4.7/about/complying_with_licenses.rst)).
5. The components inside the engine: name, copyright and licence of each entry of `Engine.get_copyright_info()`, then every text of `Engine.get_license_info()` ([Engine](https://github.com/godotengine/godot/blob/4.7.2-stable/doc/classes/Engine.xml)).

Parts 4 and 5 come from the engine, so they are right after an update of the engine.

- **One label for each section, one new section in each frame.** The whole has about 87,000 characters in 21 sections. Laying it out at once took 0.6 to 0.7 s on a computer without a display, which would be a visible stop on a phone. The first section is there when the screen opens; the rest appears below while the player reads. Closing the screen ends the work.
- `.txt` is not a resource, so the presets need the inclusion filter `shell/credits/*.txt`. Without it the file is missing in the package (observed).
- **Android libraries.** The ad plugin brings libraries of Google and AndroidX. The [list with versions and licences](../android/compatibility-experiment.md#libraries-and-licences) is from #3. **Open, before the first release:** the licence of 27 small libraries, and the complete notice texts for `credits.txt`.

## Names

Searched on 2026-12-23 with a web search and pages about apps. A search cannot prove that a name is free. **Not possible from here:** the search inside Google Play, the registration of domains and the registers of trademarks.

| Name | Found | Observation |
| --- | --- | --- |
| **Faxavi**, *Faxavi Games* | No exact match in two searches | An invented word, therefore distinctive in itself. Nearest names in the same field: [*Faxanadu*](https://en.wikipedia.org/wiki/Faxanadu), an old console game with a [US trademark record](https://trademark.justia.com/738/19/faxanadu-73819639.html), and [*Faxion Online*](https://trademarks.justia.com/859/75/faxion-online-85975255.html). Their present status was not read |
| **Faxavi Retro Experience** | No exact match | "Retro Experience" is descriptive; the first word distinguishes |
| **Retro Console** (working name) | [*Retro Game Console*](https://appgoblin.info/apps/com.retro.game.console.gzsg) on Google Play, about 67,000 installations, a collection of small games; [*Retro Arcade Console 10 in 1*](https://apps.apple.com/us/app/retro-arcade-console-10-in-1/id1631812417) for iPhone | **Neither distinctive nor free.** It is not used in the store or in the app; it remains only in the application ID, which users rarely see |
| **Reflex Grid** | [One page](https://pcgamecheck.com/play/reflex-grid) announces a browser game with this name; the text that could be read described another game | No app found |
| **Memory Grid** | [Same name on Google Play](https://chrome-stats.com/d/com.ind24x7.memory_grid), by Ind24x7 | Rules not stated on the page |
| **Pixel Runner** | [Same name on Google Play](https://appgoblin.info/apps/com.gmanapps.onepixelrunner), by G-MAN, 19 installations: endless runner, tap to jump, a hero of one pixel. Also [*Pixel Runner – Mobile*](https://apps.apple.com/ca/app/pixel-runner-mobile/id6747457897) and [a game on itch.io](https://jojogamedev.itch.io/pixel-runner) | **Same name and same genre.** Drop, beams, sections and look differ |
| **Number Merge** | [Same name on Google Play](https://appgoblin.info/apps/com.hbzmd.plqsk), by huangming, about 12,000 installations: rows rise on 6 × 8 cells, blocks are dragged together | Same name, other rules ([comparison](../games/number-merge.md#originality)) |
| **Neon Dodge** | [Same name on Google Play](https://appgoblin.info/apps/com.hamzafurkanatmaca.neondodge) | Q-013 |
| **Kite Gates** | No game found (2026-12-26). A board game, *Kites*, uses timers, not flight. The first working title *Glide Gap* was dropped for the browser game [*GapGlide*](https://pcgamecheck.com/play/gapglide), a ball through gaps | Working title (#84); Q-013 applies |
| **Fuel Lane** | No game found (2026-12-26). Other games share the idea of collecting fuel (*Out Of Fuel*, *Neon's Racer*) or of cars that signal a lane change (*No Brake Cars*). The first working title *Fuel Rush* was dropped: an Android endless highway race with fuel canisters has that name | Working title (#85); Q-013 applies |
| **Double Slide** | No game found (2026-12-26); results were sliding picture puzzles (*Slide Puzzle*, *Slide It+*). *Twin Tiles*, also considered, is a tile-matching game on Google Play and the App Store | Working title (#92); Q-013 applies |

**Consequence.** Four of the five game names are already the names of other apps. They are descriptive titles of entries inside our app and appear in the store only in the description and pictures. Whether that can be confused with somebody else's right is a legal question and is not decided here. Google Play may suspend an app that uses a confusingly similar trademark ([policy](https://support.google.com/googleplay/android-developer/answer/9888072?hl=en)). The owner decides whether to keep them (Q-013). A new title has at most 13 characters; the internal ID, such as `pixel_runner`, need not change.

### Checks by the owner

Before the domain is bought and **before the app is created in the Play Console**, because the application ID is permanent ([Google](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en)). About half an hour (H); each result with its date is written into #38 or a new issue.

- [ ] Google Play, in the app and on the web: "Faxavi", "Faxavi Games", "Faxavi Retro Experience"
- [ ] A domain registrar: the domain wanted, for example `faxavi.com`
- [ ] Trademark registers: that of the owner's country and of the largest markets, for example *MARCia* of IMPI in Mexico, for "Faxavi" and names that sound like it, in the classes for software and games
- [ ] The same names in the social networks that will be used

**If the same or a very similar name exists for software or games:** stop, choose another publisher name and repeat. Changing it before the first upload touches the application ID, the title, the mark and the texts; afterwards the ID cannot change.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| Register and files agree; licences, hashes and notices are valid | Automated check, TC-CHK-20 | NFR-IP-001 |
| Credits contain every notice, and the screen opens without a stop | Scene, TC-SET-05 | NFR-IP-001 |
| Originality of the whole app and of the store graphics; one outside person asked | Review, RV-07 | NFR-IP-001 |
| Listing: lengths, sizes, rules, equality with the app, AI declaration, answers | Review, RV-20 | FR-PRIV-001, NFR-IP-001 |

## Evidence and assumptions

**Read on 2026-12-23** through a summarizing tool, as stored copies from 9 November to 23 December 2026: the Google, AdMob and Android pages linked above. The console's own form decides on the day. The Godot files were read directly at the versions linked.

**Tried on 2026-12-23** with Godot 4.7.2 on Linux, outside the repository:

| Trial | Result |
| --- | --- |
| Size of the licence data | Licence of the engine 1,149 characters; 102 components with 7,862; 19 licence texts with 77,578 |
| All of it in one label, and in 21, at 32 u and 672 u wide | 695 and 577 ms until laid out |
| `--export-pack` with and without the inclusion filter | `credits.txt` present, and absent |

**Calculated:** the mark in every size, and the length of all listing texts, by a script.

**Assumptions:** the category *Arcade* and the questionnaire are as the pages describe; capitals as headings in the description are accepted, because the rule read concerns title, icon and developer name; the mark reminds nobody of a known product (RV-07).
