import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source check for `DESIGN_SYSTEM.md` test T-UI-02: every colour and font
/// size is a theme decision, not a widget literal.
void main() {
  test('no raw Color( literal or hard-coded font size lives outside '
      'core/theme', () {
    final violations = <String>[];
    final themeDir =
        '${Platform.pathSeparator}core${Platform.pathSeparator}'
        'theme${Platform.pathSeparator}';

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.contains(themeDir)) continue;
      if (entity.path.contains('l10n${Platform.pathSeparator}generated')) {
        continue;
      }

      for (final (index, line) in entity.readAsLinesSync().indexed) {
        if (RegExp(r'\bColor\(').hasMatch(line) ||
            RegExp(r'\bfontSize\s*:').hasMatch(line)) {
          violations.add('${entity.path}:${index + 1}: ${line.trim()}');
        }
      }
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
