import 'package:flutter/material.dart';

import '../../models/music_track.dart';
import '../../services/analytics_service.dart';
import '../../services/audio_service.dart';
import '../../services/vibe_pick_service.dart';

class VibePickTab extends StatefulWidget {
  const VibePickTab({
    super.key,
    required this.audio,
    required this.tracks,
    required this.failed,
    required this.stale,
    required this.onRetry,
  });

  final AudioService audio;

  /// Null while the first result is loading.
  final List<MusicTrack>? tracks;
  final bool failed;
  final bool stale;
  final VoidCallback onRetry;

  @override
  State<VibePickTab> createState() => _VibePickTabState();
}

class _VibePickTabState extends State<VibePickTab> {
  // One view per visit to the tab, however often it rebuilds.
  bool _logged = false;

  @override
  Widget build(BuildContext context) {
    final VibePickTab(:audio, :tracks, :failed, :stale, :onRetry) = widget;
    if (failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load a recommendation.'),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
    }
    final queue = tracks;
    if (queue == null) return const Center(child: CircularProgressIndicator());
    final pick = const VibePickService().recommend(queue, stale: stale);
    if (pick == null) {
      return const Center(child: Text('Add a track to get a recommendation.'));
    }
    if (!_logged) {
      _logged = true;
      AnalyticsService.viewVibePick(fallback: pick.isFallback);
    }

    final theme = Theme.of(context);
    final track = pick.track;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(track.title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        if (pick.fallbackReason != null) ...[
          Text(
            'First in, first out: ${pick.fallbackReason}',
            style: TextStyle(color: theme.colorScheme.secondary),
          ),
          const SizedBox(height: 8),
        ],
        Text(pick.explanation),
        const SizedBox(height: 8),
        Text(
          track.hasValidCounts
              ? 'Upvotes ${track.upvotes} · Downvotes ${track.downvotes}'
              : 'Vote counts unavailable',
        ),
        if (pick.score != null) ...[
          Text('Score ${pick.score}', style: theme.textTheme.titleMedium),
          Text(
            '(2 × ${track.upvotes}) − (2 × ${track.downvotes}) '
            '+ ${pick.tagMatches} tag matches − ${track.skipCount} skips',
          ),
        ],
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: audio,
          builder: (context, _) => FilledButton.icon(
            onPressed: audio.loading ? null : () => audio.select(track),
            icon: const Icon(Icons.play_arrow),
            label: const Text('Play this track'),
          ),
        ),
      ],
    );
  }
}
