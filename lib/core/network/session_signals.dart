import 'dart:async';

/// The two server-driven session transitions of `ARCHITECTURE.md` section 6.
enum SessionSignal { expired, deactivated }

/// A broadcast of 401 and 403 answers, fed by the auth interceptor and read
/// by the `auth_session` feature.
///
/// Pure Dart, so the domain side may consume it. A duplicate signal (a storm
/// of 401s while several calls are in flight) is harmless: the feature's
/// transition is idempotent.
class SessionSignals {
  final StreamController<SessionSignal> _controller =
      StreamController<SessionSignal>.broadcast();

  Stream<SessionSignal> get signals => _controller.stream;

  void emit(SessionSignal signal) {
    if (_controller.isClosed) return;
    _controller.add(signal);
  }

  Future<void> dispose() => _controller.close();
}
