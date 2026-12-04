import 'dart:async';

/// The worker's timer, injected so tests push ticks instead of waiting
/// (`TDD_STRATEGY.md` section 5, O-19).
abstract interface class OutboxTickSource {
  Stream<void> get ticks;

  void start();

  void stop();
}

class PeriodicOutboxTicker implements OutboxTickSource {
  PeriodicOutboxTicker({this.interval = const Duration(seconds: 15)});

  final Duration interval;
  final StreamController<void> _controller = StreamController<void>.broadcast();
  Timer? _timer;

  @override
  Stream<void> get ticks => _controller.stream;

  @override
  void start() {
    _timer ??= Timer.periodic(interval, (_) => _controller.add(null));
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> dispose() => _controller.close();
}
