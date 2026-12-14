import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const _background = Color(0xFF0D0D14);
  static const _surface = Color(0xFF191923);
  static const _primary = Color(0xFF8B5CF6);
  static const _accent = Color(0xFFC4B5FD);
  static const _text = Color(0xFFF5F5F7);
  static const _secondaryText = Color(0xFF9CA3AF);

  static final dark = _build(_primary, _accent);
  static final seasonal = _build(
    const Color(0xFFF59E0B),
    const Color(0xFFFCD34D),
  );

  static ThemeData _build(Color primary, Color accent) => ThemeData(
    useMaterial3: true,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: primary,
          onPrimary: _background,
          secondary: accent,
          onSecondary: _background,
          surface: _surface,
          onSurface: _text,
          onSurfaceVariant: _secondaryText,
        ),
    scaffoldBackgroundColor: _background,
    appBarTheme: const AppBarTheme(backgroundColor: _background),
    cardTheme: const CardThemeData(color: _surface),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      filled: true,
      fillColor: _surface,
    ),
  );
}
