import 'package:cloud_firestore/cloud_firestore.dart';

class MusicRoom {
  const MusicRoom({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.blockedIds,
    required this.invitesEnabled,
    this.createdAt,
    this.currentTrackId,
  });

  factory MusicRoom.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    List<String> ids(String key) {
      final value = data[key];
      return value is List ? value.whereType<String>().toList() : const [];
    }

    final name = data['name'];
    final ownerId = data['ownerId'];
    final createdAt = data['createdAt'];
    final currentTrackId = data['currentTrackId'];
    return MusicRoom(
      id: snapshot.id,
      name: name is String && name.isNotEmpty ? name : 'Untitled room',
      ownerId: ownerId is String ? ownerId : '',
      memberIds: ids('memberIds'),
      blockedIds: ids('blockedIds'),
      invitesEnabled: data['invitesEnabled'] == true,
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
      currentTrackId: currentTrackId is String ? currentTrackId : null,
    );
  }

  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final List<String> blockedIds;
  final bool invitesEnabled;

  /// Null while the server timestamp is still pending.
  final DateTime? createdAt;
  final String? currentTrackId;

  Map<String, dynamic> toNewDocument() => {
    'name': name,
    'ownerId': ownerId,
    'memberIds': memberIds,
    'blockedIds': blockedIds,
    'createdAt': FieldValue.serverTimestamp(),
    'invitesEnabled': invitesEnabled,
    'currentTrackId': currentTrackId,
  };
}
