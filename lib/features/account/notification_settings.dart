import 'package:flutter/material.dart';

import '../../services/notification_service.dart';

class NotificationSettings extends StatefulWidget {
  const NotificationSettings({super.key, required this.uid});

  final String uid;

  @override
  State<NotificationSettings> createState() => _NotificationSettingsState();
}

class _NotificationSettingsState extends State<NotificationSettings> {
  final _notifications = NotificationService.instance;
  NotificationPreferences? _preferences;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _failed = false);
    try {
      final preferences = await _notifications.preferences(widget.uid);
      if (mounted) setState(() => _preferences = preferences);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _save(NotificationPreferences next) async {
    final previous = _preferences;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _preferences = next;
      _saving = true;
    });
    try {
      await _notifications.savePreferences(widget.uid, next);
    } catch (_) {
      if (mounted) setState(() => _preferences = previous);
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Try again.')),
      );
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return ListTile(
        title: const Text('Could not load notification settings.'),
        trailing: TextButton(onPressed: _load, child: const Text('Retry')),
      );
    }
    final preferences = _preferences;
    if (preferences == null) return const LinearProgressIndicator();
    return Column(
      children: [
        SwitchListTile(
          title: const Text('New tracks in your rooms'),
          value: preferences.newTracks,
          onChanged: _saving
              ? null
              : (value) => _save((
                  newTracks: value,
                  announcements: preferences.announcements,
                )),
        ),
        SwitchListTile(
          title: const Text('App announcements'),
          value: preferences.announcements,
          onChanged: _saving
              ? null
              : (value) => _save((
                  newTracks: preferences.newTracks,
                  announcements: value,
                )),
        ),
      ],
    );
  }
}
