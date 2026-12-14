# Spark plan deployment and local demo

The live project is on the free Spark plan. Cloud Functions, and Cloud Storage for new buckets, need Blaze, so neither is deployed. The demo runs them in the local emulators instead.

## Live and emulated

| Feature | Live `vibzcheck-8cacb` | Local demo `demo-vibzcheck` |
|---------|------------------------|-----------------------------|
| Email sign-in | Live | Emulated |
| Google sign-in | Configured, untested | Not available |
| Firestore and rules | Deployed 2026-12-13 | Emulated |
| Audio upload and playback | Not available | Emulated storage |
| Vote totals and track alerts | Not available | Emulated functions |
| Push notifications | Console test messages only, untested | Never sent |
| Remote Config, Analytics, Crashlytics | Configured, untested | Defaults only, nothing reported |

Without Storage the live app cannot add tracks, so queue voting and Vibe Pick can only be shown in the demo.

## Running the demo

Needs Java 21 or later for the emulators, Java 17 for the Android build, `npm install` in `functions/` (done once) and an Android phone with USB debugging.

1. Start the emulators and leave them running:

       JAVA_HOME=/opt/homebrew/opt/openjdk@25 firebase emulators:start --project demo-vibzcheck

2. Build the demo app. Skip this if `build/app/outputs/flutter-apk/app-debug.apk` is already the demo build:

       JAVA_HOME=/opt/homebrew/opt/openjdk@17 flutter build apk --debug --dart-define=USE_EMULATORS=true

3. Forward the emulator ports over USB, then install:

       ADB=$HOME/Library/Android/sdk/platform-tools/adb
       for port in 9099 8080 9199; do $ADB reverse tcp:$port tcp:$port; done
       $ADB install -r build/app/outputs/flutter-apk/app-debug.apk

4. Register an account with any email (the emulator checks use `owner@example.com` and `demo-password`, which also work as a sample here), create a room, add a track, vote and open Vibe Pick.

The demo installs as `com.vibzcheck.app.demo`, beside the normal app. Emulator data is lost when the emulators stop. For two phones, repeat step 3 with `adb -s <serial>`.

The function alert is visible only in the emulator data, with `delivery: emulated`. The emulator UI is turned off in `firebase.json`; set `emulators.ui.enabled` to `true` to browse it (this downloads nothing if already cached).

## Safety

- The demo project ID cannot reach live Firebase services.
- The function skips Cloud Messaging under the emulator or any `demo-` project.
- Release builds refuse the emulator define.
- The normal build still reads `android/app/google-services.json`.

## Results, 2026-12-13

    firebase emulators:exec --project demo-vibzcheck "node test/emulator/verify.mjs"

17 of 17 checks passed: room rules and joining, token privacy, audio upload, type and overwrite rejection, identical download, forged tracks, the track alert, vote totals after adding, changing and removing votes, unauthorized votes, chat validation and member removal. The functions ran on Node 22, the local version, not the Node 24 named for deployment.

The demo debug APK was later run on an Android emulator; see `runtime_verification.md`. Uploading from the app fails in that build.
