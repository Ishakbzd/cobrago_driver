import 'package:cobrago_driver/core/error/failure.dart';

/// Maps an HTTP status and a backend `error_code` to a domain failure.
///
/// The code wins; the status is the fallback. The backend `message` is never
/// read (I-16, `03_API/ERROR_MAP.md`).
class ErrorMapper {
  const ErrorMapper();

  AppFailure map({
    int? statusCode,
    String? errorCode,
    Map<String, List<String>>? fieldErrors,
  }) {
    if (statusCode == null) return const NetworkFailure();

    final errors = fieldErrors ?? const <String, List<String>>{};

    switch (errorCode) {
      case 'VALIDATION_ERROR':
      case 'WAIT_NOT_ELAPSED':
        return ValidationFailure(fieldErrors: errors);
      case 'UNAUTHENTICATED':
        return const UnauthenticatedFailure();
      case 'FORBIDDEN':
        return const ForbiddenFailure();
      case 'NOT_FOUND':
        return const NotFoundFailure();
      case 'INVALID_STATE':
        return const InvalidStateFailure();
      case 'CONFLICT':
        return const ConflictFailure();
      case 'IDEMPOTENCY_MISMATCH':
        return const IdempotencyMismatchFailure();
    }

    if (statusCode >= 500) return const ServerFailure();

    return switch (statusCode) {
      401 => const UnauthenticatedFailure(),
      403 => const ForbiddenFailure(),
      404 => const NotFoundFailure(),
      // 409 without a known code is genuinely ambiguous in ERROR_MAP (O-1):
      // two failures are documented for it. It falls through to UnknownFailure
      // rather than guessing which one applies.
      422 => ValidationFailure(fieldErrors: errors),
      429 => const RateLimitedFailure(),
      _ => const UnknownFailure(),
    };
  }
}
