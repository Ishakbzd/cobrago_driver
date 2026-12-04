import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/sync/outbox_failure_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const policy = OutboxFailurePolicy();

  test('no response and a server failure ask for a later retry', () {
    expect(
      policy.decide(const NetworkFailure()).action,
      OutboxFailureAction.retry,
    );
    expect(
      policy.decide(const ServerFailure()).action,
      OutboxFailureAction.retry,
    );
  });

  test('a rate limit retries on the backoff schedule', () {
    expect(
      policy.decide(const RateLimitedFailure()).action,
      OutboxFailureAction.retry,
    );
  });

  test('a still-running conflict retries with the same key later', () {
    expect(
      policy.decide(const ConflictFailure()).action,
      OutboxFailureAction.retry,
    );
  });

  test('an unauthenticated answer pauses the outbox and keeps the action', () {
    final decision = policy.decide(const UnauthenticatedFailure());

    expect(decision.action, OutboxFailureAction.pauseAndKeep);
    expect(decision.logDefect, isFalse);
  });

  test('a forbidden answer pauses the outbox and rejects the action', () {
    final decision = policy.decide(const ForbiddenFailure());

    expect(decision.action, OutboxFailureAction.pauseAndReject);
  });

  test('a not-found answer rejects the action', () {
    expect(
      policy.decide(const NotFoundFailure()).action,
      OutboxFailureAction.reject,
    );
  });

  test('an invalid state that the server is already past is superseded', () {
    final decision = policy.decide(
      const InvalidStateFailure(),
      alreadyApplied: true,
    );

    expect(decision.action, OutboxFailureAction.supersede);
  });

  test('an invalid state that the server is not past is rejected', () {
    final decision = policy.decide(const InvalidStateFailure());

    expect(decision.action, OutboxFailureAction.reject);
  });

  test(
    'a validation failure and an idempotency mismatch reject the action',
    () {
      expect(
        policy.decide(const ValidationFailure()).action,
        OutboxFailureAction.reject,
      );

      final mismatch = policy.decide(const IdempotencyMismatchFailure());
      expect(mismatch.action, OutboxFailureAction.reject);
      expect(mismatch.logDefect, isTrue);
    },
  );

  test('an unknown failure is retried and never dropped', () {
    final decision = policy.decide(const UnknownFailure());

    expect(decision.action, OutboxFailureAction.retry);
    expect(decision.logDefect, isTrue);
  });
}
