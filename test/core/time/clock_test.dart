import 'package:cobrago_driver/core/time/clock.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_clock.dart';

void main() {
  test('the system clock returns a UTC instant', () {
    final now = const SystemClock().now();

    expect(now.isUtc, isTrue);
    expect(
      now.difference(DateTime.now().toUtc()).inSeconds.abs(),
      lessThan(5),
    );
  });

  test('a fake clock returns the instant it was given and advances', () {
    final clock = FakeClock(DateTime.utc(2026));

    expect(clock.now(), DateTime.utc(2026));

    clock.advance(const Duration(seconds: 15));

    expect(clock.now(), DateTime.utc(2026, 1, 1, 0, 0, 15));
  });
}
