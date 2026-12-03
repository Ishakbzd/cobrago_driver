import 'package:flutter/material.dart';

/// The one theme (`ARCHITECTURE.md` section 4, `DESIGN_SYSTEM.md`).
///
/// Q-029 is still open on brand colours, so [light] builds a neutral Material 3
/// scheme from the placeholder seed below. No screen reads the seed; every
/// screen reads colour roles. When the owner supplies brand inputs, only this
/// file changes.
abstract final class AppTheme {
  /// Placeholder until Q-029 is answered. Not a brand value.
  static const Color _placeholderSeed = Color(0xFF607D8B);

  /// The v1 theme: light, Material 3, neutral, with the tablet touch sizes.
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: _placeholderSeed);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 56)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(64, 56)),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
      ),
    );
  }
}
