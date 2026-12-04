import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/sync/outbox_action.dart';

/// Sends one action and answers whether the server is already past it.
class OutboxActionHandler {
  const OutboxActionHandler({
    required this.actionType,
    required this.send,
    this.alreadyApplied = _neverApplied,
  });

  /// For example `ride.advance`. One handler per type.
  final String actionType;

  /// Performs the request with the row's frozen payload and key.
  final Future<Result<void>> Function(OutboxAction action) send;

  /// True when a 409 `INVALID_STATE` shows the server is already past the
  /// target, so the row can be removed quietly (T-OFF-03).
  final Future<bool> Function(OutboxAction action) alreadyApplied;

  static Future<bool> _neverApplied(OutboxAction action) async => false;
}

/// The feature-owned handlers, one per action type (`ARCHITECTURE.md` 11).
///
/// T-06 proves the engine with fake handlers; each producer registers its own
/// from T-07 onward.
class OutboxActionRegistry {
  OutboxActionRegistry([Iterable<OutboxActionHandler> handlers = const []]) {
    handlers.forEach(register);
  }

  final Map<String, OutboxActionHandler> _handlers = {};

  Iterable<OutboxActionHandler> get handlers => _handlers.values;

  void register(OutboxActionHandler handler) {
    if (_handlers.containsKey(handler.actionType)) {
      throw StateError(
        'An outbox handler is already registered for ${handler.actionType}.',
      );
    }
    _handlers[handler.actionType] = handler;
  }

  OutboxActionHandler handlerFor(String actionType) {
    final handler = _handlers[actionType];
    if (handler == null) {
      throw StateError('No outbox handler is registered for $actionType.');
    }
    return handler;
  }
}
