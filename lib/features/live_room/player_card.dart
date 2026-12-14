import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../../models/music_track.dart';
import '../../services/audio_service.dart';

class PlayerCard extends StatefulWidget {
  const PlayerCard({super.key, required this.audio, required this.tracks});

  final AudioService audio;
  final List<MusicTrack> tracks;

  @override
  State<PlayerCard> createState() => _PlayerCardState();
}

class _PlayerCardState extends State<PlayerCard> {
  double? _dragging;

  String _time(Duration value) {
    final seconds = (value.inSeconds % 60).toString().padLeft(2, '0');
    return '${value.inMinutes}:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final audio = widget.audio;
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: ListenableBuilder(
          listenable: audio,
          builder: (context, _) {
            final track = audio.track;
            final ready = track != null && !audio.loading && audio.error == null;
            final index = widget.tracks.indexWhere((t) => t.id == track?.id);
            return Column(
              children: [
                Text(
                  track?.title ?? 'Select a track from the queue.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (audio.error != null)
                  Text(
                    audio.error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                if (audio.loading) const LinearProgressIndicator(),
                _progress(ready),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Previous',
                      icon: const Icon(Icons.skip_previous),
                      onPressed: index > 0
                          ? () => audio.select(widget.tracks[index - 1])
                          : null,
                    ),
                    StreamBuilder<PlayerState>(
                      stream: audio.playerState,
                      builder: (context, snapshot) {
                        final playing = snapshot.data?.playing ?? false;
                        return IconButton(
                          tooltip: playing ? 'Pause' : 'Play',
                          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                          onPressed: ready
                              ? (playing ? audio.pause : audio.play)
                              : null,
                        );
                      },
                    ),
                    IconButton(
                      tooltip: 'Next',
                      icon: const Icon(Icons.skip_next),
                      onPressed:
                          index >= 0 && index < widget.tracks.length - 1
                          ? () => audio.select(widget.tracks[index + 1])
                          : null,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _progress(bool ready) {
    return StreamBuilder<Duration?>(
      stream: widget.audio.duration,
      builder: (context, durationSnapshot) {
        final total = ready ? durationSnapshot.data ?? Duration.zero : null;
        final length = total?.inMilliseconds.toDouble() ?? 0;
        return StreamBuilder<Duration>(
          stream: widget.audio.position,
          builder: (context, snapshot) {
            final current = ready ? snapshot.data ?? Duration.zero : null;
            final value = (_dragging ?? current?.inMilliseconds.toDouble() ?? 0)
                .clamp(0.0, length);
            return Column(
              children: [
                Slider(
                  max: length > 0 ? length : 1,
                  value: value,
                  onChanged: length > 0
                      ? (v) => setState(() => _dragging = v)
                      : null,
                  onChangeEnd: (v) async {
                    await widget.audio.seek(Duration(milliseconds: v.round()));
                    if (mounted) setState(() => _dragging = null);
                  },
                ),
                Text(
                  '${_time(Duration(milliseconds: value.round()))} / '
                  '${_time(total ?? Duration.zero)}',
                ),
              ],
            );
          },
        );
      },
    );
  }
}
