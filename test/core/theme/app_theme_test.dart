import 'package:cobrago_driver/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG relative luminance contrast between two opaque colours.
double _contrast(Color foreground, Color background) {
  final light = foreground.computeLuminance();
  final dark = background.computeLuminance();
  final lighter = light > dark ? light : dark;
  final darker = light > dark ? dark : light;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('the theme is Material 3, light, and gives the primary button a 56 '
      'pixel minimum height', () {
    final theme = AppTheme.light();

    expect(theme.useMaterial3, isTrue);
    expect(theme.colorScheme.brightness, Brightness.light);

    final minimumSize = theme.filledButtonTheme.style!.minimumSize!.resolve({});
    expect(minimumSize, const Size(64, 56));
  });

  test('every colour pair that carries text or an icon meets the 4.5 to 1 '
      'contrast floor', () {
    final scheme = AppTheme.light().colorScheme;
    final pairs = <(String, Color, Color)>[
      ('primary', scheme.onPrimary, scheme.primary),
      ('primaryContainer', scheme.onPrimaryContainer, scheme.primaryContainer),
      ('secondary', scheme.onSecondary, scheme.secondary),
      (
        'secondaryContainer',
        scheme.onSecondaryContainer,
        scheme.secondaryContainer,
      ),
      ('tertiary', scheme.onTertiary, scheme.tertiary),
      (
        'tertiaryContainer',
        scheme.onTertiaryContainer,
        scheme.tertiaryContainer,
      ),
      ('error', scheme.onError, scheme.error),
      ('errorContainer', scheme.onErrorContainer, scheme.errorContainer),
      ('surface', scheme.onSurface, scheme.surface),
      ('surfaceContainer', scheme.onSurface, scheme.surfaceContainerHighest),
      ('inverseSurface', scheme.onInverseSurface, scheme.inverseSurface),
    ];

    for (final (name, foreground, background) in pairs) {
      expect(
        _contrast(foreground, background),
        greaterThanOrEqualTo(4.5),
        reason: '$name must stay readable',
      );
    }
  });
}
