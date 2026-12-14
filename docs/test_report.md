# Test report

## Summary

| Suite | Result | Run on |
|-------|--------|--------|
| Flutter unit tests | 9 passed, 0 failed | 2026-12-13 |
| Firebase emulator checks | 17 passed, 0 failed | 2026-12-13 |
| `flutter analyze` | No errors or warnings; 3 deprecation notices | 2026-12-13 |
| Release and demo APK builds | Succeeded | 2026-12-13 |
| Android emulator run of the demo APK | 7 areas passed, in-app upload failed | 2026-12-13 |
| Physical device testing | **Not performed** | |

The results are copied from the runs; nothing was rerun to write this report. The unit tests ran before the emulator demo setup was added, which did not change the code they test.

Environment: Flutter 3.47.5, Dart 3.13.4, JDK 17 for Android, JDK 25 and Node 22 for the emulators, macOS.

## Flutter unit tests

`flutter test --no-pub`, file `test/vibe_pick_test.dart`. These cover the recommendation service only.

| # | Test | Result |
|---|------|--------|
| 1 | applies the formula | Pass |
| 2 | ranks negative scores | Pass |
| 3 | breaks ties by queue order, then ID | Pass |
| 4 | treats zero votes as valid data | Pass |
| 5 | skips ineligible tracks | Pass |
| 6 | fallback: 6 missing vote information | Pass |
| 7 | fallback: 7 empty queue | Pass |
| 8 | fallback: 8 unreliable input | Pass |
| 9 | evaluation: top-1 agreement | Pass (reports the figures) |

Top-1 agreement over five scenarios: Vibe Pick **4/5**, FIFO **2/5**. Details are in `vibe_pick_evaluation.md`.

## Firebase emulator checks

`firebase emulators:exec --project demo-vibzcheck "node test/emulator/verify.mjs"`. They call the emulators directly and do not run the app.

| # | Check | Result |
|---|-------|--------|
| 1 | owner creates a room | Pass |
| 2 | outsider cannot read the room | Pass |
| 3 | member joins | Pass |
| 4 | user stores own token, not another's | Pass |
| 5 | member uploads audio | Pass |
| 6 | outsider upload and wrong type are denied | Pass |
| 7 | existing audio cannot be overwritten | Pass |
| 8 | member downloads identical bytes, outsider cannot | Pass |
| 9 | forged or outsider tracks are denied | Pass |
| 10 | member adds the track | Pass |
| 11 | onTrackAdded creates one alert and sends nothing | Pass |
| 12 | onVoteChanged counts two upvotes | Pass |
| 13 | changed vote is recounted | Pass |
| 14 | removed vote is recounted | Pass |
| 15 | unauthorized votes and totals are denied | Pass |
| 16 | chat accepts members and valid text only | Pass |
| 17 | removed member loses access | Pass |

## Runtime verification

Demo APK on an Android emulator. Details and screenshots are in `runtime_verification.md`.

| Area | Result |
|------|--------|
| Registration | Pass |
| Room creation | Pass |
| Session persistence after the app was closed | Pass |
| Audio playback | Pass |
| Voting and server-side vote totals | Pass |
| Vibe Pick | Pass |
| Chat | Pass |
| Upload from the app | **Fail** |

Playback, voting and Vibe Pick used two tracks added directly to the Firestore emulator.

## Not verified

Still unverified: the release APK, any physical device, Google sign-in, two-device updates, notifications, Remote Config, Analytics, Crashlytics, repeated or simultaneous function events, and functions on Node 24 or in production. The manual cases in the `phase3`, `phase4`, `phase5` and `phase7` files have not been marked.

## Failures seen during development

| Failure | Resolution |
|---------|------------|
| First release build: TLS error uploading the Crashlytics mapping file | Retry succeeded |
| Demo app upload: `setState` callback returned a `Future` (`add_track_screen.dart`) | **Not fixed**; development frozen |
| First demo builds: Gradle import error, then Crashlytics upload task without `google-services` | Fixed in `android/app/build.gradle.kts` |

## Build outputs

| APK | Application ID | Size | Notes |
|-----|----------------|------|-------|
| `build/app/outputs/flutter-apk/app-release.apk` | `com.vibzcheck.app` | 57,608,878 bytes | Live project; debug signing. Built before the current `google-services.json`, so Google sign-in will not work |
| `build/app/outputs/flutter-apk/app-debug.apk` | `com.vibzcheck.app.demo` | 171,692,818 bytes | Local emulator demo; in-app upload fails |

The production APK has not been launched or tested. The live project is on the Spark plan, so Storage and Cloud Functions are not deployed.

`build/app/outputs/vibzcheck-release-phase8.1.apk` is an identical copy of the release APK. The `build` folder is not committed.
