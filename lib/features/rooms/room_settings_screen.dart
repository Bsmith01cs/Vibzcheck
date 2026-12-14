import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/music_room.dart';
import '../../services/room_service.dart';

/// Owner controls: invitations and membership.
class RoomSettingsScreen extends StatefulWidget {
  const RoomSettingsScreen({
    super.key,
    required this.rooms,
    required this.roomId,
  });

  final RoomService rooms;
  final String roomId;

  @override
  State<RoomSettingsScreen> createState() => _RoomSettingsScreenState();
}

class _RoomSettingsScreenState extends State<RoomSettingsScreen> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _room = widget.rooms
      .watchRoom(widget.roomId);
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(RoomService.errorMessage(error))),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copyCode() async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: widget.roomId));
    messenger.showSnackBar(
      const SnackBar(content: Text('Invitation code copied.')),
    );
  }

  Future<void> _remove(String memberId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove member?'),
        content: const Text('They will be blocked from joining again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() => widget.rooms.removeMember(widget.roomId, memberId));
  }

  // Other users' profiles are private, so members are listed by ID.
  String _label(String uid) =>
      'User ${uid.length > 8 ? uid.substring(0, 8) : uid}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Room settings')),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _room,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load this room.'));
          }
          final data = snapshot.data;
          if (data == null || !data.exists) {
            return const Center(child: CircularProgressIndicator());
          }
          final room = MusicRoom.fromSnapshot(data);
          final members = room.memberIds.where((id) => id != room.ownerId);
          return ListView(
            children: [
              if (_busy) const LinearProgressIndicator(),
              ListTile(
                title: const Text('Invitation code'),
                subtitle: SelectableText(room.id),
                trailing: IconButton(
                  tooltip: 'Copy code',
                  icon: const Icon(Icons.copy),
                  onPressed: _copyCode,
                ),
              ),
              SwitchListTile(
                title: const Text('Allow invitations'),
                value: room.invitesEnabled,
                onChanged: _busy
                    ? null
                    : (value) => _run(
                        () => widget.rooms.setInvitesEnabled(room.id, value),
                      ),
              ),
              const Divider(),
              const ListTile(title: Text('Members')),
              if (members.isEmpty)
                const ListTile(subtitle: Text('No other members yet.')),
              for (final id in members)
                ListTile(
                  title: Text(_label(id)),
                  trailing: TextButton(
                    onPressed: _busy ? null : () => _remove(id),
                    child: const Text('Remove'),
                  ),
                ),
              if (room.blockedIds.isNotEmpty)
                const ListTile(title: Text('Blocked')),
              for (final id in room.blockedIds)
                ListTile(
                  title: Text(_label(id)),
                  trailing: TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(() => widget.rooms.unblock(room.id, id)),
                    child: const Text('Unblock'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
