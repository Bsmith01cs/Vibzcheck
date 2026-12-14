import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/crashlytics_service.dart';
import '../../services/notification_service.dart';
import '../../services/profile_service.dart';
import 'notification_settings.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({
    super.key,
    required this.auth,
    required this.profiles,
    required this.user,
  });

  final AuthService auth;
  final ProfileService profiles;
  final User user;

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late final Stream<UserProfile?> _profile = widget.profiles.watch(
    widget.user.uid,
  );
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    widget.profiles.ensureProfile(widget.user).ignore();
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await NotificationService.instance.stop();
      await widget.auth.signOut();
    } catch (error) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AuthService.errorMessage(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          StreamBuilder<UserProfile?>(
            stream: _profile,
            builder: (context, snapshot) {
              final profile = snapshot.data;
              final name = profile?.displayName ?? user.displayName ?? '';
              final email = profile?.email ?? user.email ?? '';
              return ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(name.isEmpty ? 'No display name' : name),
                subtitle: Text(
                  [
                    email.isEmpty ? 'No email' : email,
                    if (snapshot.hasError) 'Saved profile could not be loaded.',
                  ].join('\n'),
                ),
              );
            },
          ),
          const Divider(),
          NotificationSettings(uid: user.uid),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _signingOut ? null : _signOut,
            child: const Text('Sign out'),
          ),
          if (CrashlyticsService.crashTestEnabled)
            const TextButton(
              onPressed: CrashlyticsService.crash,
              child: Text('Developer only: force a test crash'),
            ),
        ],
      ),
    );
  }
}
