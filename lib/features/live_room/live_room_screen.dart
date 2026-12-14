import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/music_room.dart';
import '../../models/music_track.dart';
import '../../models/room_message.dart';
import '../../models/track_vote.dart';
import '../../services/analytics_service.dart';
import '../../services/audio_service.dart';
import '../../services/chat_service.dart';
import '../../services/crashlytics_service.dart';
import '../../services/queue_service.dart';
import '../../services/remote_config_service.dart';
import '../../services/room_service.dart';
import '../../services/vote_service.dart';
import '../rooms/room_settings_screen.dart';
import '../tracks/add_track_screen.dart';
import 'chat_tab.dart';
import 'player_card.dart';
import 'queue_tab.dart';
import 'vibe_pick_tab.dart';

class LiveRoomScreen extends StatefulWidget {
  const LiveRoomScreen({
    super.key,
    required this.rooms,
    required this.roomId,
    required this.uid,
  });

  final RoomService rooms;
  final String roomId;
  final String uid;

  @override
  State<LiveRoomScreen> createState() => _LiveRoomScreenState();
}

class _LiveRoomScreenState extends State<LiveRoomScreen> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>> _room = widget.rooms
      .watchRoom(widget.roomId);
  final _queue = QueueService();
  final _audio = AudioService();
  final _votes = VoteService();
  final _chat = ChatService();
  late final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>> _access;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _queueUpdates;
  List<MusicTrack>? _tracks;
  bool _queueFailed = false;
  bool _queueFromCache = false;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _voteUpdates;
  Map<String, int>? _myVotes;
  bool _votesFailed = false;
  final _pendingVotes = <String>{};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatUpdates;
  List<RoomMessage>? _messages;
  bool _chatFailed = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    // Stops playback and listeners once this user is no longer a member.
    _access = widget.rooms.watchRoom(widget.roomId).listen((snapshot) {
      if (!snapshot.exists && snapshot.metadata.isFromCache) return;
      final member =
          snapshot.exists &&
          MusicRoom.fromSnapshot(snapshot).memberIds.contains(widget.uid);
      if (!member) _revoke();
    }, onError: (Object _) => _revoke());
    _listenToQueue();
    _listenToVotes();
    _listenToChat();
  }

  void _revoke() {
    _audio.stop();
    _queueUpdates?.cancel();
    _voteUpdates?.cancel();
    _chatUpdates?.cancel();
    _tracks = null;
    _myVotes = null;
    _messages = null;
  }

  void _listenToVotes() {
    _voteUpdates?.cancel();
    _voteUpdates = _votes
        .watchMyVotes(widget.roomId, widget.uid)
        .listen(
          (snapshot) {
            if (snapshot.docs.isEmpty && snapshot.metadata.isFromCache) return;
            setState(() {
              _votesFailed = false;
              _myVotes = {
                for (final vote in snapshot.docs.map(TrackVote.fromSnapshot))
                  if (vote.value != 0) vote.trackId: vote.value,
              };
            });
          },
          onError: (Object _) => setState(() {
            _votesFailed = true;
            _myVotes = null;
          }),
        );
  }

  void _listenToChat() {
    _chatUpdates?.cancel();
    _chatUpdates = _chat
        .watchMessages(widget.roomId)
        .listen(
          (snapshot) {
            if (snapshot.docs.isEmpty && snapshot.metadata.isFromCache) return;
            setState(() {
              _chatFailed = false;
              _messages = snapshot.docs.map(RoomMessage.fromSnapshot).toList();
            });
          },
          onError: (Object _) => setState(() {
            _chatFailed = true;
            _messages = null;
          }),
        );
  }

  Future<void> _vote(String trackId, int? value) async {
    if (!_pendingVotes.add(trackId)) return;
    setState(() {});
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _votes.setVote(widget.roomId, trackId, widget.uid, value);
      if (value != null) AnalyticsService.voteTrack(value);
    } catch (error, stack) {
      CrashlyticsService.record('save vote', error, stack);
      messenger.showSnackBar(
        SnackBar(content: Text(RoomService.errorMessage(error))),
      );
    }
    _pendingVotes.remove(trackId);
    if (mounted) setState(() {});
  }

  void _listenToQueue() {
    _queueUpdates?.cancel();
    _queueUpdates = _queue.watchQueue(widget.roomId).listen(
      (snapshot) {
        // An empty cache says nothing about what the server holds.
        if (snapshot.docs.isEmpty && snapshot.metadata.isFromCache) return;
        setState(() {
          _queueFailed = false;
          _queueFromCache = snapshot.metadata.isFromCache;
          _tracks = snapshot.docs.map(MusicTrack.fromSnapshot).toList();
        });
      },
      onError: (Object error) {
        CrashlyticsService.record('queue listener', error);
        setState(() {
          _queueFailed = true;
          _tracks = null;
        });
      },
    );
  }

  @override
  void dispose() {
    _access.cancel();
    _queueUpdates?.cancel();
    _voteUpdates?.cancel();
    _chatUpdates?.cancel();
    _audio.dispose();
    super.dispose();
  }

  Future<void> _leave() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave room?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _leaving = true);
    try {
      await widget.rooms.leaveRoom(widget.roomId, widget.uid);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) navigator.pop();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(RoomService.errorMessage(error))),
      );
      if (mounted) setState(() => _leaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _room,
      builder: (context, snapshot) {
        final data = snapshot.data;
        // Losing membership surfaces as a permission error on the listener.
        if (snapshot.hasError) {
          return _message(const Text('You no longer have access to this room.'));
        }
        if (data == null || (!data.exists && data.metadata.isFromCache)) {
          return _message(const CircularProgressIndicator());
        }
        final room = data.exists ? MusicRoom.fromSnapshot(data) : null;
        if (room == null || !room.memberIds.contains(widget.uid)) {
          return _message(const Text('You no longer have access to this room.'));
        }
        return _buildRoom(context, room);
      },
    );
  }

  Widget _message(Widget child) =>
      Scaffold(appBar: AppBar(), body: Center(child: child));

  Widget _buildRoom(BuildContext context, MusicRoom room) {
    final isOwner = room.ownerId == widget.uid;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(room.name),
          actions: [
            IconButton(
              tooltip: 'Add track',
              icon: const Icon(Icons.add),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AddTrackScreen(
                    roomId: room.id,
                    uid: widget.uid,
                  ),
                ),
              ),
            ),
            if (isOwner)
              IconButton(
                tooltip: 'Room settings',
                icon: const Icon(Icons.group_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => RoomSettingsScreen(
                      rooms: widget.rooms,
                      roomId: room.id,
                    ),
                  ),
                ),
              )
            else
              IconButton(
                tooltip: 'Leave room',
                icon: const Icon(Icons.logout),
                onPressed: _leaving ? null : _leave,
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Queue'),
              Tab(text: 'Chat'),
              Tab(text: 'Vibe Pick'),
            ],
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Hidden, not removed, while typing so the tabs keep their state.
              Offstage(
                offstage: MediaQuery.viewInsetsOf(context).bottom > 0,
                child: PlayerCard(audio: _audio, tracks: _tracks ?? const []),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    QueueTab(
                      audio: _audio,
                      uid: widget.uid,
                      tracks: _tracks,
                      failed: _queueFailed,
                      onRetry: () {
                        setState(() {
                          _queueFailed = false;
                          _votesFailed = false;
                        });
                        _listenToQueue();
                        _listenToVotes();
                      },
                      votes: _myVotes,
                      votesFailed: _votesFailed,
                      pendingVotes: _pendingVotes,
                      onVote: _vote,
                    ),
                    ChatTab(
                      chat: _chat,
                      roomId: room.id,
                      uid: widget.uid,
                      messages: _messages,
                      failed: _chatFailed,
                      onRetry: () {
                        setState(() => _chatFailed = false);
                        _listenToChat();
                      },
                    ),
                    ListenableBuilder(
                      listenable: RemoteConfigService.instance,
                      builder: (context, _) =>
                          RemoteConfigService.instance.vibePickEnabled
                          ? VibePickTab(
                              audio: _audio,
                              tracks: _tracks,
                              failed: _queueFailed,
                              stale: _queueFromCache,
                              onRetry: () {
                                setState(() => _queueFailed = false);
                                _listenToQueue();
                              },
                            )
                          : const Center(
                              child: Text('Vibe Pick is turned off.'),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
