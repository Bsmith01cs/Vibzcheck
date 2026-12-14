import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/music_room.dart';

class RoomService {
  static const maxNameLength = 50;
  static const codeLength = 20;
  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  static final codePattern = RegExp('^[A-Za-z0-9]{$codeLength}\$');

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _random = Random.secure();

  DocumentReference<Map<String, dynamic>> _room(String roomId) =>
      _db.collection('rooms').doc(roomId);

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRooms(String uid) => _db
      .collection('rooms')
      .where('memberIds', arrayContains: uid)
      .snapshots(includeMetadataChanges: true);

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchRoom(String roomId) =>
      _room(roomId).snapshots(includeMetadataChanges: true);

  /// Asks the server, so a cached copy cannot grant access.
  Future<bool> isMember(String roomId, String uid) async {
    final snapshot = await _room(roomId)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    final members = snapshot.data()?['memberIds'];
    return members is List && members.contains(uid);
  }

  Future<String> createRoom(String name, String uid) async {
    final id = List.generate(
      codeLength,
      (_) => _alphabet[_random.nextInt(_alphabet.length)],
    ).join();
    final room = MusicRoom(
      id: id,
      name: name.trim(),
      ownerId: uid,
      memberIds: [uid],
      blockedIds: const [],
      invitesEnabled: true,
    );
    await _commit(
      (transaction) => transaction.set(_room(id), room.toNewDocument()),
    );
    return id;
  }

  // Joining writes without reading: non-members are not allowed to read a room.
  Future<void> joinRoom(String code, String uid) => _update(code, {
    'memberIds': FieldValue.arrayUnion([uid]),
  });

  Future<void> leaveRoom(String roomId, String uid) => _update(roomId, {
    'memberIds': FieldValue.arrayRemove([uid]),
  });

  /// Removes a member and blocks them from joining again.
  Future<void> removeMember(String roomId, String memberId) => _update(roomId, {
    'memberIds': FieldValue.arrayRemove([memberId]),
    'blockedIds': FieldValue.arrayUnion([memberId]),
  });

  Future<void> unblock(String roomId, String memberId) => _update(roomId, {
    'blockedIds': FieldValue.arrayRemove([memberId]),
  });

  Future<void> setInvitesEnabled(String roomId, bool enabled) =>
      _update(roomId, {'invitesEnabled': enabled});

  Future<void> _update(String roomId, Map<String, dynamic> changes) =>
      _commit((transaction) => transaction.update(_room(roomId), changes));

  // A transaction needs the server, so nothing is queued while offline.
  Future<void> _commit(void Function(Transaction) write) => _db
      .runTransaction((transaction) async => write(transaction))
      .timeout(const Duration(seconds: 15));

  static String errorMessage(Object error) {
    if (error is TimeoutException) {
      return 'Could not confirm the change. Check your connection.';
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' || 'not-found' => 'You are not allowed to do that.',
        'unavailable' ||
        'deadline-exceeded' => 'Check your connection and try again.',
        _ => 'Something went wrong. Try again.',
      };
    }
    return 'Something went wrong. Try again.';
  }
}
