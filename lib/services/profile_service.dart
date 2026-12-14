import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/user_profile.dart';

class ProfileService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> _profile(String uid) =>
      _db.collection('users').doc(uid);

  Stream<UserProfile?> watch(String uid) => _profile(uid).snapshots().map(
    (snapshot) =>
        snapshot.exists ? UserProfile.fromSnapshot(snapshot) : null,
  );

  /// Creates the profile once. An existing profile is left untouched.
  Future<void> ensureProfile(User user) {
    final reference = _profile(user.uid);
    final photoUrl = user.photoURL ?? '';
    final profile = UserProfile(
      uid: user.uid,
      displayName: _limit(user.displayName ?? '', 100),
      email: _limit(user.email ?? '', 320),
      photoUrl: photoUrl.length <= 2048 ? photoUrl : '',
    );
    return _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(reference);
      if (!snapshot.exists) {
        transaction.set(reference, profile.toNewDocument());
      }
    });
  }

  static String _limit(String value, int length) =>
      value.length <= length ? value : value.substring(0, length);
}
