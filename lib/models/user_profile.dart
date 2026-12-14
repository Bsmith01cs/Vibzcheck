import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.photoUrl,
    this.createdAt,
  });

  factory UserProfile.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    String text(String key) {
      final value = data[key];
      return value is String ? value : '';
    }

    final createdAt = data['createdAt'];
    return UserProfile(
      uid: snapshot.id,
      displayName: text('displayName'),
      email: text('email'),
      photoUrl: text('photoUrl'),
      createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    );
  }

  final String uid;
  final String displayName;
  final String email;
  final String photoUrl;

  /// Null while the server timestamp is still pending.
  final DateTime? createdAt;

  Map<String, dynamic> toNewDocument() => {
    'displayName': displayName,
    'email': email,
    'photoUrl': photoUrl,
    'createdAt': FieldValue.serverTimestamp(),
  };
}
