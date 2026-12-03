import 'dart:io';

import 'package:cobrago_driver/core/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Source check for `TDD_STRATEGY.md` test T-L10N-01: no user-visible string
/// is hard-coded.
void main() {
  test('the app ships English only and the delegate supports it', () {
    expect(AppLocalizations.supportedLocales, const [Locale('en')]);
    expect(AppLocalizations.delegate.isSupported(const Locale('en')), isTrue);
    expect(AppLocalizations.delegate.isSupported(const Locale('fr')), isFalse);
  });

  test('no widget hard-codes a user-visible string', () {
    final literalText = RegExp(r'''Text\(\s*['"]''');
    final literalProperty = RegExp(
      r'''(labelText|hintText|helperText|tooltip|semanticLabel)\s*:\s*['"]''',
    );
    final violations = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.contains('l10n${Platform.pathSeparator}generated')) {
        continue;
      }

      for (final (index, line) in entity.readAsLinesSync().indexed) {
        if (literalText.hasMatch(line) || literalProperty.hasMatch(line)) {
          violations.add('${entity.path}:${index + 1}: ${line.trim()}');
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
