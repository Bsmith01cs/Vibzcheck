import 'package:flutter_test/flutter_test.dart';
import 'package:vibzcheck/services/vibe_pick_service.dart';

import 'fixtures/vibe_pick_scenarios.dart';

void main() {
  const service = VibePickService();

  test('applies the formula', () {
    final pick = service.recommend(
      [
        track('a', 1, up: 3, down: 1, skips: 2, tags: ['Lofi', 'chill']),
      ],
      preferredTags: {'lofi'},
    )!;
    expect(pick.score, 3);
    expect(pick.tagMatches, 1);
    expect(pick.isFallback, isFalse);
  });

  test('ranks negative scores', () {
    final pick = service.recommend([
      track('a', 1, down: 3),
      track('b', 2, down: 1),
    ])!;
    expect(pick.track.id, 'b');
    expect(pick.score, -2);
  });

  test('breaks ties by queue order, then ID', () {
    expect(
      service.recommend([track('b', 2), track('a', 1)])!.track.id,
      'a',
    );
    expect(
      service.recommend([track('b', 1), track('a', 1)])!.track.id,
      'a',
    );
  });

  test('treats zero votes as valid data', () {
    final pick = service.recommend([track('a', 1), track('b', 2)])!;
    expect(pick.isFallback, isFalse);
    expect(pick.score, 0);
  });

  test('skips ineligible tracks', () {
    final tracks = [
      track('a', 1, up: 9, status: 'played'),
      track('b', 2),
    ];
    expect(service.recommend(tracks)!.track.id, 'b');
    expect(service.fifo(tracks)!.id, 'b');
    expect(
      service.recommend([track('a', 1, status: 'played')]),
      isNull,
    );
  });

  for (final scenario in fallbacks) {
    test('fallback: ${scenario.name}', () {
      final pick = service.recommend(
        scenario.tracks,
        preferredTags: scenario.preferredTags,
        stale: scenario.stale,
      );
      expect(pick?.track.id, scenario.expected);
      if (pick != null) {
        expect(pick.isFallback, isTrue);
        expect(pick.score, isNull);
      }
    });
  }

  // Reports agreement without requiring a particular score.
  test('evaluation: top-1 agreement', () {
    var vibe = 0;
    var fifo = 0;
    for (final scenario in scorable) {
      final picked = service
          .recommend(scenario.tracks, preferredTags: scenario.preferredTags)!
          .track
          .id;
      final first = service.fifo(scenario.tracks)!.id;
      if (picked == scenario.expected) vibe++;
      if (first == scenario.expected) fifo++;
      // ignore: avoid_print
      print(
        '${scenario.name}: expected ${scenario.expected}, '
        'Vibe Pick $picked, FIFO $first',
      );
    }
    // ignore: avoid_print
    print(
      'Top-1 agreement: Vibe Pick $vibe/${scorable.length}, '
      'FIFO $fifo/${scorable.length}',
    );
  });
}
