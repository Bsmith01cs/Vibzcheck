import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

/// Opt-in local demo against the demo-vibzcheck emulators.
abstract final class Emulators {
  static const _requested = bool.fromEnvironment('USE_EMULATORS');
  static const enabled = _requested && !kReleaseMode;

  /// 127.0.0.1 with `adb reverse`, or this computer's LAN address.
  static const _host = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '127.0.0.1',
  );

  static Future<void> connect() async {
    await FirebaseAuth.instance.useAuthEmulator(
      _host,
      9099,
      automaticHostMapping: false,
    );
    FirebaseFirestore.instance.useFirestoreEmulator(
      _host,
      8080,
      automaticHostMapping: false,
    );
    await FirebaseStorage.instance.useStorageEmulator(
      _host,
      9199,
      automaticHostMapping: false,
    );
  }
}
