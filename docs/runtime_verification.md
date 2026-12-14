# Runtime verification, 2026-12-13

Demo APK (`com.vibzcheck.app.demo`, debug) on an Android 37.1 arm64 emulator (`Medium_Phone`, 1536 MB), against the local Firebase emulators. No physical device was used.

`Pixel_7` booted but had 276 MB free internally, so the install failed with `not enough space`.

| Feature | Result | Evidence |
|---------|--------|----------|
| Startup | Pass | `screenshots/sign_in.png` |
| Email registration | Pass | |
| Room creation | Pass | |
| Session persistence: still signed in, with the room, after Android closed the app | Pass | |
| Audio upload from the app | **Fail** | see below |
| Playback | Pass | `screenshots/playback.png` |
| Upvote, with the total aggregated by the emulated `onVoteChanged` function | Pass | `screenshots/voting.png` |
| Vibe Pick recommendation | Pass | `screenshots/vibe_pick.png` |
| Chat send and display | Pass | `screenshots/chat.png` |

The two tracks titled "Seeded tone" were written straight into the Firestore emulator, pointing at audio the app had uploaded to the Storage emulator. They were not added by the app.

The live project is on the Spark plan, so Storage and Cloud Functions are not deployed there. The production APK was not tested.

Not tested: downvoting and vote changes in the app, seeking, Vibe Pick's play button, two devices, Google sign-in, notifications, the release APK.

## Upload failure

The file reaches Storage, then `_send` in `lib/features/tracks/add_track_screen.dart` throws before writing the track, leaving unused audio behind. `setState(() => _task = task)` returns the upload task, which is a `Future`, and Flutter rejects that in debug builds. Release builds skip the check, so the release APK is expected to be unaffected, but it cannot upload on the Spark plan and was not tested. The fix is to use a block body and rebuild. It was not applied: development is frozen, so the published demo APK has this defect.

## Other observation

The first file selection ended with the app closed: the emulator's Play Store updated Google Play services, and Android stopped dependent apps. It was not an app crash.

## Screenshots

**Sign in**

<img src="screenshots/sign_in.png" alt="Sign in" width="270">

**Playback (captured at 0:02)**

<img src="screenshots/playback.png" alt="Playback (captured at 0:02)" width="270">

**Voting: score 1 on the upvoted track**

<img src="screenshots/voting.png" alt="Voting: score 1 on the upvoted track" width="270">

**Vibe Pick**

<img src="screenshots/vibe_pick.png" alt="Vibe Pick" width="270">

**Chat**

<img src="screenshots/chat.png" alt="Chat" width="270">
