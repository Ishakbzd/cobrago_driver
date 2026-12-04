import 'dart:math';

/// The backoff schedule from `OFFLINE_AND_SYNC.md` section 7 (O-19).
class OutboxRetryPolicy {
  OutboxRetryPolicy({
    required Random random,
    this.baseDelay = const Duration(seconds: 2),
    this.maxDelay = const Duration(minutes: 5),
    this.jitterRatio = 0.2,
  }) : _random = random;

  final Random _random;
  final Duration baseDelay;
  final Duration maxDelay;
  final double jitterRatio;

  /// The delay after the given number of failed attempts (1 is the first
  /// retry). Doubles from [baseDelay], capped at [maxDelay], with jitter.
  Duration delayFor(int attempts) {
    final exponent = attempts <= 1 ? 0 : attempts - 1;
    final scheduled = min(
      baseDelay.inMilliseconds * pow(2.0, exponent.toDouble()),
      maxDelay.inMilliseconds.toDouble(),
    );
    final factor = 1 + ((_random.nextDouble() * 2) - 1) * jitterRatio;
    return Duration(milliseconds: (scheduled * factor).round());
  }
}
