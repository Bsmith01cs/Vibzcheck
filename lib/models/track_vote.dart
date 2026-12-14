import 'package:cloud_firestore/cloud_firestore.dart';

class TrackVote {
  const TrackVote({
    required this.trackId,
    required this.userId,
    required this.value,
  });

  factory TrackVote.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final trackId = data['trackId'];
    final userId = data['userId'];
    final value = data['value'];
    return TrackVote(
      trackId: trackId is String ? trackId : '',
      userId: userId is String ? userId : '',
      value: value == up || value == down ? value as int : 0,
    );
  }

  static const up = 1;
  static const down = -1;

  final String trackId;
  final String userId;
  final int value;

  static String idFor(String trackId, String userId) => '${trackId}_$userId';

  Map<String, dynamic> toDocument() => {
    'trackId': trackId,
    'userId': userId,
    'value': value,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}
