# Phase 5 verification cases

None of these have been run. Record the date and result for each when executed. Use a non-production project or the emulators (Auth, Firestore, Functions).

Accounts: `owner` and `member` in room `R`, each on a separate device; `outsider` in no room. `R` holds tracks `T` and `U`.

| # | Case | Steps | Expected | Result |
|---|------|-------|----------|--------|
| 1 | Upvote | `member` upvotes `T` | Arrow highlighted; score 1, upvotes 1 on both devices | |
| 2 | Downvote | `owner` downvotes `T` | Score 0, upvotes 1, downvotes 1 | |
| 3 | Change vote | `member` switches to downvote | One vote document; score -2 | |
| 4 | Remove vote | `member` taps the highlighted arrow | Document deleted; score -1 | |
| 5 | Double tap | Tap an arrow repeatedly on a slow network | Buttons disabled while pending; one document | |
| 6 | Duplicate ID | Write a vote for `T` under any other document ID | Denied | |
| 7 | Simultaneous | Both members vote on `T` at once; script many toggles | Totals match the vote documents once functions settle | |
| 8 | Redelivery | Invoke `onVoteChanged` twice with one event, and with an older event after a newer one | Totals unchanged and correct | |
| 9 | Deleted track | Delete `T` with admin access, then change a vote on it | `T` is not recreated | |
| 10 | Unauthorized vote | `outsider` votes; `member` writes or deletes `owner`'s vote; vote with value 2, a client timestamp or a missing track | All denied | |
| 11 | Vote privacy | `member` reads `owner`'s vote or lists all votes | Denied | |
| 12 | Forged totals | A client updates `voteScore`, `upvotes` or `downvotes` | Denied | |
| 13 | Valid chat | Send 1 and 500 characters, and text with surrounding spaces | Stored trimmed with a server timestamp | |
| 14 | Invalid chat | Send empty, spaces only, 501 characters; write another `senderId`, an extra field or a client timestamp; edit or delete a message | Rejected or denied | |
| 15 | Two clients | Exchange messages; add more than 50 | Both show the newest 50 in the same order with sender and time | |
| 16 | Repeated send | Tap send repeatedly on a slow network | One message | |
| 17 | Draft | Type, switch tabs, open and close the keyboard | Draft and focus behave normally; no overflow on a small screen | |
| 18 | Revocation | `owner` removes `member` while they are in the room, then `owner` sends a message and votes | `member` sees the access message, receives nothing further and cannot vote or send | |
| 19 | Alert | Upload a track | One `alerts/trackAdded_{trackId}` with `delivery: pending` | |
| 20 | Alert redelivery | Invoke `onTrackAdded` twice with one event | Still one alert, unchanged | |
| 21 | Alert access | Any client reads or writes `alerts` | Denied | |
| 22 | Network failure | Vote and send while offline | Error within about 15 s; draft kept; record whether anything arrives after reconnecting | |
| 23 | Recovery | Reconnect | Queue, votes and chat update without restarting | |
| 24 | Function failure | Stop the Functions emulator, vote, restart it | Vote saved; score corrects after a retry or the next vote | |
