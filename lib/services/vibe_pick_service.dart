import 'dart:collection';

import '../models/music_track.dart';

class Recommendation {
  const Recommendation({
    required this.track,
    required this.explanation,
    this.score,
    this.tagMatches = 0,
    this.fallbackReason,
  });

  final MusicTrack track;

  /// Points, not a probability. Null when FIFO was used instead.
  final int? score;
  final int tagMatches;
  final String explanation;
  final String? fallbackReason;

  bool get isFallback => fallbackReason != null;
}

class VibePickService {
  const VibePickService();

  static const staleReason = 'Vote totals may be out of date while offline.';
  static const invalidReason =
      'Vote data is missing or inconsistent for at least one track.';

  /// The earliest eligible track, or null if there is none.
  MusicTrack? fifo(List<MusicTrack> tracks) => _eligible(tracks).firstOrNull;

  /// Returns null when no track is eligible.
  Recommendation? recommend(
    List<MusicTrack> tracks, {
    Set<String> preferredTags = const {},
    bool stale = false,
  }) {
    final queue = _eligible(tracks);
    if (queue.isEmpty) return null;

    // Ranking only some of the tracks would be unfair to the rest.
    final reason = stale
        ? staleReason
        : queue.any((track) => !track.hasValidCounts)
        ? invalidReason
        : null;
    if (reason != null) {
      return Recommendation(
        track: queue.first,
        explanation: 'This is the earliest track in the queue.',
        fallbackReason: reason,
      );
    }

    final preferred = preferredTags.map((tag) => tag.toLowerCase()).toSet();
    int matches(MusicTrack track) => track.tags
        .map((tag) => tag.toLowerCase())
        .toSet()
        .intersection(preferred)
        .length;
    int score(MusicTrack track) =>
        2 * track.upvotes -
        2 * track.downvotes +
        matches(track) -
        track.skipCount;

    // queue is in FIFO order, so only a strictly higher score replaces it.
    var best = queue.first;
    for (final track in queue.skip(1)) {
      if (score(track) > score(best)) best = track;
    }
    final top = score(best);
    final tied = queue.where((track) => score(track) == top).length;
    final noVotes = queue.every((t) => t.upvotes == 0 && t.downvotes == 0);

    return Recommendation(
      track: best,
      score: top,
      tagMatches: matches(best),
      explanation: queue.length == 1
          ? 'It is the only track in the queue.'
          : tied > 1
          ? '${noVotes ? 'There are no votes yet. ' : ''}'
                '$tied tracks share the top score, and this one was queued '
                'first.'
          : 'It has the highest score in the queue.',
    );
  }

  List<MusicTrack> _eligible(List<MusicTrack> tracks) =>
      tracks
          .where(
            (track) =>
                track.status == MusicTrack.queued &&
                track.id.isNotEmpty &&
                track.mediaPath.isNotEmpty,
          )
          .toList()
        ..sort(_queueOrder);

  // Oldest first, then track ID. A missing timestamp goes last.
  static int _queueOrder(MusicTrack a, MusicTrack b) {
    final first = a.timestamp;
    final second = b.timestamp;
    var order = 0;
    if (first != null && second != null) {
      order = first.compareTo(second);
    } else if (first != null || second != null) {
      order = first == null ? 1 : -1;
    }
    return order != 0 ? order : a.id.compareTo(b.id);
  }
}
