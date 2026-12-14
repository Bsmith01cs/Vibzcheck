# Vibe Pick evaluation

## Problem

A room's queue plays in upload order, which ignores what members think of the tracks. Vibe Pick suggests which queued track to play next and explains why. It never changes playback by itself.

## Inputs and outputs

Inputs, from the queue the app already listens to:

- eligible tracks: status `queued` with an ID and a media path
- `upvotes`, `downvotes` and `voteScore`, maintained by the `onVoteChanged` function
- `skipCount`, and track tags matched against preference tags
- upload time and track ID, for ordering

Outputs: the recommended track, its score, an explanation and, when FIFO was used, the reason.

## Formula

    score = (2 * upvotes) - (2 * downvotes) + tagMatches - skipPenalty

`tagMatches` counts a track's distinct tags that are also preference tags, ignoring case. `skipPenalty` is `skipCount`. The highest score wins; ties go to the earlier upload, then the lower track ID. A score is a count of points, not a probability or confidence.

In the app `tagMatches` and `skipPenalty` are always 0: nothing collects preference tags or records skips. Scenarios 3 and 4 exercise those terms with fixture data only.

## FIFO baseline

Recommend the earliest eligible track.

## Fallback

| Condition | Result |
|-----------|--------|
| No eligible track | No recommendation |
| Queue served from the offline cache | FIFO |
| Any eligible track with missing, negative, non-integer or inconsistent counts | FIFO |
| Queue listener failed | Error state with retry |

Zero votes is valid data, not a fallback: all scores tie and the earliest track wins.

## Scenarios

Fixtures are in `test/fixtures/vibe_pick_scenarios.dart`. Tracks are listed in queue order as up/down votes. Expected outcomes state what the group would want, judged from the description rather than computed. The same author wrote the formula and the scenarios, so this is not an independent study.

| # | Scenario | Tracks | Expected | Vibe Pick | FIFO |
|---|----------|--------|----------|-----------|------|
| 1 | Clear majority | a 1/0, b 5/0 | b | b | a |
| 2 | Strong negative feedback | a 2/0, b 9/6 | a | b (disagrees) | a |
| 3 | Matching tags (prefer `lofi`) | a 2/0 `rock`, b 2/0 `lofi` | b | b | a |
| 4 | Skip penalty | a 3/0 with 4 skips, b 2/0 | b | b | a |
| 5 | Equal scores | a 2/0, b 2/0 | a | a | a |

Fallback scenarios, evaluated separately:

| # | Scenario | Input | Expected | Result |
|---|----------|-------|----------|--------|
| 6 | Missing information | a has no counts, b 4/0 | a, FIFO fallback | pass |
| 7 | Empty queue | none | no recommendation | pass |
| 8 | Unreliable input | cached queue: a 0/0, b 4/0 | a, FIFO fallback | pass |

## Metric

    Top-1 agreement = correct recommendations / scorable scenarios

Scenarios 1–5 are scorable, for both Vibe Pick and FIFO. Five hand-made cases show behavior; they do not measure accuracy on real users.

Measured 2026-12-13 with `flutter test` (Flutter 3.47.5): Vibe Pick agreement **4/5**, FIFO agreement **2/5**. All unit tests and the three fallback scenarios passed.

## Failure case

Scenario 2 is built to expose a weakness. The formula uses the net vote difference, so a divisive track with many votes can outrank one that fewer people like and nobody dislikes. The expected outcome follows the group's objection, and Vibe Pick did disagree: it chose b, the track six voters objected to. The data has not been adjusted to hide it.

## Privacy

Only track metadata and aggregate counts are used. Chat messages, other members' individual votes and profiles are not read. Nothing is sent to an external AI service.

## Known limitations

- Votes from former members stay in the totals.
- Totals lag until `onVoteChanged` runs. If it is not deployed, new tracks stay at zero and look like unvoted tracks; the app cannot tell the difference.
- The offline check relies on Firestore's cache flag.
- Playing a track does not remove it from the queue, so the same track can stay recommended.
- Large rooms can outvote small groups; turnout is not considered.

## Reproducing

From the project directory:

    flutter pub get
    flutter test test/vibe_pick_test.dart

The evaluation test prints each scenario's picks and both agreement figures. Copy them into the tables above with the date. Fallback scenarios pass or fail as individual tests.
