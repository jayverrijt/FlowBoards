import 'package:flutter/material.dart';

import '../models/card_item.dart';

class AppTheme {
  static const Color defaultAccent = Color(0xFF7C6AE6); // OpenBoard Lavender

  static Color parseHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    return defaultAccent;
  }

  static ThemeData dark([Color accent = defaultAccent]) {
    const bg = Color(0xFF111216);
    const surface = Color(0xFF181A20);
    const surfaceElevated = Color(0xFF20232B);
    const border = Color(0xFF2B2F3A);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.dark(
        primary: accent,
        secondary: accent,
        surface: surface,
        onSurface: const Color(0xFFF3F4F6),
        outline: border,
      ),
      cardTheme: CardThemeData(
        color: surfaceElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: border),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerColor: border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  static ThemeData light([Color accent = defaultAccent]) {
    const bg = Color(0xFFF4F3F8);
    const surface = Color(0xFFFFFFFF);
    const surfaceElevated = Color(0xFFFFFFFF);
    const border = Color(0xFFE5E7EB);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.light(
        primary: accent,
        secondary: accent,
        surface: surface,
        onSurface: const Color(0xFF111827),
        outline: border,
      ),
      cardTheme: CardThemeData(
        color: surfaceElevated,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: border),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dividerColor: border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }

  static Color priorityColor(CardPriority priority) {
    return switch (priority) {
      CardPriority.none => const Color(0xFF9CA3AF),
      CardPriority.low => const Color(0xFF64748B),
      CardPriority.medium => const Color(0xFF3B82F6),
      CardPriority.high => const Color(0xFFF59E0B),
      CardPriority.urgent => const Color(0xFFEF4444),
    };
  }

  static Color labelColor(String label) {
    const palette = [
      Color(0xFF7C6AE6),
      Color(0xFF0EA5E9),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
    ];
    final idx = label.hashCode.abs() % palette.length;
    return palette[idx];
  }
}
