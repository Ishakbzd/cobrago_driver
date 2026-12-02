import 'dart:io';

import 'package:cobrago_driver/core/money/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Money holds integer cents and CAD by default', () {
    const money = Money(cents: 999);

    expect(money.cents, 999);
    expect(money.currency, 'CAD');
  });

  test('two Money values are equal when cents and currency are equal', () {
    expect(const Money(cents: 949), const Money(cents: 949));
    expect(const Money(cents: 949).hashCode, const Money(cents: 949).hashCode);
  });

  test('Money values differ when the currency differs', () {
    expect(
      const Money(cents: 100),
      isNot(const Money(cents: 100, currency: 'USD')),
    );
  });

  test('core/money uses no floating point type', () {
    final source = File('lib/core/money/money.dart').readAsStringSync();

    expect(source.contains('double'), isFalse);
    expect(source.contains('num '), isFalse);
  });
}
