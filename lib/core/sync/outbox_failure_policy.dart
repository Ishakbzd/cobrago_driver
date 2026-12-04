import 'package:cobrago_driver/core/error/failure.dart';

/// What the worker does with the in-flight row after a failure.
enum OutboxFailureAction {
  /// Leave the row pending for a later attempt on the backoff schedule.
  retry,

  /// Mark the row rejected and block its later siblings.
  reject,

  /// The server is already past the target: remove the row quietly.
  supersede,

  /// Pause the outbox and leave the row pending without counting an attempt.
  pauseAndKeep,

  /// Pause the outbox and reject the in-flight row.
  pauseAndReject,
}

class OutboxFailureDecision {
  const OutboxFailureDecision(this.action, {this.logDefect = false});

  final OutboxFailureAction action;

  /// True when the answer means an app defect, never a driver mistake.
  final bool logDefect;
}

/// The outcome table of `OFFLINE_AND_SYNC.md` section 7 (O-20).
///
/// Only the failure type matters: the backend `message` is never read.
class OutboxFailurePolicy {
  const OutboxFailurePolicy();

  OutboxFailureDecision decide(
    AppFailure failure, {
    bool alreadyApplied = false,
  }) {
    return switch (failure) {
      NetworkFailure() => const OutboxFailureDecision(
        OutboxFailureAction.retry,
      ),
      ServerFailure() => const OutboxFailureDecision(OutboxFailureAction.retry),
      RateLimitedFailure() => const OutboxFailureDecision(
        OutboxFailureAction.retry,
      ),
      ConflictFailure() => const OutboxFailureDecision(
        OutboxFailureAction.retry,
      ),
      UnauthenticatedFailure() => const OutboxFailureDecision(
        OutboxFailureAction.pauseAndKeep,
      ),
      ForbiddenFailure() => const OutboxFailureDecision(
        OutboxFailureAction.pauseAndReject,
      ),
      NotFoundFailure() => const OutboxFailureDecision(
        OutboxFailureAction.reject,
      ),
      InvalidStateFailure() => OutboxFailureDecision(
        alreadyApplied
            ? OutboxFailureAction.supersede
            : OutboxFailureAction.reject,
      ),
      ValidationFailure() => const OutboxFailureDecision(
        OutboxFailureAction.reject,
      ),
      IdempotencyMismatchFailure() => const OutboxFailureDecision(
        OutboxFailureAction.reject,
        logDefect: true,
      ),
      UnknownFailure() => const OutboxFailureDecision(
        OutboxFailureAction.retry,
        logDefect: true,
      ),
    };
  }
}
