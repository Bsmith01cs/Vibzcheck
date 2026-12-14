# AI usage log

An AI coding assistant did the work below from written task prompts. Add the tool name, dates and review notes in whatever format the course requires.

| Phase | AI assistance | Verification | Student review |
|-------|---------------|--------------|----------------|
| 1.1 | Audited the local environment | Read-only file checks | |
| 1.2 | Cloned the empty repository, inspected Flutter templates | Git status | |
| 1.3 | Wrote the Android scaffold from SDK templates | Static inspection, no build | |
| 1.4 | Added Firebase configuration and deny-all rules | Static inspection, no build | |
| 1.5 | Selected dependency versions and Gradle plugins | Published metadata, no dependency resolution | |
| 2 | Wrote the app shell, screens and authentication | Static inspection, no build | |
| 3 | Wrote models, room and profile services, room UI, security rules and test cases | Static inspection, no build, no rule tests | |
| 4 | Wrote the track model, queue, storage and audio services, upload and playback UI, rules, index and test cases | Read published package source; static inspection, no build, no rule tests | |
| 5 | Wrote vote and chat models, services and UI, Cloud Functions, security rules and test cases | Read published npm metadata and Node runtime documentation; static inspection, no build, no rule or function tests | |
| 6 | Wrote the recommendation service, Vibe Pick tab, evaluation fixtures, unit tests and evaluation document | Static inspection, no build; tests not run | |
| 7 | Wrote messaging, Remote Config, Analytics and Crashlytics integration, extended the track function and rules, and wrote test cases | Read published package source; Node syntax check; no build, no tests | |
| 8.1 | Resolved dependencies, ran analysis and tests, built the release APK, recorded evaluation results | `flutter analyze` (3 deprecation notices), `flutter test` (9 passed), release build succeeded; no device testing | |
| 8.2 | Deployed Firestore rules and indexes, added the emulator demo setup, FCM guard and emulator checks | 17 emulator checks passed; demo debug APK built; not run on a device | |
| 8.3 | Checked APKs and devices, wrote the test report, updated README run instructions | APK inspection; no device connected, so no device testing; tests not rerun | |
