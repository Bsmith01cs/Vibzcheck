import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/music_track.dart';

class QueueService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _tracks(String roomId) =>
      _db.collection('rooms').doc(roomId).collection('tracks');

  String newTrackId(String roomId) => _tracks(roomId).doc().id;

  /// Oldest first. Firestore breaks equal timestamps by document ID.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchQueue(String roomId) =>
      _tracks(roomId)
          .where('status', isEqualTo: MusicTrack.queued)
          .orderBy('timestamp')
          .snapshots(includeMetadataChanges: true);

  // A transaction needs the server, so nothing is queued while offline.
  Future<void> addTrack(String roomId, MusicTrack track) => _db
      .runTransaction((transaction) async {
        transaction.set(
          _tracks(roomId).doc(track.id),
          track.toNewDocument(),
        );
      })
      .timeout(const Duration(seconds: 15));

  Future<bool> trackExists(String roomId, String trackId) async {
    final snapshot = await _tracks(roomId)
        .doc(trackId)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return snapshot.exists;
  }
}
