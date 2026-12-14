import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';

// Parameters must never carry names, emails, room codes or message text.
abstract final class AnalyticsService {
  static void login(String method) => _send(
    () => FirebaseAnalytics.instance.logLogin(loginMethod: method),
  );

  static void createRoom() => _log('create_room');

  static void joinRoom() => _log('join_room');

  static void addTrack() => _log('add_track');

  static void voteTrack(int value) => _log('vote_track', {'value': value});

  static void playTrack() => _log('play_track');

  static void viewVibePick({required bool fallback}) =>
      _log('view_vibe_pick', {'fallback': fallback ? 1 : 0});

  static void _log(String name, [Map<String, Object>? parameters]) => _send(
    () => FirebaseAnalytics.instance.logEvent(
      name: name,
      parameters: parameters,
    ),
  );

  // Fire and forget: analytics must never break an action.
  static void _send(Future<void> Function() event) =>
      unawaited(Future.sync(event).catchError((Object _) {}));
}
