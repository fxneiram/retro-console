# Development workflow and automation

- **Issue:** #34
- **Requirements:** runs the automatic tests of every row of the [acceptance matrix](../testing/acceptance-matrix.md) at each push; its package job automates RV-01 to RV-03 for NFR-COMPAT-001, NFR-SEC-001 and NFR-SIZE-001
- **Depends on:** [ADR-0001](../adr/ADR-0001-godot-version.md), [ADR-0011](../adr/ADR-0011-test-framework.md), [ADR-0012](../adr/ADR-0012-android-build.md), [project structure](../architecture/project-structure.md), [testing strategy](../testing/strategy.md), [test cases](../testing/test-cases.md)
- **Used by:** #35 (signing, versions, release: [release process](../android/release-process.md))

This document applies from the day the owner authorizes development. Until then **no file named here exists**, no workflow is active, and work follows the [operating notes](../specification/operating-notes.md). **(H)** marks a project hypothesis.

## Principle

One owner and one coding agent need three things: the same tools everywhere, a check before a change enters `develop`, and a package that can be traced to its commit. All commands are scripts in `ci/`. GitHub Actions only calls them, so a check can be repeated on a computer.

| File | Does |
| --- | --- |
| `ci/versions.env` | The only list of tool versions and checksums |
| `ci/setup.sh` | Downloads the tools into `~/.cache/retro-ci/`, compares checksums, prints versions |
| `ci/check.sh` | [Steps 1 to 6](#checks) |
| `ci/framework_check.sh` | FW-01, FW-03, FW-05, FW-06 and FW-08: the framework checks that need their own run of the engine; `check.sh` calls it after step 3 |
| `ci/lib.sh`, `ci/addons_hash.sh` | Shared paths and the test command; the hash of a folder of third-party code |
| `ci/package_list.py` | TC-CHK-19: reads the file list of exported project data; also used for RV-03 |
| `ci/examine_package.py` | RV-01 to RV-04 of one APK or bundle, read from `aapt2` or `bundletool`; expected values from `export_presets.cfg` and [permissions](../android/permissions.md#allowed) |
| `ci/gdtoolkit-requirements.txt` | gdtoolkit and its dependencies with hashes, for `pip --require-hashes` |
| `ci/package.sh <preset>` | [Exports and examines](#package) one package |
| `ci/gdlintrc` | Linter settings. gdlint reads the file of its working directory, so `check.sh` runs it in `ci/` |
| `.github/workflows/checks.yml`, `package.yml` | Call the scripts |

`ci/` has a `.gdignore`, so the engine ignores it and it is in no package. The scripts are written for Bash on Linux; on Windows they run in WSL (assumption, not tried).

## Branches

| Rule | |
| --- | --- |
| `develop` | The only permanent branch. It always passes the checks. No `main` |
| Work | A short branch from `develop`: `<type>/<issue>-<words>`, for example `feat/52-reflex-grid-rules`. One issue for each branch |
| Entry | A pull request with green checks, merged by **squash**; the branch is deleted. Its description names the issue, the requirements and what was tested by hand |
| Documents only | May go to `develop` directly, as now |
| Release | A tag `v<version name>` on a commit of `develop` ([versions](../android/release-process.md#versions)) |
| Correction of a released version | From `develop`, like any change. Only if `develop` contains something that cannot be released yet, a branch `fix/…` starts at the tag |
| Never | Force-push to `develop`; merge with a red or missing check |

*Assumption:* GitHub does not enforce these rules for a private repository on the free plan. They are then a convention, and the agent and the owner follow it.

## Commits

`<type>(<area>): <what it does> (#<issue>)`: English, imperative, at most 72 characters in the first line. The area is optional.

| Type | For |
| --- | --- |
| `feat`, `fix`, `refactor`, `perf` | Behaviour added, corrected, unchanged, faster |
| `test`, `docs`, `build`, `chore` | Tests; documents; presets, `ci/`, `addons/`; the rest |

- Examples: `feat(memory-grid): deal boards by level (#54)`, `fix(session): ignore Back while a run ends (#61)`.
- A change of rules that replaces a [replay](../testing/strategy.md#replays) says why in the body, and contains nothing else.
- A change of behaviour changes the document that specifies it in the same pull request.

## Code style

1. [Names](../architecture/project-structure.md#names) and the order of a file follow the Godot style guide. Tabs, lines of at most 100 characters.
2. **Formatter:** `gdformat` of gdtoolkit 4.8.0. Its result is right by definition; nobody formats by hand. It writes `@abstract class_name MiniGame` in one line.
3. **Linter:** `gdlint` of the same package, for names, line length, and doubtful expressions. Rules that the engine already covers, or that only count things, are switched off: `class-definitions-order`, `function-arguments-number`, `max-file-lines`, `max-public-methods`, `max-returns`, `no-elif-return`, `no-else-return`, `unnecessary-pass`, `unused-argument`, `unused-variable`.
4. **Engine warnings are errors.** The engine then refuses to load the script.

| Setting under `debug/gdscript/warnings/` | Value |
| --- | --- |
| Every warning whose default is *Warn* | *Error* (2) |
| `untyped_declaration` | *Error* (2): types are obligatory |
| `integer_division` | *Ignore* (0): the rules of the games divide integers on purpose |
| `unused_signal` | *Ignore* (0): the signals of a base class are emitted by others |
| `directory_rules` | `res://addons`: exclude, the default; `res://addons/app_export`: include |
| All others | Default |

A single exception uses `@warning_ignore` with a comment that gives the reason. Comments explain why, not what, and are in English.

**Tried on 2026-12-23** with gdtoolkit 4.8.0: a sample with `@abstract`, typed dictionaries, variable arguments, lambdas and `match … when` was read and formatted, and Godot 4.7.2 accepted the result. gdtoolkit does not state which version of Godot it supports. If it one day fails on valid code, that file is excluded from it; the engine's own check stays.

## Pinned versions

| Tool | Version | Fixed by |
| --- | --- | --- |
| Godot editor, Linux x86_64 | 4.7.2-stable | SHA-512 `9aa00f7a…ed54c65` from the release's `SHA512-SUMS.txt`; equal to the file downloaded on 2026-12-23 |
| Godot export templates | 4.7.2-stable, 1.28 GB | SHA-512 `ca4d71c4…ccb84079` from the same list; not downloaded |
| GUT | 9.7.1 | Copy in `addons/gut/` |
| Ad plugin | 5.1.0 ([ADR-0002](../adr/ADR-0002-ad-provider.md)), with its Android template for 4.7.2 | Copy in `addons/`, [native files included](#files-of-the-ad-plugin). SHA-256 of the downloads: `8c53ff52…355726f` and `f7fdf644…7ee05ee` |
| bundletool | 1.18.3, for bundles only | SHA-256 `a099cfa1…1028e29` of the file downloaded on 2026-12-23 |
| gdtoolkit | 4.8.0, Python 3.11 or later | `pip` with hashes, own virtual environment |
| Runner | `ubuntu-24.04`, never `ubuntu-latest` | Label. GitHub changes its contents; the log prints the image version |
| Java | 17 | `JAVA_HOME_17_X64` of the runner |
| Android SDK | Platform 36, build tools 36.1.0, NDK 29.0.14206865 | The values of the [engine's template](../android/configuration.md#the-gradle-project). All three are in the runner image of 2026-11-29 |
| `actions/checkout`, `actions/cache`, `actions/upload-artifact` | 7, 6, 7: the main versions in their repositories on 2026-12-23 | The full commit SHA of a published release, with the version as a comment, entered when the workflow is written |

- `versions.env` holds the complete checksums. A download that differs stops the run.
- `addons/VERSIONS.md` records name, version, source, licence and one SHA-256 for each folder of third-party code. The hash is that of the sorted list of the SHA-256 and path of each file. TC-CHK-18 calculates it again, so a local change is noticed.
- A version changes only in its own pull request, with the repetitions that the [regression rules](../testing/strategy.md#regression) ask for.

### Files of the ad plugin

**Observed in #3:** if Godot runs **without a window** and the native files of the plugin are missing, the plugin downloads them from its GitHub release and does not check them. That would happen in every run of the checks.

- The Android template is unpacked in `addons/admob/android/bin/` and is in Git. The plugin's own `.gitignore` excludes that folder, so the files are added with `git add --force`.
- For iOS, `addons/admob/ios/bin/package.gd` contains only the line `const VERSION := "5.1.0"`. The plugin then finds iOS "installed" and downloads nothing.
- The checksums of the two downloads are compared once, when they are added; TC-CHK-18 guards the copy afterwards. `addons/VERSIONS.md` names the iOS file as our only addition.

## Checks

`checks.yml`, one job, no secret, token with `contents: read` only.

| | |
| --- | --- |
| **Runs on** | Each pull request to `develop`, and each push to `develop` |
| **Skipped** | If only `docs/**` and `*.md` changed |
| **Newer push to the same branch** | Cancels the older run |
| **Hard limit** | 15 minutes for the job, 10 minutes for one call of the engine (H) |
| **Cache** | The tools of `setup.sh`, by the hash of `versions.env`. `.godot/` is not kept |

| # | Step | Fails if |
| --- | --- | --- |
| 1 | `gdformat --check` and `gdlint` on all `.gd` outside `addons/`, and on `addons/app_export/` | A file would change, or a problem is found |
| 1b | TC-CHK-18: `ci/addons_hash.sh` for each folder of `addons/VERSIONS.md` | A hash differs |
| 2 | `godot --headless --import`, **twice** | The second run prints an error. The first may complain about translations that it is about to create ([observed](../architecture/project-structure.md#verified-facts-2026-12-22-godot-47)). The exit code alone proves nothing |
| 3 | All tests, prefix `test_`, `--fixed-fps 60` | See below |
| 4 | Replays at other rates, prefix `rate_`, with `--fixed-fps 30` and again with `7` | See below |
| 5 | Tests in real time, prefix `real_`, without `--fixed-fps` | See below |
| 6 | `godot --headless --export-pack release_check <file>.zip`; read its list | TC-CHK-19 |

- **Steps 3 to 5** fail if the exit code is not 0, **or** the JUnit file is missing, **or** a script was not run. The commands are in [Running the tests](../testing/strategy.md#running-the-tests).
- All steps run even if an earlier one failed, except after step 2, so that one run shows every fault.
- If a step fails, the log and the JUnit files are kept for 7 days. A green run stores nothing.
- Step 6 needs neither the Android SDK nor the export templates. It is therefore the cheap check of what enters the package.

**Not in this job:** the export to Android ([Package](#package)); the [effect card](../design/visual-system.md#measuring-the-budget), which is repeated on a computer when a shader, the theme or the engine changes (RV-05); every DV case.

### What it costs

**Since 2026-12-26 the repository is public**, so the standard runners cost nothing and have no monthly limit. The owner's free minutes for private repositories had run out in December 2026, which stopped the first check. The rest of this section describes the private case.

GitHub's free plan includes 2,000 minutes each month on the 2-core Linux runner for private repositories, and 500 MB of artifacts. One page gives it as minutes, another as 12 USD at 0.006 USD a minute, which is the same. Without a payment method, use stops when it is consumed; nothing is charged. ([Included usage](https://docs.github.com/en/billing/reference/product-usage-included), [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions))

At 8 minutes for a run (H) that is 250 runs in a month, about 8 a day. No payment method is added. If the limit is reached, the scripts are run on a computer and the pull request says so.

## Package

`package.yml` builds and examines the `release_check` APK. #3 proved the export with these commands on a Mac, as debug APK and release AAB ([experiment](../android/compatibility-experiment.md)). A release APK and GitHub's runner have not been tried.

| | |
| --- | --- |
| **Runs on** | A start by hand, each tag `v*`, and each pull request to `develop` that changes the presets, `project.godot`, `addons/`, the package scripts, `versions.env` or this workflow: otherwise a fault of the packaging would first show after it entered `develop` |
| **Hard limit** | 45 minutes (H) |
| **Secrets** | None. It signs with a key made for this run and thrown away |

| # | Step |
| --- | --- |
| 1 | Refuse a working copy with changes. For a tag: its name must equal `v` and the project setting `application/config/version` |
| 2 | `setup.sh` with the export templates; set `JAVA_HOME` to Java 17 and `ANDROID_HOME` |
| 3 | Delete `android/`; import as in the checks |
| 4 | `godot --headless --install-android-build-template --export-release release_check <file>` with the three `GODOT_ANDROID_KEYSTORE_RELEASE_…` variables of the temporary key |
| 5 | Examine the APK: RV-01 with `aapt2 dump badging` and `xmltree`; RV-02 with `aapt2 dump permissions`; RV-03 with its file list; alignment with `zipalign -c -P 16 -v 4` |
| 6 | Write the file, its SHA-256 and a text with commit, `versions.env`, runner image, permissions and sizes. Keep them for 14 days |

- **This automates RV-01 to RV-03 for `release_check`.** For a bundle (`closed_test`, `store`) they are repeated at the [release](../android/release-process.md#b-bundle) with `bundletool`, because that is the file that users receive.
- **The bundles are never built on GitHub.** They need the upload key, and the key stays with the owner. `ci/package.sh closed_test` or `store` builds them on the owner's computer, asks for the key, and [deletes the copy that the engine makes of it](../android/release-process.md#no-secret-in-the-repository).
- An APK of this job cannot be installed over one with another signature. The older one is uninstalled first, which erases its records.
- `dev` and `device_tests` are exported on the computer that is connected to the phone.

**Facts from the source of 4.7.2:** without a saved editor setting, the engine takes the Java and SDK folders from `JAVA_HOME` and `ANDROID_HOME` ([export.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/export/export.cpp)). The keystore is read from `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `…_USER` and `…_PASSWORD`, and the same with `DEBUG` ([export_plugin.h](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/export/export_plugin.h)). `--install-android-build-template` works only together with an export ([main.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/main/main.cpp)).

## Artifact names

```text
faxavi-retro_<version name>_<version code>_<preset>_<commit>.<apk|aab>
faxavi-retro_1.0.0_7_release-check_3f9c2ab.apk
```

- `<commit>` is the first 7 characters. Next to each file lies the same name with `.sha256` and `.txt`.
- The preset is written with hyphens. A file without this name is never uploaded to Google Play.
- The name comes from the project setting, the code from the presets; [how they advance](../android/release-process.md#versions).

## Reproducibility

**Goal:** from a commit, anyone with the tools of `versions.env` gets a package with the same content.

1. Only a clean copy of a pushed commit is packaged for others.
2. Nothing generated is in Git, and nothing in the package comes from outside Git, `versions.env` or the libraries that the ad plugin names with exact versions. It names two with exact versions, and the others follow from them ([list](../android/compatibility-experiment.md#libraries-and-licences)).
3. The build writes no date, user name or path into the app. The commit is in the file name and the text, not in the app.
4. The comparison is made with the project data: `--export-pack` of the same commit must give the same SHA-256. *Observed:* two exports of a small project on the same computer were identical.
5. Equal APK or AAB files, byte for byte, are **not** promised: signature and Gradle may differ.
6. For each release the `.txt`, the SHA-256 and the tag are [kept](../android/release-process.md#e-afterwards).

## Daily work

1. `ci/setup.sh` once, and after each change of `versions.env`. Then open the project with that Godot version only.
2. Take an issue whose dependencies are closed; create the branch.
3. Write the tests of the named [cases](../testing/test-cases.md) together with the code.
4. `ci/check.sh`. It is the same as on GitHub.
5. Pull request; read the complete difference once; merge when green; close the issue with the evidence.

**A change is finished when** the checks are green, its cases exist and pass, documents and the [acceptance matrix](../testing/acceptance-matrix.md) agree with it, new assets are in the [register](../product/store-and-ip.md#asset-register), and DV cases that it affects are named in the issue.

**The first task of development** is the empty project with `ci/`, `checks.yml` and FW-01 to FW-09. No feature begins before it is green.

## Rejected infrastructure

| Rejected | Reason |
| --- | --- |
| Actions by others for Godot, Android or releases | Foreign code with access to the repository, to save about twenty lines |
| Own container image | Must be built, stored and updated; the cache gives the same speed |
| Own runner | A computer that must stay on and be protected |
| Export to Android at every push | Slow, 1.28 GB of templates, and its faults are rare. Step 6 finds most faults of the package |
| Emulator in the automation | Slow, and it proves neither speed nor ads. One check with API 24 is [done by hand](../android/release-process.md#android-7) |
| Upload key or Play access on GitHub; automatic publication | A release happens rarely and needs the owner's eyes; a key that is not there cannot leak |
| Several operating systems or Godot versions | One version is supported; Linux is the reference |
| Nightly builds | Nothing changes without a push |
| Code coverage | No tool in use offers it; completeness is judged by the acceptance matrix |
| Hooks before a commit | One more installation; `ci/check.sh` does the same |
| `main` and release branches | One version is in use at a time |
| Git LFS | The assets are small: the package stays below 80 MB |
| Automatic version updates | They would arrive without the tests on the device |
| Static analysis services | The engine's warnings and gdtoolkit cover GDScript |

## Evidence

**Tried on 2026-12-23**, outside this repository, with Godot 4.7.2 for Linux, GUT 9.7.1 and gdtoolkit 4.8.0:

| Trial | Result |
| --- | --- |
| `--import` with a script that breaks a warning set to *Error* | Exit code 0 and **no message**. Only loading the script shows the fault, hence TC-CHK-17 |
| `load()` of such a script | Not null, but `can_instantiate()` is false |
| `untyped_declaration`, `integer_division`, `unused_signal` as errors | Each stops the script; code in `addons/` is not examined |
| `--export-pack` of an Android preset without templates, SDK or Java | Works; the excluded folder is absent; a script with an error **is** packaged |
| `-gprefix=rate_`, and an environment variable read by a test | Only those files run; the variable is visible |

**Not tried:** any export to Android, any workflow on GitHub, and the times and sizes marked (H).

Runner contents were read in the [image description](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2404-Readme.md), version 20261129.29.1. GitHub's advice to pin actions and limit the token: [secure use](https://docs.github.com/en/actions/reference/security/secure-use). Version of gdtoolkit: [PyPI](https://pypi.org/project/gdtoolkit/), 13 December 2026.
