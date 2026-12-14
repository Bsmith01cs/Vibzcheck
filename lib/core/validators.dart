import '../models/room_message.dart';

abstract final class Validators {
  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Enter your email.';
    if (!_email.hasMatch(email)) return 'Enter a valid email address.';
    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) return 'Enter your password.';
    return null;
  }

  static const maxTitleLength = 100;

  static String? trackTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) return 'Enter a title.';
    if (title.length > maxTitleLength) return 'Use a shorter title.';
    return null;
  }

  static List<String> parseTags(String value) => value
      .split(',')
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toSet()
      .toList();

  static String? tags(String? value) {
    final tags = parseTags(value ?? '');
    if (tags.length > 5) return 'Use at most 5 tags.';
    if (tags.any((tag) => tag.length > 20)) {
      return 'Keep each tag to 20 characters.';
    }
    return null;
  }

  // Counted in code points, as the security rules do.
  static String? message(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a message.';
    if (text.runes.length > RoomMessage.maxLength) {
      return 'Keep messages to ${RoomMessage.maxLength} characters.';
    }
    return null;
  }

  static String? newPassword(String? value) {
    if (value == null || value.length < 6) return 'Use at least 6 characters.';
    return null;
  }
}
