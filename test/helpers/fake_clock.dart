import 'package:cobrago_driver/core/time/clock.dart';

/// A controllable [Clock] for tests. Never rely on wall time.
class FakeClock extends Clock {
  FakeClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration duration) {
    _now = _now.add(duration);
  }
}
