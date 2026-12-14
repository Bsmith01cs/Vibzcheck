# Test report

## Summary

| Suite | Result | Run on |
|-------|--------|--------|
| Flutter unit tests | 9 passed, 0 failed | 2026-12-13 |
| Firebase emulator checks | 17 passed, 0 failed | 2026-12-13 |
| `flutter analyze` | No errors or warnings; 3 deprecation notices | 2026-12-13 |
| Release and demo APK builds | Succeeded | 2026-12-13 |
| On-device testing | **Not performed** | |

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

## Not verified

- App startup, screens and navigation on any device
- Sign-in through the app, including Google sign-in
- Audio file picking, upload and playback in the app
- Live chat and queue updates between two devices
- Notifications, Remote Config, Analytics and Crashlytics
- Repeated, out-of-order or simultaneous function events
- Functions on Node 24 or in production
- The live project beyond deploying Firestore rules and indexes

The manual cases in the `phase3`, `phase4`, `phase5` and `phase7` verification files have not been run or marked. Some of their rule and function expectations are covered by the checks above.

## Screenshots

None. No device or Android emulator ran the app.

## Failures seen during development

| Failure | Resolution |
|---------|------------|
| First release build: TLS error uploading the Crashlytics mapping file | Retry succeeded |
| First demo builds: Gradle import error, then Crashlytics upload task without `google-services` | Fixed in `android/app/build.gradle.kts` |

## Build outputs

| APK | Application ID | Size | Notes |
|-----|----------------|------|-------|
| `build/app/outputs/flutter-apk/app-release.apk` | `com.vibzcheck.app` | 57,608,878 bytes | Live project; debug signing. Built before the current `google-services.json`, so Google sign-in will not work |
| `build/app/outputs/flutter-apk/app-debug.apk` | `com.vibzcheck.app.demo` | 171,692,818 bytes | Local emulator demo |

`build/app/outputs/vibzcheck-release-phase8.1.apk` is an identical copy of the release APK. The `build` folder is not committed.
