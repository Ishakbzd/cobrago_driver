import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';

/// The authentication contract. Routes 1 to 4 of the API contract map.
///
/// No method exposes the token: it is stored by the implementation in
/// `core/storage` and attached by the auth interceptor.
abstract interface class AuthRepository {
  /// Signs in and stores the token on success.
  Future<Result<void>> signIn({
    required String identifier,
    required String password,
  });

  /// Clears the local session at once, then revokes this device's token.
  /// A failed revoke is retried once at the next app start (O-4).
  Future<Result<void>> signOut();

  /// Revokes every device's token, then clears the local session. Server
  /// first: an offline attempt fails and keeps the session (O-5).
  Future<Result<void>> signOutEverywhere();

  Future<Result<List<DeviceSession>>> listSessions();

  /// Reads secure storage only. A missing or unreadable token is signed out;
  /// this never touches the network.
  Future<AuthState> restoreSession();

  /// Emits only the server-driven transitions: session expired and account
  /// deactivated. Clearing the token on expiry happens here.
  Stream<AuthState> observeAuthState();

  /// Retries a revoke left pending by an offline sign-out, once per start.
  Future<void> retryPendingRevoke();
}
