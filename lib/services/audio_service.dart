import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/music_track.dart';
import 'analytics_service.dart';
import 'crashlytics_service.dart';
import 'storage_service.dart';

/// Device-local playback of one track at a time.
class AudioService extends ChangeNotifier {
  AudioService() {
    _states = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        unawaited(_rewind());
      }
    });
    _errors = _player.errorStream.listen((_) {
      if (track != null) _fail('This audio could not be played.');
    });
  }

  final _player = AudioPlayer();
  final _storage = StorageService();
  late final StreamSubscription<PlayerState> _states;
  late final StreamSubscription<PlayerException> _errors;
  File? _file;
  int _request = 0;
  bool _disposed = false;

  MusicTrack? track;
  bool loading = false;
  String? error;

  late final Stream<PlayerState> playerState = _player.playerStateStream;
  late final Stream<Duration> position = _player.positionStream;
  late final Stream<Duration?> duration = _player.durationStream;

  Future<void> select(MusicTrack next) async {
    if (_disposed) return;
    final request = ++_request;
    bool stale() => _disposed || request != _request;
    track = next;
    loading = true;
    error = null;
    notifyListeners();
    File? file;
    try {
      await _player.stop();
      _deleteFile();
      final bytes = await _storage.download(next.mediaPath);
      if (stale()) return;
      file = File('${Directory.systemTemp.path}/vibz_${next.id}_$request');
      await file.writeAsBytes(bytes);
      if (stale()) return _delete(file);
      _file = file;
      await _player.setFilePath(file.path);
      if (stale()) return;
      loading = false;
      notifyListeners();
      play();
      AnalyticsService.playTrack();
    } on PlayerException catch (e, stack) {
      CrashlyticsService.record('decode audio', e, stack);
      if (!stale()) _fail('This audio is corrupt or unsupported.');
    } catch (e, stack) {
      CrashlyticsService.record('load audio', e, stack);
      if (!stale()) _fail(StorageService.errorMessage(e));
    }
  }

  // play() only completes when playback ends, so it is not awaited.
  void play() {
    if (_disposed || loading || error != null) return;
    unawaited(
      _player.play().catchError((Object _) {
        _fail('This audio could not be played.');
      }),
    );
  }

  Future<void> pause() => _player.pause();

  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> stop() async {
    if (_disposed) return;
    _request++;
    track = null;
    loading = false;
    error = null;
    notifyListeners();
    await _player.stop();
    _deleteFile();
  }

  Future<void> _rewind() async {
    await _player.pause();
    if (!_disposed) await _player.seek(Duration.zero);
  }

  void _fail(String message) {
    if (_disposed) return;
    loading = false;
    error = message;
    notifyListeners();
  }

  void _deleteFile() {
    final file = _file;
    _file = null;
    if (file != null) _delete(file);
  }

  // Only removes the temporary copies this service wrote.
  void _delete(File file) {
    try {
      if (file.existsSync()) file.deleteSync();
    } on FileSystemException {
      // The system clears the cache directory eventually.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    _states.cancel();
    _errors.cancel();
    unawaited(_player.dispose());
    _deleteFile();
    super.dispose();
  }
}
