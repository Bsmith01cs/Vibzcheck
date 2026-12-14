import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/emulators.dart';
import 'services/crashlytics_service.dart';
import 'services/notification_service.dart';
import 'services/remote_config_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // No options: uses the native config from android/app/google-services.json.
  await Firebase.initializeApp();
  CrashlyticsService.configure();
  if (Emulators.enabled) {
    await Emulators.connect();
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(false);
  }
  // Neither may delay the first frame.
  unawaited(NotificationService.instance.listenForTaps());
  unawaited(RemoteConfigService.instance.start());
  runApp(const VibzcheckApp());
}
