import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'crashlytics_service.dart';
import 'room_service.dart';

typedef NotificationPreferences = ({bool newTracks, bool announcements});

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  /// Public announcements only: anyone can subscribe to a topic.
  static const announcementsTopic = 'announcements';
  static const _timeout = Duration(seconds: 5);

  /// A room a notification asked to open. Membership is not yet checked.
  final pendingRoom = ValueNotifier<String?>(null);

  String? _uid;
  String? _token;
  StreamSubscription<String>? _refresh;

  static String? roomIdFrom(RemoteMessage message) {
    final roomId = message.data['roomId'];
    return roomId is String && RoomService.codePattern.hasMatch(roomId)
        ? roomId
        : null;
  }

  Stream<RemoteMessage> get foregroundMessages => FirebaseMessaging.onMessage;

  /// Call once at startup.
  Future<void> listenForTaps() async {
    void open(RemoteMessage message) =>
        pendingRoom.value = roomIdFrom(message) ?? pendingRoom.value;
    try {
      FirebaseMessaging.onMessageOpenedApp.listen(open);
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) open(initial);
    } catch (error, stack) {
      CrashlyticsService.record('notification taps', error, stack);
    }
  }

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _settings(String uid) =>
      _user(uid).collection('settings').doc('notifications');

  Future<void> start(String uid) async {
    _uid = uid;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      if (_uid != uid) return;
      await _refresh?.cancel();
      _refresh = messaging.onTokenRefresh.listen(
        (token) => _saveToken(uid, token).catchError(
          (Object error) =>
              CrashlyticsService.record('token refresh', error),
        ),
      );
      final token = await messaging.getToken();
      if (token != null) await _saveToken(uid, token);
      if ((await preferences(uid)).announcements && _uid == uid) {
        await messaging.subscribeToTopic(announcementsTopic);
      }
    } catch (error, stack) {
      CrashlyticsService.record('notification setup', error, stack);
    }
  }

  Future<void> _saveToken(String uid, String token) async {
    if (_uid != uid) return;
    final tokens = _user(uid).collection('tokens');
    final old = _token;
    _token = token;
    await tokens
        .doc(token)
        .set({
          'platform': 'android',
          'updatedAt': FieldValue.serverTimestamp(),
        })
        .timeout(_timeout);
    if (old != null && old != token) {
      await tokens.doc(old).delete().timeout(_timeout);
    }
  }

  Future<NotificationPreferences> preferences(String uid) async {
    final data = (await _settings(uid).get().timeout(_timeout)).data();
    return (
      newTracks: data?['newTracks'] != false,
      announcements: data?['announcements'] == true,
    );
  }

  Future<void> savePreferences(
    String uid,
    NotificationPreferences preferences,
  ) async {
    await _settings(uid)
        .set({
          'newTracks': preferences.newTracks,
          'announcements': preferences.announcements,
        })
        .timeout(_timeout);
    final messaging = FirebaseMessaging.instance;
    await (preferences.announcements
            ? messaging.subscribeToTopic(announcementsTopic)
            : messaging.unsubscribeFromTopic(announcementsTopic))
        .timeout(_timeout);
  }

  /// Detaches this device from the user. Call while still signed in.
  /// With [only], does nothing if another user has since started.
  Future<void> stop({String? only}) async {
    final uid = _uid;
    if (uid == null || (only != null && only != uid)) return;
    _uid = null;
    pendingRoom.value = null;
    await _refresh?.cancel();
    _refresh = null;
    final token = _token;
    _token = null;
    Future<void> attempt(Future<void> Function() step) async {
      try {
        await step().timeout(_timeout);
      } catch (error, stack) {
        CrashlyticsService.record('notification cleanup', error, stack);
      }
    }

    if (token != null) {
      await attempt(() => _user(uid).collection('tokens').doc(token).delete());
    }
    // Invalidates the token and its topic subscriptions.
    await attempt(() => FirebaseMessaging.instance.deleteToken());
  }
}
