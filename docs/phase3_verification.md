# Phase 3 verification cases

None of these have been run. Record the date and result for each when executed.

## Setup

Use a non-production target: the local Firestore emulator, or the console Rules Playground for single requests. Accounts: `owner`, `member`, `outsider`. Room `R` is created by `owner`; `member` has joined it.

## Cases

| # | As | Action | Expected | Result |
|---|----|--------|----------|--------|
| 1 | outsider | Join with `R`'s code, invitations on | Added once, room opens | |
| 2 | outsider | Join with a well-formed code that does not exist | Denied, no document created | |
| 3 | outsider | Enter a code of the wrong length | Rejected by the dialog | |
| 4 | outsider | Join `R` with invitations off | Denied | |
| 5 | two outsiders | Join `R` at the same moment | Both added, no entry lost | |
| 6 | member | Join `R` again with the code | Succeeds, `memberIds` unchanged | |
| 7 | member | Write `memberIds` containing their ID twice | Denied | |
| 8 | outsider | `get` room `R` | Denied | |
| 9 | outsider | List `rooms` without the `memberIds` filter | Denied | |
| 10 | outsider | Read `users/{owner}` | Denied | |
| 11 | outsider | Write `memberIds` with their own ID plus another | Denied | |
| 12 | owner | Remove `member` while `member` has `R` open | `member` sees "no longer have access" | |
| 13 | member (removed) | Join `R` again | Denied | |
| 14 | owner | Unblock, then `member` joins | Succeeds | |
| 15 | member | Change `name`, `invitesEnabled` or `blockedIds` | Denied | |
| 16 | member | Remove another member | Denied | |
| 17 | owner | Add a user to `memberIds` | Denied | |
| 18 | owner | Change `ownerId`, `createdAt` or `currentTrackId` | Denied | |
| 19 | owner | Remove themself from `memberIds` | Denied | |
| 20 | member | Leave `R` | Succeeds, `R` leaves their list | |
| 21 | outsider | Create a room with another `ownerId`, an extra field, a 51-character name or a client timestamp | Denied | |
| 22 | member | Write under `alerts` | Denied | |
| 23 | any | Read or write a Storage path other than room track audio | Denied | |
| 24 | new user | Sign in twice | Profile created once, `createdAt` unchanged | |
| 25 | any | Create or join in airplane mode | Error shown; after reconnecting, nothing was applied late | |
| 26 | any | Open the app offline with no cached rooms | "Waiting for the server", not "no rooms" | |
| 27 | any | Reconnect with the room list open | List updates without restarting | |
