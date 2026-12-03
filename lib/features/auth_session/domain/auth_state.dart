import 'package:equatable/equatable.dart';

/// The app session state, fixed by `ARCHITECTURE.md` section 10 and
/// `DRV-F01` section 5.
///
/// The token itself never enters the domain: it stays behind `core/storage`.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const [];
}

/// No stored session: the sign-in screen is the only reachable one.
final class SignedOut extends AuthState {
  const SignedOut();
}

/// A stored session; the account is assumed activated until a Driver endpoint
/// answers 403 (I-18). The app never probes with an extra call.
final class SignedInActivated extends AuthState {
  const SignedInActivated();
}

/// A Driver endpoint answered 403: only the deactivated screen is reachable
/// (Q-021).
final class SignedInDeactivated extends AuthState {
  const SignedInDeactivated();
}

/// A protected route answered 401. The outbox and cache are kept and the
/// driver returns to sign-in (T-SEC-02).
final class SessionExpired extends AuthState {
  const SessionExpired();
}
