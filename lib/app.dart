import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'core/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/rooms/rooms_screen.dart';
import 'services/auth_service.dart';
import 'services/remote_config_service.dart';

class VibzcheckApp extends StatefulWidget {
  const VibzcheckApp({super.key});

  @override
  State<VibzcheckApp> createState() => _VibzcheckAppState();
}

class _VibzcheckAppState extends State<VibzcheckApp> {
  final _auth = AuthService();
  late final Stream<User?> _authState = _auth.authStateChanges;

  @override
  Widget build(BuildContext context) {
    return AuthGate(auth: _auth, authState: _authState);
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.auth, required this.authState});

  final AuthService auth;
  final Stream<User?> authState;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authState,
      builder: (context, snapshot) {
        final user = snapshot.data;
        final Widget home;
        if (snapshot.connectionState == ConnectionState.waiting) {
          home = const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        } else if (user == null) {
          home = AuthScreen(auth: auth);
        } else {
          home = RoomsScreen(auth: auth, user: user);
        }
        final config = RemoteConfigService.instance;
        return ListenableBuilder(
          listenable: config,
          builder: (context, _) => MaterialApp(
            // A new key per user drops the previous navigation stack.
            key: ValueKey(user?.uid),
            title: 'Vibzcheck',
            theme: config.seasonalThemeEnabled
                ? AppTheme.seasonal
                : AppTheme.dark,
            home: home,
          ),
        );
      },
    );
  }
}
