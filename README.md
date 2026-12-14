# Vibzcheck

Android app built with Flutter and Firebase.

## Downloads (v1.0.0)

- [Production APK](https://github.com/Bsmith01cs/Vibzcheck/releases/download/v1.0.0/vibzcheck-1.0.0-production.apk) (57.6 MB, `com.vibzcheck.app`): uses the live Firebase project. Google sign-in does not work in this build.
- [Demo APK](https://drive.google.com/file/d/1CZ1IirqhmqjqP6Tq3eVZ_7wF72sq-KSF/view) (171.7 MB, `com.vibzcheck.app.demo`): hosted on Google Drive. Requires the Firebase Local Emulator Suite; see `docs/local_demo.md`.

**Known defect:** uploading a track fails in the demo APK (a debug build). See [runtime verification](docs/runtime_verification.md).

The demo APK was run on an Android emulator. The production APK has not been launched, and neither APK has run on a physical device.

## Screenshots

Demo APK on an Android emulator against local Firebase emulators. The "Seeded tone" tracks were added directly to the emulator, not through the app.

<img src="docs/screenshots/sign_in.png" alt="Sign in" width="180">
<img src="docs/screenshots/playback.png" alt="Playback" width="180">
<img src="docs/screenshots/voting.png" alt="Voting" width="180">
<img src="docs/screenshots/vibe_pick.png" alt="Vibe Pick" width="180">
<img src="docs/screenshots/chat.png" alt="Chat" width="180">

## Stack

- Flutter (Dart), Android only
- Kotlin, Java 17, Gradle 9.3.1, Android Gradle Plugin 9.1.0
- Firebase: Auth, Firestore, Storage, Cloud Messaging, Cloud Functions (Node.js 24), Remote Config, Analytics, Crashlytics

## Fresh clone

Requires the Flutter SDK (built against 3.47.5), JDK 17 and the Android SDK.

`android/local.properties`, `android/gradlew`, `android/gradlew.bat` and `gradle-wrapper.jar` are not committed. Flutter recreates them:

```bash
flutter pub get
flutter build apk --debug
```

`gradle-wrapper.properties` is committed and pins the Gradle version.

## Status

All features are implemented: authentication, rooms, the shared queue, audio upload and playback, voting, chat, two Cloud Functions, Vibe Pick, push notifications, Remote Config, Analytics and Crashlytics. As of 2026-12-13 the release APK builds, 9 recommendation tests and 17 Firebase emulator checks pass, and the demo APK has run on an Android emulator: registration, room creation, session persistence, playback, voting with server-side vote totals, Vibe Pick and chat worked. Uploading from the app failed. Nothing has been run on a physical device. The project is on the Spark plan: only the Firestore rules and indexes are deployed. See `docs/local_demo.md` for what works live and how to demonstrate the rest locally. `flutter analyze` reports three deprecation notices for the FCM token calls in `firebase_messaging` 17.1.0; they still work and match what the Cloud Function sends to.

Rooms are private: the 20-character room ID is the invitation code. Owners can turn invitations off, and remove and block members.

Uploads accept MP3, WAV and M4A up to 10 MiB. Only use audio you made or are licensed to share. Playback is not synchronized between devices.

Members have one vote per track and can see only their own. Totals are recalculated by `onVoteChanged`, so scores do not move until the functions are deployed. The queue stays in upload order. Chat shows the newest 50 messages. `onTrackAdded` records an alert and notifies the room's other members. Delivery is retried only if nothing was sent, for up to an hour; a function stopped mid-send leaves the alert as `sending` and is not resent.

Vibe Pick scores queued tracks from their votes and falls back to upload order when the totals cannot be trusted. Formula, scenarios and limits and measured results are in `docs/vibe_pick_evaluation.md`. A score of zero also appears when `onVoteChanged` is not deployed, and the app cannot tell the difference.

Remote Config flags: `vibe_pick_enabled` (default true) and `seasonal_theme_enabled` (default false). Setup and demonstration steps are in `docs/phase7_verification.md`.

## Running the app

### Live project (Spark plan)

    flutter pub get
    flutter build apk --release
    adb install -r build/app/outputs/flutter-apk/app-release.apk

Needs `android/app/google-services.json`. The release build is signed with the debug key and uploads the Crashlytics mapping file. Sign-in, rooms, chat, Remote Config, Analytics and Crashlytics are meant to use the live project; none has been tested in this build. Audio upload and playback, vote totals and track alerts are not available there, so tracks cannot be added.

### Local demo (no notifications or Google sign-in; in-app upload is broken)

Runs against Firebase emulators and installs as a separate app. Follow `docs/local_demo.md`.

## Deployment state

Deployed to `vibzcheck-8cacb`: `firestore.rules` and `firestore.indexes.json` only.

Not deployed: `functions/` and `storage.rules`, which need the Blaze plan. When deploying them later, run `npm install` in `functions/`, check the function region against the Firestore location, and accept the Firebase Rules Firestore Service Agent role for Storage.

Google sign-in needs the Google provider and the signing SHA-1 in the Firebase console, then a fresh `google-services.json` and a rebuild.

## Documentation

- `docs/test_report.md`: test results and what is unverified
- `docs/local_demo.md`: Spark limits and the local demo
- `docs/runtime_verification.md`: Android emulator results and screenshots
- `docs/vibe_pick_evaluation.md`: recommendation method and measured results
- `docs/phase3_verification.md`, `phase4`, `phase5`, `phase7`: manual test cases, not yet run
- `AI_Usage_Log.md`: AI assistance
