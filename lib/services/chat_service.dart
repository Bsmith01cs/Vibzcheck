import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/room_message.dart';

class ChatService {
  static const pageSize = 50;

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _messages(String roomId) =>
      _db.collection('rooms').doc(roomId).collection('messages');

  /// Newest first.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMessages(String roomId) =>
      _messages(roomId)
          .orderBy('createdAt', descending: true)
          .limit(pageSize)
          .snapshots(includeMetadataChanges: true);

  // A transaction needs the server, so nothing is queued while offline.
  Future<void> send(String roomId, String uid, String text) {
    final message = _messages(roomId).doc();
    return _db
        .runTransaction((transaction) async {
          transaction.set(
            message,
            RoomMessage(
              id: message.id,
              senderId: uid,
              text: text.trim(),
            ).toNewDocument(),
          );
        })
        .timeout(const Duration(seconds: 15));
  }
}
