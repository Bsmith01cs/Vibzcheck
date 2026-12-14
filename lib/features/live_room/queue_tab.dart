import 'package:flutter/material.dart';

import '../../core/user_label.dart';
import '../../models/music_track.dart';
import '../../models/track_vote.dart';
import '../../services/audio_service.dart';

class QueueTab extends StatelessWidget {
  const QueueTab({
    super.key,
    required this.audio,
    required this.uid,
    required this.tracks,
    required this.failed,
    required this.onRetry,
    required this.votes,
    required this.votesFailed,
    required this.pendingVotes,
    required this.onVote,
  });

  final AudioService audio;
  final String uid;

  /// Null while the first result is loading.
  final List<MusicTrack>? tracks;
  final bool failed;
  final VoidCallback onRetry;

  /// This user's votes by track ID. Null until loaded.
  final Map<String, int>? votes;
  final bool votesFailed;
  final Set<String> pendingVotes;

  /// A null value removes the vote.
  final void Function(String trackId, int? value) onVote;

  Widget _voteButtons(BuildContext context, MusicTrack track) {
    final mine = votes?[track.id];
    final enabled = votes != null && !pendingVotes.contains(track.id);
    final accent = Theme.of(context).colorScheme.primary;
    Widget button(int value, IconData icon, String label) => IconButton(
      tooltip: mine == value ? 'Remove $label' : label,
      icon: Icon(icon),
      color: mine == value ? accent : null,
      isSelected: mine == value,
      onPressed: enabled
          ? () => onVote(track.id, mine == value ? null : value)
          : null,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(TrackVote.up, Icons.arrow_upward, 'upvote'),
        Text('${track.voteScore}'),
        button(TrackVote.down, Icons.arrow_downward, 'downvote'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load the queue.'),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      );
    }
    final queue = tracks;
    if (queue == null) return const Center(child: CircularProgressIndicator());
    if (queue.isEmpty) {
      return const Center(child: Text('The queue is empty.'));
    }
    final list = ListenableBuilder(
      listenable: audio,
      builder: (context, _) => ListView.builder(
        itemCount: queue.length,
        itemBuilder: (context, index) {
          final track = queue[index];
          return ListTile(
            selected: track.id == audio.track?.id,
            leading: Text('${index + 1}'),
            title: Text(track.title),
            subtitle: Text(
              [
                'Added by ${userLabel(track.addedBy, uid)}',
                if (track.tags.isNotEmpty) track.tags.join(', '),
              ].join(' · '),
            ),
            trailing: _voteButtons(context, track),
            onTap: () => audio.select(track),
          );
        },
      ),
    );
    if (!votesFailed) return list;
    return Column(
      children: [
        TextButton(
          onPressed: onRetry,
          child: const Text('Could not load your votes. Retry'),
        ),
        Expanded(child: list),
      ],
    );
  }
}
