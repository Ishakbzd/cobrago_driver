import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/l10n/generated/app_localizations.dart';

/// Maps a domain failure to a localized message
/// (`ARCHITECTURE.md` section 9, I-16).
///
/// The backend `message` is never displayed; the failure type decides the
/// text. The switch is exhaustive, so a new failure cannot be forgotten.
extension FailureMessage on AppLocalizations {
  /// The calm, localized text for [failure].
  String messageFor(AppFailure failure) {
    return switch (failure) {
      NetworkFailure() => errorNetwork,
      UnauthenticatedFailure() => errorUnauthenticated,
      ForbiddenFailure() => errorForbidden,
      NotFoundFailure() => errorNotFound,
      InvalidStateFailure() => errorInvalidState,
      ConflictFailure() => errorConflict,
      ValidationFailure() => errorValidation,
      IdempotencyMismatchFailure() => errorIdempotencyMismatch,
      RateLimitedFailure() => errorRateLimited,
      ServerFailure() => errorServer,
      UnknownFailure() => errorUnknown,
    };
  }
}
