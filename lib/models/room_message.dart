import 'package:cloud_firestore/cloud_firestore.dart';

class RoomMessage {
  const RoomMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.createdAt,
  });

  factory RoomMessage.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final senderId = data['senderId'];
    final text = data['text'];
    final createdAt = data['createdAt'];
    return RoomMessage(
      id: snapshot.id,
      senderId: senderId is String ? senderId : '',
      text: text is String ? text : '',
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }

  static const maxLength = 500;

  final String id;
  final String senderId;
  final String text;

  /// Null while the server timestamp is still pending.
  final DateTime? createdAt;

  Map<String, dynamic> toNewDocument() => {
    'senderId': senderId,
    'text': text,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
