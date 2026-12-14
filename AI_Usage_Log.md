# AI usage log

## AI Assistance Disclosure

**Student:** Brian Smith
**Course:** CSC 4360 — Mobile App Development
**Project:** Vibzcheck
**AI tools used:** Claude Code (Claude Haiku 5.5 for phase 1.1, Claude Sonnet 5.5 from phase 1.2) and ChatGPT
**Project period:** November–December 2026

Claude Code assisted with source code implementation, debugging, Firebase configuration, automated testing and technical documentation. ChatGPT assisted with project planning, implementation prompts, requirements interpretation and presentation preparation.

My responsibilities included defining project requirements, directing implementation tasks, configuring Firebase services, reviewing development results, making scope and deployment decisions, and managing the GitHub repository and submission materials.

Test results and runtime observations are documented separately. Known defects, billing restrictions and unverified functionality are disclosed in the project documentation.

| Phase | Date (2026) | AI assistance | Verification (run by AI) | Student direction and decisions |
|---|---|---|---|---|
| 1.1 | Dec 9 | Audited the local environment | Read-only file checks | Required a read-only audit that separated verified from unverified findings |
| 1.2 | Dec 9 | Cloned the empty repository, inspected Flutter templates | Git status | Directed repository setup; barred global configuration changes, commits and pushes |
| 1.3 | Dec 9 | Wrote the Android scaffold from SDK templates | Static inspection, no build | Specified the scaffold configuration; barred invented generated metadata |
| 1.4 | Dec 9, Dec 12 | Added Firebase configuration and deny-all rules | Static inspection, no build | Barred fake Firebase values, deployment and billing changes; supplied `google-services.json` |
| 1.5 | Dec 12 | Selected dependency versions and Gradle plugins | Published metadata, no dependency resolution | Required unverified versions to be documented rather than guessed |
| 2 | Dec 12 | Wrote the app shell, screens and authentication | Static inspection, no build | Specified the screens and authentication; barred extra dependencies and untested sign-in claims |
| 3 | Dec 12 | Wrote models, room and profile services, room UI, security rules and test cases | Static inspection, no build, no rule tests | Specified room management and security; asked for commit status and push commands |
| 4 | Dec 12–13 | Wrote the track model, queue, storage and audio services, upload and playback UI, rules, index and test cases | Read published package source; static inspection, no build, no rule tests | Specified upload limits, licensed audio only and device-local playback; deferred voting and chat |
| 5 | Dec 13 | Wrote vote and chat models, services and UI, Cloud Functions, security rules and test cases | Read published npm metadata and Node runtime documentation; static inspection, no build, no rule or function tests | Specified one vote per member, server-managed totals, chat limits and two Firestore-triggered functions |
| 6 | Dec 13 | Wrote the recommendation service, Vibe Pick tab, evaluation fixtures, unit tests and evaluation document | Static inspection, no build; tests not run | Specified the formula, FIFO baseline and eight scenarios; required that data not be adjusted to improve results |
| 7 | Dec 13 | Wrote messaging, Remote Config, Analytics and Crashlytics integration, extended the track function and rules, and wrote test cases | Read published package source; Node syntax check; no build, no tests | Specified the four services and their privacy limits; held the build until instructed |
| 8.1 | Dec 13 | Resolved dependencies, ran analysis and tests, built the release APK, recorded evaluation results | `flutter analyze` (3 deprecation notices), `flutter test` (9 passed), release build succeeded; no device testing | Authorized dependency resolution, tests and the release build |
| 8.2 | Dec 13 | Deployed Firestore rules and indexes, added the emulator demo setup, FCM guard and emulator checks | 17 emulator checks passed; demo debug APK built; not run on a device | Configured authentication, SHA-1, Firestore, Analytics, Cloud Messaging and Remote Config in the Firebase console; kept the Spark plan; authorized deploying rules and indexes only |
| 8.3 | Dec 13 | Checked APKs and devices, wrote the test report, updated README run instructions | APK inspection; no device connected, so no device testing; tests not rerun | Directed submission preparation; committed and pushed the project |
| Release | Dec 13 | Updated the release description, uploaded the production APK, added download links | Asset size and public link checks; demo APK upload to GitHub failed | Approved the release edits; hosted the demo APK on Google Drive; committed the README links |
| 8.4 | Dec 13 | Ran the demo APK on an Android emulator, captured screenshots, diagnosed an upload defect; added two "Seeded tone" tracks straight into the Firestore emulator | Registration, room creation, session persistence, playback, voting with server totals, Vibe Pick and chat worked; upload failed; no physical device | Restarted the computer to free disk space and directed the emulator launch without rebuilding |
| 8.5 | Dec 13 | Updated documentation and the release description with emulator results | Documentation only; no code, build or test changes | Froze development with the upload defect unfixed and required it, the seeded tracks and the limitations to be disclosed |
| 8.6 | Dec 13 | Updated this log | Dates and requests taken from the session record and Git history | Required student decisions to be kept separate from AI work, with no unestablished testing claims |

## Reading this log

- Code, documentation and the listed checks were produced or run by Claude Code at the student's direction.
- The last column records the student's instructions, decisions and actions. It does not claim that the student personally ran tests or inspected the source code.
- Open defect: uploading a track fails in the demo APK. Development was frozen before a fix.
- The "Seeded tone" tracks used for emulator verification were not added through the app.
