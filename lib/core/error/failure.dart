import 'package:equatable/equatable.dart';

/// Base type for every domain failure.
///
/// A failure carries no user-facing text: the presentation layer maps the
/// type to a localized message. See `DECISIONS.md` I-16 and section 9 of
/// `ARCHITECTURE.md`.
sealed class AppFailure extends Equatable {
  const AppFailure();

  @override
  List<Object?> get props => const [];
}

/// No response: offline or a timeout.
final class NetworkFailure extends AppFailure {
  const NetworkFailure();
}

/// 401 `UNAUTHENTICATED`: sign in again. Tokens are never refreshed (I-23).
final class UnauthenticatedFailure extends AppFailure {
  const UnauthenticatedFailure();
}

/// 403 `FORBIDDEN`: not your job, or a deactivated account (Q-021).
final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure();
}

/// 404 `NOT_FOUND`: the job is no longer available to this driver.
final class NotFoundFailure extends AppFailure {
  const NotFoundFailure();
}

/// 409 `INVALID_STATE`: the server is further along; refresh the job.
final class InvalidStateFailure extends AppFailure {
  const InvalidStateFailure();
}

/// 409 `CONFLICT`: the same request is still running (I-22); retry the same
/// key after the lock.
final class ConflictFailure extends AppFailure {
  const ConflictFailure();
}

/// 422 `VALIDATION_ERROR`: the field errors come from the response `errors`.
final class ValidationFailure extends AppFailure {
  const ValidationFailure({this.fieldErrors = const {}});

  final Map<String, List<String>> fieldErrors;

  @override
  List<Object?> get props => [
    for (final key in fieldErrors.keys.toList()..sort()) ...[
      key,
      fieldErrors[key]!.join('\u0000'),
    ],
  ];
}

/// 422 `IDEMPOTENCY_MISMATCH`: an app defect; log it, never rewrite the body.
final class IdempotencyMismatchFailure extends AppFailure {
  const IdempotencyMismatchFailure();
}

/// 429: back off.
final class RateLimitedFailure extends AppFailure {
  const RateLimitedFailure();
}

/// 5xx: retry later.
final class ServerFailure extends AppFailure {
  const ServerFailure();
}

/// Anything else.
final class UnknownFailure extends AppFailure {
  const UnknownFailure();
}
