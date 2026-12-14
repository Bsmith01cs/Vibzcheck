import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

class StorageService {
  StorageService() {
    // The default keeps retrying for minutes while offline.
    _storage.setMaxUploadRetryTime(const Duration(seconds: 30));
    _storage.setMaxOperationRetryTime(const Duration(seconds: 30));
  }

  static const maxBytes = 10 * 1024 * 1024;
  static const extensions = ['mp3', 'wav', 'm4a'];

  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Returns null when the extension and file header do not agree.
  static String? contentTypeFor(String fileName, Uint8List bytes) {
    bool has(int offset, String text) {
      if (bytes.length < offset + text.length) return false;
      for (var i = 0; i < text.length; i++) {
        if (bytes[offset + i] != text.codeUnitAt(i)) return false;
      }
      return true;
    }

    final name = fileName.toLowerCase();
    if (name.endsWith('.mp3')) {
      final frame =
          bytes.length > 1 && bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0;
      return has(0, 'ID3') || frame ? 'audio/mpeg' : null;
    }
    if (name.endsWith('.wav')) {
      return has(0, 'RIFF') && has(8, 'WAVE') ? 'audio/wav' : null;
    }
    if (name.endsWith('.m4a')) return has(4, 'ftyp') ? 'audio/mp4' : null;
    return null;
  }

  UploadTask upload(
    String path,
    Uint8List bytes, {
    required String contentType,
    required String uid,
  }) => _storage
      .ref(path)
      .putData(
        bytes,
        SettableMetadata(
          contentType: contentType,
          customMetadata: {'uploadedBy': uid},
        ),
      );

  /// Cleans up after a failed upload. The security rules refuse to delete
  /// media that a track document refers to.
  Future<void> deleteUnreferenced(String path) async {
    try {
      await _storage.ref(path).delete();
    } on FirebaseException {
      // Nothing was stored, or it must be kept.
    }
  }

  /// Authenticated download, so the security rules apply to every request.
  Future<Uint8List> download(String path) async {
    final bytes = await _storage.ref(path).getData(maxBytes);
    if (bytes == null) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        code: 'object-not-found',
      );
    }
    return bytes;
  }

  static String errorMessage(Object error) {
    if (error is TimeoutException) {
      return 'Could not confirm the upload. Check the queue before retrying.';
    }
    if (error is FirebaseException) {
      return switch (error.code) {
        'unauthorized' ||
        'unauthenticated' ||
        'permission-denied' => 'You do not have access to do that.',
        'canceled' => 'Upload cancelled.',
        'object-not-found' => 'The audio file is missing.',
        'retry-limit-exceeded' ||
        'unavailable' => 'Check your connection and try again.',
        'quota-exceeded' => 'Storage is over its quota.',
        _ => 'Something went wrong. Try again.',
      };
    }
    return 'Something went wrong. Try again.';
  }
}
