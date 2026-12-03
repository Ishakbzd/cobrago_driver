import 'dart:async';

import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';

/// A hand-rolled repository for the use-case and Bloc tests.
///
/// Every call is recorded and every result is settable, so a test can prove
/// that a use case passes its arguments through and returns the result
/// unchanged. [states] is where a test pushes a signal into the feature.
class FakeAuthRepository implements AuthRepository {
  Result<void> signInResult = const Success<void>(null);
  Result<void> signOutResult = const Success<void>(null);
  Result<void> signOutEverywhereResult = const Success<void>(null);
  Result<List<DeviceSession>> listSessionsResult =
      const Success<List<DeviceSession>>([]);
  AuthState restoreResult = const SignedOut();

  final StreamController<AuthState> states =
      StreamController<AuthState>.broadcast();

  String? lastIdentifier;
  String? lastPassword;

  /// When set, a sign-in waits for this before answering, so a test can hold
  /// one submission in flight.
  Completer<void>? signInGate;

  /// When set, the start-up restore waits for this, so a test can see the
  /// splash while the store is still unread.
  Completer<void>? restoreGate;

  /// When set, the sessions read waits for this, so a test can see the
  /// sessions page in its loading state.
  Completer<void>? listSessionsGate;
  int signInCalls = 0;
  int signOutCalls = 0;
  int signOutEverywhereCalls = 0;
  int listSessionsCalls = 0;
  int restoreCalls = 0;
  int observeCalls = 0;
  int retryPendingRevokeCalls = 0;

  @override
  Future<Result<void>> signIn({
    required String identifier,
    required String password,
  }) async {
    signInCalls++;
    lastIdentifier = identifier;
    lastPassword = password;
    final gate = signInGate;
    if (gate != null) await gate.future;
    return signInResult;
  }

  @override
  Future<Result<void>> signOut() async {
    signOutCalls++;
    return signOutResult;
  }

  @override
  Future<Result<void>> signOutEverywhere() async {
    signOutEverywhereCalls++;
    return signOutEverywhereResult;
  }

  @override
  Future<Result<List<DeviceSession>>> listSessions() async {
    listSessionsCalls++;
    final gate = listSessionsGate;
    if (gate != null) await gate.future;
    return listSessionsResult;
  }

  @override
  Future<AuthState> restoreSession() async {
    restoreCalls++;
    final gate = restoreGate;
    if (gate != null) await gate.future;
    return restoreResult;
  }

  @override
  Stream<AuthState> observeAuthState() {
    observeCalls++;
    return states.stream;
  }

  @override
  Future<void> retryPendingRevoke() async {
    retryPendingRevokeCalls++;
  }

  Future<void> dispose() => states.close();
}
