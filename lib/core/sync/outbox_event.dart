import 'package:cobrago_driver/core/sync/outbox_action.dart';

/// Announced by the worker so later screens and the active-job refresh
/// (I-24) can react. A superseded action is removed quietly.
sealed class OutboxEvent {
  const OutboxEvent(this.action);

  final OutboxAction action;
}

final class OutboxActionApplied extends OutboxEvent {
  const OutboxActionApplied(super.action);
}

final class OutboxActionRejected extends OutboxEvent {
  const OutboxActionRejected(super.action, {required this.failureType});

  /// The failure type name only; never the backend `message`.
  final String failureType;
}
