import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/network/dio_error_mapper.dart';
import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:cobrago_driver/core/sync/id_generator.dart';
import 'package:cobrago_driver/features/auth_session/data/auth_remote_data_source.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_repository.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';
import 'package:dio/dio.dart';

/// Owns the token lifecycle: the only class that writes it to the store.
///
/// The token never leaves this layer. Sign-out is local-first (DRV-F01
/// section 7) and sign-out-everywhere is server-first (O-5).
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required AuthRemoteDataSource remote,
    required TokenStore tokenStore,
    required SessionSignals signals,
    required IdGenerator idGenerator,
  }) : _remote = remote,
       _tokenStore = tokenStore,
       _signals = signals,
       _idGenerator = idGenerator;

  static const DioErrorMapper _errorMapper = DioErrorMapper();

  final AuthRemoteDataSource _remote;
  final TokenStore _tokenStore;
  final SessionSignals _signals;
  final IdGenerator _idGenerator;

  @override
  Future<Result<void>> signIn({
    required String identifier,
    required String password,
  }) async {
    try {
      final model = await _remote.signIn(
        identifier: identifier,
        password: password,
      );
      await _tokenStore.writeToken(model.token);
      return const Success<void>(null);
    } on DioException catch (error) {
      return Failure<void>(_errorMapper.map(error));
    } on FormatException {
      return const Failure<void>(UnknownFailure());
    }
  }

  @override
  Future<Result<void>> signOut() async {
    final token = await _tokenStore.readToken();
    await _tokenStore.clearToken();
    if (token == null) return const Success<void>(null);

    try {
      await _remote.signOut(
        token: token,
        idempotencyKey: _idGenerator.newKey(),
      );
    } on DioException {
      // The driver is signed out either way; the revoke is retried once at
      // the next app start (O-4).
      await _tokenStore.writePendingRevokeToken(token);
    }
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> signOutEverywhere() async {
    final token = await _tokenStore.readToken();
    if (token == null) return const Success<void>(null);

    try {
      await _remote.signOutEverywhere(
        token: token,
        idempotencyKey: _idGenerator.newKey(),
      );
    } on DioException catch (error) {
      return Failure<void>(_errorMapper.map(error));
    }
    await _tokenStore.clearToken();
    return const Success<void>(null);
  }

  @override
  Future<Result<List<DeviceSession>>> listSessions() async {
    try {
      final models = await _remote.listSessions();
      return Success<List<DeviceSession>>([
        for (final model in models) model.toEntity(),
      ]);
    } on DioException catch (error) {
      return Failure<List<DeviceSession>>(_errorMapper.map(error));
    } on FormatException {
      return const Failure<List<DeviceSession>>(UnknownFailure());
    }
  }

  @override
  Future<AuthState> restoreSession() async {
    try {
      final token = await _tokenStore.readToken();
      return token == null ? const SignedOut() : const SignedInActivated();
    } on Exception {
      // An unreadable store is not a signed-in state, and start-up must not
      // crash on it.
      return const SignedOut();
    }
  }

  @override
  Stream<AuthState> observeAuthState() {
    return _signals.signals.asyncMap((signal) async {
      switch (signal) {
        case SessionSignal.expired:
          try {
            await _tokenStore.clearToken();
          } on Exception {
            // The transition matters more than a failed delete; the next
            // launch sees no token only if the delete finally worked.
          }
          return const SessionExpired();
        case SessionSignal.deactivated:
          return const SignedInDeactivated();
      }
    });
  }

  @override
  Future<void> retryPendingRevoke() async {
    final token = await _tokenStore.readPendingRevokeToken();
    if (token == null) return;

    try {
      await _remote.signOut(
        token: token,
        idempotencyKey: _idGenerator.newKey(),
      );
    } on DioException {
      // Best effort, once per start (O-4); the pending key is cleared anyway.
    }
    await _tokenStore.clearPendingRevokeToken();
  }
}
