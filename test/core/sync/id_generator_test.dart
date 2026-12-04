import 'package:cobrago_driver/core/sync/id_generator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every generated id and key is distinct, non-empty and under a '
      'hundred characters', () {
    final generator = UuidIdGenerator();
    final values = <String>[
      for (var i = 0; i < 200; i++) ...[generator.newId(), generator.newKey()],
    ];

    expect(values.toSet(), hasLength(values.length));
    for (final value in values) {
      expect(value, isNotEmpty);
      expect(value.length, lessThanOrEqualTo(100));
    }
  });
}
