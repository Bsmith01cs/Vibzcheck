import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';

import '../../core/validators.dart';
import '../../models/music_track.dart';
import '../../services/analytics_service.dart';
import '../../services/crashlytics_service.dart';
import '../../services/queue_service.dart';
import '../../services/storage_service.dart';

class AddTrackScreen extends StatefulWidget {
  const AddTrackScreen({super.key, required this.roomId, required this.uid});

  final String roomId;
  final String uid;

  @override
  State<AddTrackScreen> createState() => _AddTrackScreenState();
}

class _AddTrackScreenState extends State<AddTrackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _tags = TextEditingController();
  final _queue = QueueService();
  final _storage = StorageService();
  PlatformFile? _file;
  int _size = 0;
  String? _fileError;
  UploadTask? _task;
  double? _progress;
  bool _picking = false;
  bool _uploading = false;

  @override
  void dispose() {
    _task?.cancel().ignore();
    _title.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    if (_picking || _uploading) return;
    setState(() => _picking = true);
    PlatformFile? file;
    var size = 0;
    String? problem;
    try {
      file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: StorageService.extensions,
      );
      if (file != null) {
        size = await file.length() ?? 0;
        final extension = file.extension?.toLowerCase();
        if (!StorageService.extensions.contains(extension)) {
          problem = 'Choose an MP3, WAV or M4A file.';
        } else if (size <= 0) {
          problem = 'That file is empty or unreadable.';
        } else if (size > StorageService.maxBytes) {
          problem = 'That file is larger than 10 MiB.';
        }
      }
    } catch (_) {
      problem = 'Could not open that file.';
    }
    if (!mounted) return;
    setState(() {
      _picking = false;
      // A cancelled picker keeps the previous selection.
      if (file == null && problem == null) return;
      _file = problem == null ? file : null;
      _size = size;
      _fileError = problem;
    });
  }

  Future<void> _upload() async {
    final file = _file;
    if (_uploading || file == null || !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final title = _title.text.trim();
    final tags = Validators.parseTags(_tags.text);
    setState(() {
      _uploading = true;
      _fileError = null;
      _progress = null;
    });
    String? failure;
    try {
      final bytes = await file.readAsBytes();
      final contentType = StorageService.contentTypeFor(file.name, bytes);
      if (bytes.length > StorageService.maxBytes || contentType == null) {
        failure = 'That file is not a valid MP3, WAV or M4A under 10 MiB.';
      } else if (mounted) {
        await _send(title, tags, bytes, contentType);
        AnalyticsService.addTrack();
      } else {
        return;
      }
    } catch (error, stack) {
      CrashlyticsService.record('upload track', error, stack);
      failure = StorageService.errorMessage(error);
    }
    if (!mounted) return;
    setState(() {
      _uploading = false;
      _task = null;
      _progress = null;
    });
    messenger.showSnackBar(
      SnackBar(content: Text(failure ?? 'Track added to the queue.')),
    );
    if (failure == null && ModalRoute.of(context)?.isCurrent == true) {
      navigator.pop();
    }
  }

  Future<void> _send(
    String title,
    List<String> tags,
    Uint8List bytes,
    String contentType,
  ) async {
    final trackId = _queue.newTrackId(widget.roomId);
    final path = MusicTrack.pathFor(widget.roomId, trackId);
    final task = _storage.upload(
      path,
      bytes,
      contentType: contentType,
      uid: widget.uid,
    );
    setState(() => _task = task);
    final progress = task.snapshotEvents.listen((snapshot) {
      if (mounted && snapshot.totalBytes > 0) {
        setState(
          () => _progress = snapshot.bytesTransferred / snapshot.totalBytes,
        );
      }
    }, onError: (Object _) {});
    try {
      await task;
    } on FirebaseException {
      // A cancel can race with completion.
      await _storage.deleteUnreferenced(path);
      rethrow;
    } finally {
      unawaited(progress.cancel());
      if (mounted) setState(() => _task = null);
    }
    try {
      await _queue.addTrack(
        widget.roomId,
        MusicTrack(
          id: trackId,
          title: title,
          mediaPath: path,
          addedBy: widget.uid,
          tags: tags,
        ),
      );
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        await _storage.deleteUnreferenced(path);
        rethrow;
      }
      // The write may have reached the server. Keep the media either way.
      if (!await _queue.trackExists(widget.roomId, trackId)) rethrow;
    } on TimeoutException {
      if (!await _queue.trackExists(widget.roomId, trackId)) rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _file;
    return Scaffold(
      appBar: AppBar(title: const Text('Add Track')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              enabled: !_uploading,
              maxLength: Validators.maxTitleLength,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: Validators.trackTitle,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tags,
              enabled: !_uploading,
              decoration: const InputDecoration(
                labelText: 'Tags (optional)',
                helperText: 'Up to 5, separated by commas',
              ),
              validator: Validators.tags,
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _uploading || _picking ? null : _pickFile,
              child: const Text('Choose audio file'),
            ),
            if (file != null)
              ListTile(
                leading: const Icon(Icons.audio_file_outlined),
                title: Text(file.name),
                subtitle: Text('${(_size / (1024 * 1024)).toStringAsFixed(2)} MiB'),
              ),
            if (_fileError != null)
              Text(
                _fileError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 8),
            const Text('Only upload audio you made or are licensed to share.'),
            const SizedBox(height: 24),
            if (_uploading) ...[
              LinearProgressIndicator(value: _progress),
              const SizedBox(height: 8),
              Text(
                _task == null
                    ? 'Working...'
                    : 'Uploading ${((_progress ?? 0) * 100).round()}%',
              ),
              if (_task != null)
                TextButton(
                  onPressed: () => _task?.cancel().ignore(),
                  child: const Text('Cancel upload'),
                ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _uploading || file == null ? null : _upload,
              child: const Text('Upload'),
            ),
          ],
        ),
      ),
    );
  }
}
