import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/user_label.dart';
import '../../core/validators.dart';
import '../../models/room_message.dart';
import '../../services/chat_service.dart';
import '../../services/room_service.dart';

class ChatTab extends StatefulWidget {
  const ChatTab({
    super.key,
    required this.chat,
    required this.roomId,
    required this.uid,
    required this.messages,
    required this.failed,
    required this.onRetry,
  });

  final ChatService chat;
  final String roomId;
  final String uid;

  /// Newest first. Null while the first result is loading.
  final List<RoomMessage>? messages;
  final bool failed;
  final VoidCallback onRetry;

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> with AutomaticKeepAliveClientMixin {
  final _text = TextEditingController();
  bool _sending = false;

  // Keeps the draft when switching tabs.
  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final error = Validators.message(_text.text);
    final messenger = ScaffoldMessenger.of(context);
    if (error != null) {
      if (_text.text.trim().isNotEmpty) {
        messenger.showSnackBar(SnackBar(content: Text(error)));
      }
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.chat.send(widget.roomId, widget.uid, _text.text);
      if (mounted) _text.clear();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            error is TimeoutException
                ? 'Could not confirm. Check the chat before sending again.'
                : RoomService.errorMessage(error),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  String _time(DateTime? time) {
    if (time == null) return '';
    final localizations = MaterialLocalizations.of(context);
    final clock = localizations.formatTimeOfDay(TimeOfDay.fromDateTime(time));
    return DateUtils.isSameDay(time, DateTime.now())
        ? clock
        : '${localizations.formatShortDate(time)} $clock';
  }

  Widget _list() {
    if (widget.failed) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Could not load the chat.'),
            TextButton(onPressed: widget.onRetry, child: const Text('Retry')),
          ],
        ),
      );
    }
    final messages = widget.messages;
    if (messages == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (messages.isEmpty) return const Center(child: Text('No messages yet.'));
    return ListView.builder(
      reverse: true,
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final message = messages[index];
        return ListTile(
          title: Text(message.text),
          subtitle: Text(
            '${userLabel(message.senderId, widget.uid)} · '
            '${_time(message.createdAt)}',
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Expanded(child: _list()),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _text,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            decoration: InputDecoration(
              hintText: 'Message',
              suffixIcon: _sending
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Send',
                      icon: const Icon(Icons.send),
                      onPressed: widget.messages == null ? null : _send,
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
