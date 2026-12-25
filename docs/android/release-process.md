# Signing, versions and release

- **Issue:** #35
- **Decision:** [ADR-0012](../adr/ADR-0012-android-build.md) (presets)
- **Depends on:** [configuration](configuration.md), [permissions](permissions.md), [workflow](../development/workflow.md), [test cases](../testing/test-cases.md), [privacy](../product/privacy-and-compliance.md)
- **Requirements:** FR-ADS-007, FR-PRIV-001, NFR-COMPAT-001, NFR-SEC-001, NFR-SIZE-001, NFR-STAB-001
- **See also:** [store listing, asset register and names](../product/store-and-ip.md)

This document applies after the owner authorizes development. No key, account, package or tag exists yet. **(H)** marks a project hypothesis. Links after a statement are its official source; dates are under [Evidence](#evidence-and-assumptions).

**Who does what.** The owner holds the accounts, the key and its password, accepts the terms, answers declarations and presses every button that publishes. Claude prepares the commit, the reports and the texts. Claude never receives the key or its password.

## Keys

| Key | Holder | Use | If lost |
| --- | --- | --- | --- |
| **App signing key** | Google, which creates it (*Play App Signing*) | Signs what users install | Not possible for us to lose. It is fixed once the app is on the open track or in production ([Google](https://support.google.com/googleplay/android-developer/answer/9859348?hl=en)) |
| **Upload key** | The owner | Proves that a bundle comes from the owner | Google replaces it; users notice nothing ([Android](https://developer.android.com/studio/publish/app-signing)) |
| Debug key | Each computer | `dev`, `device_tests`, `release_check` | Create another |

**Decision:** Google generates the app signing key. Bringing our own would allow the same signature in another store, which is not planned, and its loss could not be repaired.

### Creating the upload key

Once, on the owner's computer, outside the repository, with Java 17. `keytool` asks for the password:

```text
keytool -genkeypair -keystore faxavi-upload.keystore -storetype PKCS12 -alias upload -keyalg RSA -keysize 4096 -validity 10950 -dname "CN=Faxavi Games"
keytool -export -rfc -keystore faxavi-upload.keystore -alias upload -file faxavi-upload-certificate.pem
```

- Google asks for RSA of 2048 bits or more ([Google](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en)) and a validity that ends after 22 October 2033; 25 years are advised ([Android](https://developer.android.com/studio/publish/app-signing)). 10,950 days are 30 years.
- **One password** for the file and the key: the engine passes the same value for both ([build.gradle](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/java/app/build.gradle)). At least 20 letters and digits, made by a password manager and used nowhere else.
- The SHA-256 of the certificate is public. It is stored in `ci/versions.env` as `UPLOAD_CERT_SHA256`, so that a bundle signed with another key is noticed.

### Backup

| What | Where |
| --- | --- |
| Key file | The owner's computer, **and** one copy on a medium that is not in that computer, **and** one in the owner's password manager or another encrypted store |
| Password | The password manager only, never beside the file |
| Test | Before the first upload and once a year: read a copy with `keytool -list -keystore <copy> -alias upload` |

**Lost or exposed:** create a new key; in the Play Console request the *upload key reset* with the new `.pem` ([Google](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en)); replace `UPLOAD_CERT_SHA256`. How long it takes is not stated on the pages read. More urgent than the key is the **Google account**: whoever controls it controls the app. It uses two-step verification with recovery codes stored offline.

### No secret in the repository

1. The key, its password and account data are never in Git, in an issue, in a chat or on GitHub Actions.
2. The keystore fields of the presets stay empty (TC-CHK-15). `.gitignore` contains `*.keystore`, `*.jks`, `*.pepk`, `*.p12`, `.godot/` and `android/`.
3. `ci/package.sh` asks for the file and, without showing it, the password. It gives them to that one call of the engine as `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `…_USER` and `…_PASSWORD`, and writes neither to a file.
4. **The engine copies the key** to `.android/release.keystore` inside the Gradle project and does not delete it in the code read, although no copy was found after the export of #3 ([export_plugin.cpp](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/export/export_plugin.cpp)). `package.sh` therefore deletes `android/` at the end, **also after a failure**.
5. The engine passes the password to Gradle as an argument, so other programs on the computer can see it during the build. The build runs only on the owner's own computer, and the Gradle process is ended with `gradlew --stop` before the folder is deleted.

## Versions

| Value | Place | Rule |
| --- | --- | --- |
| **Name** `MAJOR.MINOR.PATCH` | Project setting `application/config/version`, the only place. `version/name` of every preset stays **empty**; the engine then uses the project's | Shown to users; also given to `Diagnostics` |
| **Code** | `version/code`, the same number in every preset (TC-CHK-15) | Starts at 1 and rises by 1. Never shown to users |

1. **One upload, one commit, one name, one code, one tag.** Every bundle that is uploaded to any track has a new name **and** a new code, also if the previous one was rejected or never reached a user.
2. The code never goes back and is never used twice. Google Play refuses a used code and allows at most 2,100,000,000; Android refuses to install a lower one ([Android](https://developer.android.com/studio/publish/versioning)).
3. PATCH: corrections. MINOR: a new game, language or function. MAJOR: 0 until the first production release, which is `1.0.0`; afterwards only for a redesign.
4. Both values change in one commit, `chore: prepare 1.0.1 (code 6)`, through a pull request. The tag `v1.0.1` is set on it and never moved.
5. `dev`, `device_tests` and `release_check` have the values of the last such commit. They are not uploads, so repeated numbers do no harm; the commit in the [file name](../development/workflow.md#artifact-names) tells them apart.

| Example | Name | Code | Preset | Tag |
| --- | --- | --- | --- | --- |
| First closed test | 0.9.0 | 1 | `closed_test` | `v0.9.0` |
| Testers find a crash | 0.9.1 | 2 | `closed_test` | `v0.9.1` |
| First candidate with live ads | 1.0.0 | 3 | `store` | `v1.0.0` |
| Its declaration of permissions was wrong; nobody received it | 1.0.1 | 4 | `store` | `v1.0.1` |
| Correction after publication | 1.0.2 | 5 | `store` | `v1.0.2` |
| A sixth game | 1.1.0 | 6 | `store` | `v1.1.0` |

The first version that users see in production may therefore be 1.0.1. That is accepted.

## Which build goes where

| Track | Preset | Who | Purpose |
| --- | --- | --- | --- |
| None, by cable | `release_check` | Owner | The device pass before a tag |
| Internal test | `closed_test`, `store` | Owner's phone only | The package as Google Play delivers it. Available to at most 100 people, without complete setup ([Google](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en)) |
| Closed test | `closed_test` | 12 testers or more | Google's condition, and other devices |
| Open test | None | | Not used; it needs production access first |
| Production | `store` | Users | |

**Decision: a fifth preset, `closed_test`.** It equals `store` without the feature `live_ads`: same bundle format, architectures, key and application ID, but Google's test ads.

| Option for the closed test | Assessment |
| --- | --- |
| **`closed_test`** | Testers see consent, ad position and sound handling with test ads, on many devices. Costs one preset, compared by the same script |
| `store` | Invited friends would load live ads for two weeks, some of them to help the owner. That risks an invalid-traffic penalty; and until the app is public AdMob limits its ads anyway |
| `release_check` | An APK with the debug key; Google Play takes neither |

The production bundle is thus a new build of almost the same project. The difference is one feature flag, and it is examined by RV-13, RV-19 and DV-23.

## Accounts, once

The owner does this before the closed test. Order matters where one step needs another.

| # | Step | Note |
| --- | --- | --- |
| 1 | Settle Q-011, Q-013 and Q-014, and the [name checks](../product/store-and-ip.md#checks-by-the-owner) | The application ID is **permanent** from the creation of the app ([Google](https://support.google.com/googleplay/android-developer/answer/9859152?hl=en)) |
| 2 | Public website with the privacy policy, and `app-ads.txt` in the **root** of its domain | See [website](#website) |
| 3 | Play Console account, with a payments profile | Google Play shows the **legal name**, the country and the developer e-mail of a personal account. The full address is shown if the account sells apps or purchases, which this one does not ([account](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en), [merchant accounts](https://support.google.com/googleplay/android-developer/answer/13634081?hl=en)) |
| 4 | Verify the phone with the Play Console app | New personal accounts; a real phone with Android 10 or later that is not rooted ([Google](https://support.google.com/googleplay/android-developer/answer/14316361)). The reference device serves |
| 5 | Create the app: `com.faxavi.retroconsole`, game, free, default language Spanish (Latin America) | Accept Play App Signing and Google's key |
| 6 | AdMob account; add the app as *not in a store*; create one interstitial unit | Gives the two identifiers for the [project](configuration.md#common-values) and `ad_units.gd` ([AdMob](https://support.google.com/admob/answer/9989980?hl=en)) |
| 7 | Publish the two consent messages (PD-6), in Spanish, with the address of the policy | Without them no form ever appears ([AdMob](https://support.google.com/admob/answer/10113207?hl=en)) |
| 8 | Register the reference device in AdMob as a test device, with its advertising ID | Live units then deliver ads in test mode to it; up to 24 hours ([AdMob](https://support.google.com/admob/answer/9691433?hl=en)) |

### Website

AdMob requires an `app-ads.txt` for every new app; without it ads are not served fully ([AdMob](https://support.google.com/admob/answer/14538460?hl=en)). The file is in the root of the developer website that the store listing names. Its content is one line that AdMob shows. The crawler also looks one subdomain level up ([AdMob](https://support.google.com/admob/answer/9363762?hl=en)).

A page in a **folder** of somebody else's domain is therefore not enough. A free site with its own subdomain should be, and an own domain certainly is. This belongs to the answer to Q-011. It delays only income, never a release.

## Release checklist

One issue `[RELEASE] <name>` is opened for each upload, with this list; each line gets its evidence. **A line that fails stops the release.**

### A. Candidate

- [ ] `develop` is green; no open fault marked critical or high
- [ ] If engine, plugin, ad SDK or permissions changed: [data inventory](../product/privacy-and-compliance.md#data-inventory) and [permissions](permissions.md) reviewed again
- [ ] `release_check` built from the candidate; the *Release* part of the [regression set](../testing/test-cases.md#regression-set) for that build has passed, and *Content* where it applies
- [ ] DV-24, the Android 7 check, when it is [due](#android-7)
- [ ] Privacy policy address in the app is not empty and opens without a login (FR-PRIV-001)
- [ ] For `store`: the live ad unit and the real AdMob application ID are entered
- [ ] Name and code raised; pull request merged; tag set

### B. Bundle

- [ ] `ci/package.sh closed_test` or `ci/package.sh store` on a clean copy of the tag
- [ ] Its automatic examination is green:

| Check | Command |
| --- | --- |
| Valid bundle | `bundletool validate --bundle=<aab>` |
| Manifest, RV-01; permissions, RV-02 | `bundletool dump manifest --bundle=<aab>` |
| Files, RV-03 | File list of the bundle; project data are under its asset folders |
| 16 KB pages | `bundletool dump config --bundle=<aab>` shows `PAGE_ALIGNMENT_16K` |
| Size, RV-04 | `bundletool build-apks --bundle=<aab> --output=<apks>`, then `bundletool get-size total --apks=<apks> --human-readable-sizes`; the maximum counts |
| Signature and version, RV-19 | `jarsigner -verify <aab>` **and** the SHA-256 of `keytool -printcert -jarfile <aab>` equals `UPLOAD_CERT_SHA256`; name and code equal the tag |

The fingerprint is compared because `jarsigner -verify` also ends with code 0 for a file without any signature (observed).

### C. Store declarations

RV-20: open every item of *App content* and the store settings, also for an update, and compare.

- [ ] Privacy policy: the same address as in the app
- [ ] Ads: yes
- [ ] App access: everything is available without a login
- [ ] Target age groups: 13–15, 16–17, 18 and over
- [ ] Content rating: questionnaire answered; the ad rating `G` fits [every result](../product/store-and-ip.md#content-rating-and-ads)
- [ ] Data safety: equal to the [table](../product/privacy-and-compliance.md#data-safety), compared with Google's disclosure for the **shipped** SDK version
- [ ] Advertising ID: used, for advertising and fraud prevention
- [ ] Any other declaration that the console asks for, such as government, financial or health apps: the app has none of these functions. *These forms were not read*
- [ ] Countries: the Spanish-speaking countries of Latin America; **not** Brazil, **not** the United States (Q-010). The closed track follows production unless it is separated ([Google](https://support.google.com/googleplay/android-developer/answer/7550024?hl=en))
- [ ] LQ-2 and LQ-5 are answered, or the owner has [accepted the remaining risk](../product/privacy-and-compliance.md#without-a-lawyer) for each country. Only for production
- [ ] [Listing](../product/store-and-ip.md#listing) complete and true for this version: texts, images, alternative texts, declaration of AI-generated images, contact e-mail, website

### D. Upload

- [ ] Internal test first. Installed from Google Play on the reference device: starts, one run of each game, record kept over the update from the previous version
- [ ] For `store`: DV-23, the live unit on the registered phone
- [ ] [Pre-launch report](#pre-launch-report) read
- [ ] The same bundle, not a new upload, is added to the closed track or production
- [ ] Release notes in Spanish, at most 500 characters
- [ ] Owner presses the button

### E. Afterwards

- [ ] `.aab`, `.txt`, SHA-256 and the pre-launch report stored by the owner with the tag's name. Not in Git
- [ ] After 1, 3 and 7 days: crashes, ANRs and reviews. After 28 days: RV-18
- [ ] First release only: which figures on returning users the Play Console and AdMob really show is written into [diagnostics](../services/diagnostics.md#population-sources)

## The first release

```mermaid
flowchart TD
  A[Accounts and website] --> B[0.9.0 closed_test: internal track]
  B --> C[Closed track, 12 testers or more]
  C -->|fault| D[0.9.x, same track] --> C
  C -->|14 days in a row and feedback answered| E[Owner applies for production]
  E -->|more testing demanded| C
  E -->|granted| F[1.0.0 store: internal track, DV-23]
  F --> G[Production, 100 %]
  G --> H[Link the app in AdMob, app-ads.txt, review]
  H --> I[Ads served without limit]
```

### Closed test

**Facts** ([Google](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en)): it applies to personal accounts created after 13 November 2023. At least **12 testers** must be opted in **continuously for 14 days**. Someone who leaves and returns starts again. Then the owner applies for production and answers questions about the test, the app and its readiness. The review usually takes up to 7 days. Google may ask for a longer test if there are too few testers or too little use.

**Plan**

1. **Invite 20 people (H)**, so that some may leave. Each needs an Android phone and a Google account in an included country. They are adults, because their contact data are handled; friends and family are fine, paid tester services are not used.
2. They receive the opt-in link and one message: stay opted in for 14 days, play each game at least twice, write what was unclear, to which address. Phones with Android 7 to 10 and weak phones are especially wanted, because the project has only one device.
3. A table kept by the owner, outside Git, holds model, Android version, date of opting in and feedback, without more personal data than that. It is deleted after production access.
4. Corrections during the test are normal new versions. The page does not say that an update restarts the 14 days.
5. The answers to Google's questions come from that table. They are true: no invented tester or feedback.

**Shortest time from the first closed release to production:** about 3 to 4 weeks (14 days, the application's review, and the review of the release).

### After publication

- The first production release goes to 100 %: Google offers a staged rollout only for updates ([Google](https://support.google.com/googleplay/android-developer/answer/6346149?hl=en)), and managed publishing is not possible the first time ([Google](https://support.google.com/googleplay/android-developer/answer/9859654?hl=en)).
- **Ads are limited at first.** AdMob reviews only apps that are public in a store: usually 2 to 3 days after linking ([AdMob](https://support.google.com/admob/answer/10564477?hl=en)). The app behaves as without an ad (FR-ADS-003).
- The owner's phone stays registered as a test device. Nobody is asked to look at or tap ads.

## Updates and faults

- **Updates:** checklist A to E, then 20 % of users; after 3 days without a new crash, 100 % (H).
- **A bad release cannot be taken back from those who have it.** During a staged rollout it is halted: nobody else gets it ([Google](https://support.google.com/googleplay/android-developer/answer/6346149?hl=en)). A release at 100 % can be halted too, except the first one on a track; new users then get the version before ([Google](https://support.google.com/googleplay/android-developer/answer/16285429?hl=en)). In both cases the remedy is a **higher** version.
- A correction keeps reading the documents that the faulty version wrote ([migration](../services/persistence.md#versions-and-migration)).
- An urgent correction may limit the device pass to DV-01, DV-02, DV-11, DV-14, DV-15, DV-19 and the area of the change. All of part B, C and D stays.
- **Yearly work:** Google raises the required target SDK regularly, and from 1 February 2027 it refuses updates without [16 KB pages](configuration.md#16-kb-pages). Each needs a version of the engine that supports it.

## Devices we do not own

### Android 7

**Decision:** one check with an emulator, DV-24, before the first closed test and after a change of engine, plugin, ad SDK or minimum SDK. It is not in the automation.

- Build: `dev` with `x86_64` added locally ([configuration](configuration.md#environments)), because an emulator on an ordinary computer needs it.
- It proves that the app installs, starts, draws, saves and takes touches on API 24. It says nothing about speed or a real maker's Android.
- *Not tried:* whether the emulator's graphics satisfy the renderer. If the app fails only there, a tester's phone with Android 7 or 8 decides.
- **If neither exists,** the owner chooses: accept the gap, or raise the minimum version, which needs a change of ADR-0001 and NFR-COMPAT-001. Advertising support for a version that nobody has started is not a third way.

### Pre-launch report

**Facts:** Google Play runs an uploaded app on some devices with **Android 9 or later**, usually within an hour, and reports crashes with traces and pictures. Its crawler cannot see controls drawn with OpenGL; a useful run would need a *game loop* built into the app. ([Google](https://support.google.com/googleplay/android-developer/answer/9842757?hl=en-GB))

**Decision:** it is read for every upload, and no game loop is built. It shows whether the app starts on several devices. A crash there stops the release; warnings about accessibility or missing controls are expected, because the interface is [drawn by the engine](../specification/unresolved-questions.md#answered-by-the-owner) (Q-008). It cannot replace DV-24.

## Validation

| Check | Method | Requirement |
| --- | --- | --- |
| No key or password in Git; same code everywhere; empty name in the presets | TC-CHK-15 | NFR-SEC-001 |
| Bundle: manifest, permissions, files, size | RV-01 to RV-04 | NFR-COMPAT-001, NFR-SEC-001, NFR-SIZE-001 |
| Bundle: signature, version, 16 KB | RV-19 | NFR-STAB-001 |
| Declarations equal the app | RV-20 | FR-PRIV-001 |
| The `store` build uses the live unit, and only that build | DV-23, RV-13 | FR-ADS-007 |
| Android 7 | DV-24 | NFR-COMPAT-001 |

## Evidence and assumptions

**Read on 2026-12-23** through a summarizing tool, as stored copies from 30 October to 22 December 2026: the Google, AdMob and Android pages linked above; exact limits and wording must be taken from the console on the day. Source files of Godot 4.7.2 were read directly.

**Tried on 2026-12-23**, outside the repository, with a throw-away key and OpenJDK, on a small archive that stood in for a bundle:

| Trial | Result |
| --- | --- |
| Both `keytool` commands | RSA 4096, valid until 2056; the exported certificate has the same SHA-256 |
| `jarsigner -verify` on a signed, an unsigned and a changed archive | Codes 0, **0** and 1 |
| `keytool -printcert -jarfile` | Shows the SHA-256 of the signer; for the unsigned one "Not a signed jar file" with code 0 |
| Help of `bundletool` 1.18.3 | The commands and options of part B exist |

`bundletool` 1.18.3 is pinned in `versions.env` with SHA-256 `a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29`. Whether it is the newest version was not determined.

**Not tried:** any bundle of Godot, any upload. **Not read:** the forms inside the Play Console, and the help pages on health and financial declarations. **Assumptions:** a bundle on the internal track can be reused on the other tracks; 20 testers are enough; a registered test device receives test ads from the live unit before AdMob's review.
