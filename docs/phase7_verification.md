# Phase 7 verification cases

None of these have been run. Record the date and result for each when executed.

Needs deployed rules and functions, and devices or emulators with Google Play services. Accounts: `owner` and `member` in room `R`; `outsider` in no room.

## Cases

| # | Case | Steps | Expected | Result |
|---|------|-------|----------|--------|
| 1 | Permission allowed | Sign in on Android 13+ and allow | `users/{uid}/tokens` holds one token | |
| 2 | Permission denied | Deny the prompt, use the app | App works; no notification shown | |
| 3 | Token refresh | Clear app data and sign in again, or call `deleteToken` then restart | New token stored; dead token removed on the next send | |
| 4 | Delivery | `owner` backgrounds the app; `member` uploads | `owner` gets one notification; `member` gets none; alert shows `delivery: sent` | |
| 5 | Redelivery | Invoke `onTrackAdded` twice with one event | One alert, no second send | |
| 6 | Preference off | `owner` turns off new tracks; `member` uploads | No notification for `owner` | |
| 7 | Topic | Turn on announcements; send a test message to topic `announcements` | Received; not received after turning off | |
| 8 | Foreground | `owner` has the app open; `member` uploads | In-app message with Open | |
| 9 | Tap, background | Tap the notification | Opens room `R` | |
| 10 | Tap, terminated | Force-close from recents, then tap | Opens room `R` after sign-in is restored | |
| 11 | Tap, signed out | Sign in as `outsider` on the device and open an older `R` notification | "Could not open that room." | |
| 12 | Removed member | Remove `member`, then upload; open an older notification as `member` | Nothing new arrives; old one does not open `R` | |
| 13 | Sign out | Sign out, then upload as another member | Token document gone; nothing arrives | |
| 14 | Token privacy | `outsider` reads or writes `owner`'s tokens or settings | Denied | |
| 15 | Live toggle | See below | Change appears without reinstalling | |
| 16 | Config failure | Fresh install, offline, with saved sign-in | Vibe Pick on, purple theme, no crash | |
| 17 | Analytics | Perform each action once with DebugView open | Each event appears once, with no personal data | |
| 18 | Funnel | Join, add, vote, view Vibe Pick on a second account | Funnel shows each step | |
| 19 | Analytics offline | Repeat actions offline | App behaves normally | |
| 20 | Crash | See below | Crash listed with a readable stack trace | |
| 21 | Nonfatal | Play a corrupt file | Nonfatal `decode audio` or `load audio`, with no IDs or paths | |

## Remote Config live toggle

1. In the console, open Remote Config and add boolean parameters `vibe_pick_enabled` (`true`) and `seasonal_theme_enabled` (`false`). Publish.
2. Open a room's Vibe Pick tab.
3. Set `vibe_pick_enabled` to `false` and publish. The tab should show "Vibe Pick is turned off."
4. Set `seasonal_theme_enabled` to `true` and publish. The accent color should turn amber.
5. Restore both values.

Real-time updates need the Firebase Remote Config Realtime API enabled. Without it, restart the app; release builds then fetch at most hourly.

## Analytics funnel

Enable DebugView, which needs `adb`:

    adb shell setprop debug.firebase.analytics.app com.vibzcheck.app

In Analytics, Explore, create a funnel exploration with the steps `join_room`, `add_track`, `vote_track`, `view_vibe_pick`. Room creators skip `join_room`, so test the funnel with a joining account. Events can take a day to reach reports.

## Controlled crash

1. Build with `--dart-define=ENABLE_CRASH_TEST=true`. Do not pass `--obfuscate`.
2. Run without a debugger, open Account and tap "Developer only: force a test crash".
3. Reopen the app so the report uploads.
4. Check Crashlytics in the console within a few minutes.

Builds without the define do not show the button.
