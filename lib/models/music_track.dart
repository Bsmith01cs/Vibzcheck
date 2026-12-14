import 'package:cloud_firestore/cloud_firestore.dart';

class MusicTrack {
  const MusicTrack({
    required this.id,
    required this.title,
    required this.mediaPath,
    required this.addedBy,
    required this.tags,
    this.status = queued,
    this.voteScore = 0,
    this.upvotes = 0,
    this.downvotes = 0,
    this.skipCount = 0,
    this.hasValidCounts = true,
    this.timestamp,
  });

  factory MusicTrack.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    String text(String key) {
      final value = data[key];
      return value is String ? value : '';
    }

    int number(String key) {
      final value = data[key];
      return value is num ? value.toInt() : 0;
    }

    bool count(String key) {
      final value = data[key];
      return value is int && value >= 0;
    }

    final title = text('title');
    final tags = data['tags'];
    final timestamp = data['timestamp'];
    return MusicTrack(
      id: snapshot.id,
      title: title.isEmpty ? 'Untitled track' : title,
      mediaPath: text('mediaPath'),
      addedBy: text('addedBy'),
      tags: tags is List ? tags.whereType<String>().toList() : const [],
      status: text('status'),
      voteScore: number('voteScore'),
      upvotes: number('upvotes'),
      downvotes: number('downvotes'),
      skipCount: number('skipCount'),
      hasValidCounts:
          count('upvotes') &&
          count('downvotes') &&
          count('skipCount') &&
          data['voteScore'] == number('upvotes') - number('downvotes'),
      timestamp: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  static const queued = 'queued';

  final String id;
  final String title;
  final String mediaPath;
  final String addedBy;
  final List<String> tags;
  final String status;
  final int voteScore;
  final int upvotes;
  final int downvotes;
  final int skipCount;

  /// False when a stored count is missing, malformed or inconsistent.
  final bool hasValidCounts;

  /// Null while the server timestamp is still pending.
  final DateTime? timestamp;

  static String pathFor(String roomId, String trackId) =>
      'rooms/$roomId/tracks/$trackId/audio';

  Map<String, dynamic> toNewDocument() => {
    'title': title,
    'mediaPath': mediaPath,
    'addedBy': addedBy,
    'timestamp': FieldValue.serverTimestamp(),
    'tags': tags,
    'status': status,
    'voteScore': voteScore,
    'upvotes': upvotes,
    'downvotes': downvotes,
    'skipCount': skipCount,
  };
}
