import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/track_vote.dart';

class VoteService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _votes(String roomId) =>
      _db.collection('rooms').doc(roomId).collection('votes');

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMyVotes(
    String roomId,
    String uid,
  ) => _votes(roomId)
      .where('userId', isEqualTo: uid)
      .snapshots(includeMetadataChanges: true);

  /// A null [value] removes the vote.
  // A transaction needs the server, so nothing is queued while offline.
  Future<void> setVote(
    String roomId,
    String trackId,
    String uid,
    int? value,
  ) => _db
      .runTransaction((transaction) async {
        final vote = _votes(roomId).doc(TrackVote.idFor(trackId, uid));
        if (value == null) {
          transaction.delete(vote);
        } else {
          transaction.set(
            vote,
            TrackVote(trackId: trackId, userId: uid, value: value).toDocument(),
          );
        }
      })
      .timeout(const Duration(seconds: 15));
}
