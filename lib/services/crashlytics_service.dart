import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

abstract final class CrashlyticsService {
  /// Set only with --dart-define=ENABLE_CRASH_TEST=true.
  static const crashTestEnabled = bool.fromEnvironment('ENABLE_CRASH_TEST');

  static void configure() {
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  /// Reports only the error's kind: messages can contain IDs and file paths.
  static void record(String context, Object error, [StackTrace? stack]) {
    final kind = error is FirebaseException
        ? error.code
        : error.runtimeType.toString();
    unawaited(
      Future.sync(
        () => FirebaseCrashlytics.instance.recordError(
          Exception('$context: $kind'),
          stack,
        ),
      ).catchError((Object _) {}),
    );
  }

  static void crash() => FirebaseCrashlytics.instance.crash();
}
