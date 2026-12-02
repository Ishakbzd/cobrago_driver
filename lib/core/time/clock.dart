/// The source of "now". Injected wherever time matters, so tests control it
/// (`TDD_STRATEGY.md` section 5).
abstract class Clock {
  const Clock();

  /// The current instant, always in UTC.
  DateTime now();

  /// Time elapsed since [instant], measured by this clock.
  Duration since(DateTime instant) => now().difference(instant);
}

/// Wall clock. The only place in the app that reads the device time.
final class SystemClock extends Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}
