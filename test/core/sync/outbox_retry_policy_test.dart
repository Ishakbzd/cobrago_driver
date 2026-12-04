import 'dart:math';

import 'package:cobrago_driver/core/sync/outbox_retry_policy.dart';
import 'package:flutter_test/flutter_test.dart';

/// A [Random] that always returns the same value, so jitter is neutral at 0.5.
class _FixedRandom implements Random {
  const _FixedRandom(this.value);

  final double value;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => 0;
}

void main() {
  test(
    'the retry delay doubles from two seconds and stops at five minutes',
    () {
      final policy = OutboxRetryPolicy(random: const _FixedRandom(0.5));

      expect(policy.delayFor(1), const Duration(seconds: 2));
      expect(policy.delayFor(2), const Duration(seconds: 4));
      expect(policy.delayFor(3), const Duration(seconds: 8));
      expect(policy.delayFor(4), const Duration(seconds: 16));
      expect(policy.delayFor(9), const Duration(minutes: 5));
      expect(policy.delayFor(100), const Duration(minutes: 5));
    },
  );

  test('the jitter stays within twenty percent of the scheduled delay', () {
    const base = Duration(seconds: 2);
    final lowest = OutboxRetryPolicy(random: const _FixedRandom(0)).delayFor(
      1,
    );
    final highest = OutboxRetryPolicy(random: const _FixedRandom(1)).delayFor(
      1,
    );

    expect(lowest, const Duration(milliseconds: 1600));
    expect(highest, const Duration(milliseconds: 2400));
    expect(lowest, greaterThanOrEqualTo(const Duration(milliseconds: 1600)));
    expect(highest, lessThanOrEqualTo(const Duration(milliseconds: 2400)));
    expect(lowest, lessThan(base));
    expect(highest, greaterThan(base));
  });
}
