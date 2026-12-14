import 'package:vibzcheck/models/music_track.dart';

/// Queued in order of [position].
MusicTrack track(
  String id,
  int position, {
  int up = 0,
  int down = 0,
  int skips = 0,
  List<String> tags = const [],
  bool valid = true,
  String status = MusicTrack.queued,
}) => MusicTrack(
  id: id,
  title: id,
  mediaPath: 'rooms/r/tracks/$id/audio',
  addedBy: 'member',
  tags: tags,
  status: status,
  upvotes: up,
  downvotes: down,
  voteScore: up - down,
  skipCount: skips,
  hasValidCounts: valid,
  timestamp: DateTime.utc(2026, 1, 1, 0, position),
);

class Scenario {
  const Scenario(
    this.name,
    this.tracks, {
    required this.expected,
    this.preferredTags = const {},
    this.stale = false,
  });

  final String name;
  final List<MusicTrack> tracks;

  /// The track the group would want next, judged from the description and not
  /// from the formula. Null when nothing can be recommended.
  final String? expected;
  final Set<String> preferredTags;
  final bool stale;
}

/// Cases with a real preference to agree with.
final scorable = [
  Scenario('1 clear majority', [
    track('a', 1, up: 1),
    track('b', 2, up: 5),
  ], expected: 'b'),
  // Six of fifteen voters object to b and nobody objects to a.
  Scenario('2 strong negative feedback', [
    track('a', 1, up: 2),
    track('b', 2, up: 9, down: 6),
  ], expected: 'a'),
  Scenario(
    '3 matching preference tags',
    [
      track('a', 1, up: 2, tags: ['rock']),
      track('b', 2, up: 2, tags: ['lofi']),
    ],
    preferredTags: {'lofi'},
    expected: 'b',
  ),
  // a keeps being skipped despite its votes.
  Scenario('4 skip penalty', [
    track('a', 1, up: 3, skips: 4),
    track('b', 2, up: 2),
  ], expected: 'b'),
  // Equal support, so the track that has waited longer goes first.
  Scenario('5 equal scores', [
    track('b', 2, up: 2),
    track('a', 1, up: 2),
  ], expected: 'a'),
];

/// Cases that check fallback behavior. They are not part of the metric.
final fallbacks = [
  Scenario('6 missing vote information', [
    track('a', 1, valid: false),
    track('b', 2, up: 4),
  ], expected: 'a'),
  const Scenario('7 empty queue', [], expected: null),
  Scenario('8 unreliable input', [
    track('a', 1),
    track('b', 2, up: 4),
  ], stale: true, expected: 'a'),
];
