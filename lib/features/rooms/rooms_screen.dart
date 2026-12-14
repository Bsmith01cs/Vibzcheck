import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../models/music_room.dart';
import '../../services/analytics_service.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../services/profile_service.dart';
import '../../services/room_service.dart';
import '../account/account_screen.dart';
import '../live_room/live_room_screen.dart';
import 'room_text_dialog.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key, required this.auth, required this.user});

  final AuthService auth;
  final User user;

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  final _rooms = RoomService();
  final _profiles = ProfileService();
  late Stream<QuerySnapshot<Map<String, dynamic>>> _roomList;
  final _notifications = NotificationService.instance;
  late final StreamSubscription<RemoteMessage> _messages;
  bool _busy = false;

  String get _uid => widget.user.uid;

  @override
  void initState() {
    super.initState();
    _roomList = _rooms.watchRooms(_uid);
    // A failure here is retried from the Account screen.
    _profiles.ensureProfile(widget.user).ignore();
    // This screen exists only behind AuthGate, so taps are handled here.
    _notifications.start(_uid);
    _messages = _notifications.foregroundMessages.listen(_showAlert);
    _notifications.pendingRoom.addListener(_openPending);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPending());
  }

  @override
  void dispose() {
    _messages.cancel();
    _notifications.pendingRoom.removeListener(_openPending);
    // Covers a session that ended without using Sign out.
    _notifications.stop(only: _uid);
    super.dispose();
  }

  void _showAlert(RemoteMessage message) {
    final text = message.notification?.body;
    if (!mounted || text == null) return;
    final roomId = NotificationService.roomIdFrom(message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        action: roomId == null
            ? null
            : SnackBarAction(
                label: 'Open',
                onPressed: () => _notifications.pendingRoom.value = roomId,
              ),
      ),
    );
  }

  Future<void> _openPending() async {
    final roomId = _notifications.pendingRoom.value;
    if (roomId == null || !mounted) return;
    _notifications.pendingRoom.value = null;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final member = await _rooms.isMember(roomId, _uid);
      if (!mounted) return;
      if (member) {
        Navigator.of(context).popUntil((route) => route.isFirst);
        _openRoom(roomId);
        return;
      }
    } catch (_) {
      // Non-members are refused by the rules.
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open that room.')),
    );
  }

  void _openRoom(String roomId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            LiveRoomScreen(rooms: _rooms, roomId: roomId, uid: _uid),
      ),
    );
  }

  Future<void> _createRoom() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => RoomTextDialog(
        title: 'Create room',
        label: 'Room name',
        action: 'Create',
        maxLength: RoomService.maxNameLength,
        validator: (value) =>
            (value ?? '').trim().isEmpty ? 'Enter a room name.' : null,
      ),
    );
    if (name == null) return;
    await _run(() async {
      final id = await _rooms.createRoom(name, _uid);
      AnalyticsService.createRoom();
      return id;
    });
  }

  Future<void> _joinRoom() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => RoomTextDialog(
        title: 'Join room',
        label: 'Invitation code',
        action: 'Join',
        validator: (value) =>
            RoomService.codePattern.hasMatch((value ?? '').trim())
            ? null
            : 'Enter the ${RoomService.codeLength}-character code.',
      ),
    );
    if (code == null) return;
    await _run(
      () async {
        await _rooms.joinRoom(code, _uid);
        AnalyticsService.joinRoom();
        return code;
      },
      denied: 'That code is invalid, invitations are off, or you were removed.',
    );
  }

  Future<void> _run(
    Future<String> Function() action, {
    String? denied,
  }) async {
    if (_busy || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final roomId = await action();
      if (mounted) _openRoom(roomId);
    } catch (error) {
      final isDenied =
          error is FirebaseException &&
          (error.code == 'permission-denied' || error.code == 'not-found');
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isDenied && denied != null
                ? denied
                : RoomService.errorMessage(error),
          ),
        ),
      );
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rooms'),
        actions: [
          IconButton(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AccountScreen(
                  auth: widget.auth,
                  profiles: _profiles,
                  user: widget.user,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _busy ? null : _createRoom,
                    child: const Text('Create room'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : _joinRoom,
                    child: const Text('Join room'),
                  ),
                ),
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _roomList,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load your rooms.'),
                TextButton(
                  onPressed: () =>
                      setState(() => _roomList = _rooms.watchRooms(_uid)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }
        final data = snapshot.data;
        // An empty cache says nothing about what the server holds.
        if (data == null || (data.docs.isEmpty && data.metadata.isFromCache)) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text('Waiting for the server...'),
              ],
            ),
          );
        }
        final rooms = data.docs.map(MusicRoom.fromSnapshot).toList()
          // Sorted here to avoid a composite index. Pending rooms come first.
          ..sort(
            (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
              a.createdAt ?? DateTime.now(),
            ),
          );
        if (rooms.isEmpty) {
          return const Center(child: Text('You have no rooms yet.'));
        }
        return ListView.builder(
          itemCount: rooms.length,
          itemBuilder: (context, index) {
            final room = rooms[index];
            final count = room.memberIds.length;
            return ListTile(
              title: Text(room.name),
              subtitle: Text(
                '$count ${count == 1 ? 'member' : 'members'}'
                '${room.ownerId == _uid ? ' · Owner' : ''}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _openRoom(room.id),
            );
          },
        );
      },
    );
  }
}
