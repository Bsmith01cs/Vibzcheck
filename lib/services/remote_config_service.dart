import 'dart:async';

import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

import 'crashlytics_service.dart';

class RemoteConfigService extends ChangeNotifier {
  RemoteConfigService._();

  static final instance = RemoteConfigService._();

  static const _vibePickKey = 'vibe_pick_enabled';
  static const _seasonalKey = 'seasonal_theme_enabled';

  bool vibePickEnabled = true;
  bool seasonalThemeEnabled = false;
  StreamSubscription<RemoteConfigUpdate>? _updates;

  /// Keeps the current values if anything fails.
  Future<void> start() async {
    try {
      final config = FirebaseRemoteConfig.instance;
      await config.setDefaults(const {_vibePickKey: true, _seasonalKey: false});
      await config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          minimumFetchInterval: kDebugMode
              ? Duration.zero
              : const Duration(hours: 1),
        ),
      );
      _apply(config);
      // Console publishes arrive here while the app is open.
      _updates ??= config.onConfigUpdated.listen((_) async {
        try {
          await config.activate();
          _apply(config);
        } catch (error, stack) {
          CrashlyticsService.record('remote config activate', error, stack);
        }
      }, onError: (Object _) {});
      await config.fetchAndActivate();
      _apply(config);
    } catch (error, stack) {
      CrashlyticsService.record('remote config fetch', error, stack);
    }
  }

  void _apply(FirebaseRemoteConfig config) {
    vibePickEnabled = config.getBool(_vibePickKey);
    seasonalThemeEnabled = config.getBool(_seasonalKey);
    notifyListeners();
  }
}
