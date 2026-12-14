# Phase 4 verification cases

None of these have been run. Record the date and result for each when executed. Use a non-production project or the emulators, and only original or properly licensed audio.

Accounts: `owner` and `member` in room `R`, each on a separate device; `outsider` in no room.

| # | Case | Steps | Expected | Result |
|---|------|-------|----------|--------|
| 1 | Upload | `member` uploads a valid MP3, then WAV, then M4A | Progress shown, each appears once in the queue | |
| 2 | Queue sync | `owner` watches while `member` uploads | Track appears on both, same order and position | |
| 3 | Invalid type | Rename a text file to `.mp3` and upload | Rejected before upload | |
| 4 | Forged type | Upload `text/plain` to a track path directly | Denied by Storage rules | |
| 5 | Oversized | Choose a file over 10 MiB; also send one directly | Rejected by the app and by the rules | |
| 6 | Upload failure | Disable the network mid-upload | Error within about 30 s, no track document | |
| 7 | Cancel | Cancel mid-upload | No track document, no stored object | |
| 8 | Overwrite | Upload again to an existing path | Denied | |
| 9 | Delete protection | Uploader deletes media that has a track document | Denied | |
| 10 | Unauthorized read | `outsider` reads the audio path and queries the tracks | Denied | |
| 11 | Forged track | Create a track with `voteScore` 5, another `addedBy` or another `mediaPath` | Denied | |
| 12 | Playback | Select a track, pause, resume, seek, let it finish | Position follows; stops and returns to the start | |
| 13 | Quick switching | Tap several tracks quickly | Only the last one plays | |
| 14 | Missing audio | Create a track whose media was never uploaded, then play it | "The audio file is missing" | |
| 15 | Corrupt audio | Play a file with a valid header and damaged body | Readable error, app keeps working | |
| 16 | Revocation | `owner` removes `member` during playback | Audio stops, access message shown | |
| 17 | Leaving | Leave the room screen during playback and during a download | Audio stops and does not start later | |
| 18 | Persistence | Force-stop and relaunch | Same queue in the same order | |
| 19 | Account switch | Sign out during playback | Audio stops | |
