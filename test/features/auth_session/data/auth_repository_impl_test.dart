import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/error/failure.dart';
import 'package:cobrago_driver/core/error/result.dart';
import 'package:cobrago_driver/core/logging/app_logger.dart';
import 'package:cobrago_driver/core/network/auth_interceptor.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:cobrago_driver/core/sync/id_generator.dart';
import 'package:cobrago_driver/features/auth_session/data/auth_remote_data_source.dart';
import 'package:cobrago_driver/features/auth_session/data/auth_repository_impl.dart';
import 'package:cobrago_driver/features/auth_session/data/device_session_model.dart';
import 'package:cobrago_driver/features/auth_session/data/sign_in_response_model.dart';
import 'package:cobrago_driver/features/auth_session/domain/auth_state.dart';
import 'package:cobrago_driver/features/auth_session/domain/device_session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/capturing_http_adapter.dart';
import '../../../helpers/capturing_log_output.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

class MockTokenStore extends Mock implements TokenStore {}

class _SequentialIdGenerator implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'id-${++_next}';

  @override
  String newKey() => 'key-${++_next}';
}

Map<String, dynamic> _fixture(String path) {
  return jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
}

DioException _error(int statusCode, Map<String, dynamic> body) {
  final options = RequestOptions(path: '/auth/login');
  return DioException(
    requestOptions: options,
    response: Response<Object?>(
      requestOptions: options,
      statusCode: statusCode,
      data: body,
    ),
    type: DioExceptionType.badResponse,
  );
}

DioException _offline() {
  return DioException.connectionError(
    requestOptions: RequestOptions(path: '/auth/sessions/current'),
    reason: 'offline',
  );
}

void main() {
  late MockAuthRemoteDataSource remote;
  late MockTokenStore tokenStore;
  late SessionSignals signals;
  late _SequentialIdGenerator idGenerator;
  late AuthRepositoryImpl repository;

  setUp(() {
    remote = MockAuthRemoteDataSource();
    tokenStore = MockTokenStore();
    signals = SessionSignals();
    idGenerator = _SequentialIdGenerator();
    repository = AuthRepositoryImpl(
      remote: remote,
      tokenStore: tokenStore,
      signals: signals,
      idGenerator: idGenerator,
    );

    when(() => tokenStore.readToken()).thenAnswer((_) async => null);
    when(
      () => tokenStore.writeToken(any()),
    ).thenAnswer((_) async {});
    when(() => tokenStore.clearToken()).thenAnswer((_) async {});
    when(
      () => tokenStore.writePendingRevokeToken(any()),
    ).thenAnswer((_) async {});
    when(
      () => tokenStore.readPendingRevokeToken(),
    ).thenAnswer((_) async => null);
    when(
      () => tokenStore.clearPendingRevokeToken(),
    ).thenAnswer((_) async {});
  });

  tearDown(() => signals.dispose());

  test('a successful sign-in stores the token in the token store and reports '
      'signed in', () async {
    when(
      () => remote.signIn(
        identifier: 'driver@example.com',
        password: 's3cret-pass',
      ),
    ).thenAnswer((_) async => const SignInResponseModel(token: 'new-token'));

    final result = await repository.signIn(
      identifier: 'driver@example.com',
      password: 's3cret-pass',
    );

    expect(result, const Success<void>(null));
    verify(() => tokenStore.writeToken('new-token')).called(1);
  });

  test(
    'a 401 on sign-in maps to UnauthenticatedFailure and stores nothing',
    () async {
      when(
        () => remote.signIn(
          identifier: any(named: 'identifier'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        _error(401, _fixture('test/fixtures/api/errors/unauthenticated.json')),
      );

      final result = await repository.signIn(
        identifier: 'driver@example.com',
        password: 'wrong',
      );

      expect(result, const Failure<void>(UnauthenticatedFailure()));
      verifyNever(() => tokenStore.writeToken(any()));
    },
  );

  test('a 422 maps to ValidationFailure with the field errors', () async {
    when(
      () => remote.signIn(
        identifier: any(named: 'identifier'),
        password: any(named: 'password'),
      ),
    ).thenThrow(
      _error(422, _fixture('test/fixtures/api/errors/validation_error.json')),
    );

    final result = await repository.signIn(
      identifier: '',
      password: '',
    );

    expect(
      result,
      const Failure<void>(
        ValidationFailure(
          fieldErrors: {
            'identifier': ['The identifier field is required.'],
            'password': ['The password field is required.'],
          },
        ),
      ),
    );
  });

  test('a 429 maps to RateLimitedFailure', () async {
    when(
      () => remote.signIn(
        identifier: any(named: 'identifier'),
        password: any(named: 'password'),
      ),
    ).thenThrow(
      _error(429, _fixture('test/fixtures/api/errors/too_many_requests.json')),
    );

    final result = await repository.signIn(identifier: 'a', password: 'b');

    expect(result, const Failure<void>(RateLimitedFailure()));
  });

  test('listSessions maps the models to entities', () async {
    when(() => remote.listSessions()).thenAnswer(
      (_) async => [
        DeviceSessionModel.fromJson({
          'id': 'session-1',
          'name': 'Dispatch tablet',
          'abilities': ['customer'],
          'created_at': '2026-11-30T14:05:00Z',
          'last_used_at': null,
        }),
      ],
    );

    final result = await repository.listSessions();

    expect(result, isA<Success<List<DeviceSession>>>());
    final sessions = (result as Success<List<DeviceSession>>).value;
    expect(sessions, hasLength(1));
    expect(sessions.first.id, 'session-1');
    expect(sessions.first.name, 'Dispatch tablet');
  });

  test('sign-out clears the stored token first and marks the revoke pending '
      'when it fails', () async {
    final events = <String>[];
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');
    when(() => tokenStore.clearToken()).thenAnswer((_) async {
      events.add('clear');
    });
    when(
      () => tokenStore.writePendingRevokeToken('stored-token'),
    ).thenAnswer((_) async {
      events.add('pending');
    });
    when(
      () => remote.signOut(
        token: 'stored-token',
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(_offline());

    final result = await repository.signOut();

    expect(result, const Success<void>(null));
    expect(events, ['clear', 'pending']);
  });

  test('sign-out on a reachable server clears the token and leaves no pending '
      'revoke', () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');
    when(
      () => remote.signOut(
        token: 'stored-token',
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async {});

    final result = await repository.signOut();

    expect(result, const Success<void>(null));
    verify(() => tokenStore.clearToken()).called(1);
    verifyNever(() => tokenStore.writePendingRevokeToken(any()));
  });

  test('sign-out-everywhere is server-first: a network failure keeps the '
      'token', () async {
    final events = <String>[];
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');
    when(() => tokenStore.clearToken()).thenAnswer((_) async {
      events.add('clear');
    });
    when(
      () => remote.signOutEverywhere(
        token: 'stored-token',
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(_offline());

    final result = await repository.signOutEverywhere();

    expect(result, const Failure<void>(NetworkFailure()));
    expect(events, isEmpty);
  });

  test(
    'sign-out-everywhere clears the token after the server succeeds',
    () async {
      final events = <String>[];
      when(
        () => tokenStore.readToken(),
      ).thenAnswer((_) async => 'stored-token');
      when(() => tokenStore.clearToken()).thenAnswer((_) async {
        events.add('clear');
      });
      when(
        () => remote.signOutEverywhere(
          token: 'stored-token',
          idempotencyKey: any(named: 'idempotencyKey'),
        ),
      ).thenAnswer((_) async {
        events.add('revoke');
      });

      final result = await repository.signOutEverywhere();

      expect(result, const Success<void>(null));
      expect(events, ['revoke', 'clear']);
    },
  );

  test('each sign-out action gets its own key from the generator', () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');
    when(
      () => remote.signOut(
        token: any(named: 'token'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => remote.signOutEverywhere(
        token: any(named: 'token'),
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenAnswer((_) async {});

    await repository.signOut();
    await repository.signOutEverywhere();

    verify(
      () => remote.signOut(token: 'stored-token', idempotencyKey: 'key-1'),
    ).called(1);
    verify(
      () => remote.signOutEverywhere(
        token: 'stored-token',
        idempotencyKey: 'key-2',
      ),
    ).called(1);
  });

  test('a pending revoke is retried once at the next bootstrap and cleared '
      'either way', () async {
    final events = <String>[];
    when(
      () => tokenStore.readPendingRevokeToken(),
    ).thenAnswer((_) async => 'pending-token');
    when(
      () => remote.signOut(
        token: 'pending-token',
        idempotencyKey: any(named: 'idempotencyKey'),
      ),
    ).thenThrow(_offline());
    when(() => tokenStore.clearPendingRevokeToken()).thenAnswer((_) async {
      events.add('cleared');
    });

    await repository.retryPendingRevoke();

    expect(events, ['cleared']);
  });

  test('restore reads the token store only and never the network', () async {
    when(() => tokenStore.readToken()).thenAnswer((_) async => 'stored-token');

    expect(await repository.restoreSession(), const SignedInActivated());
    verifyZeroInteractions(remote);
  });

  test('restore reports signed out when the store holds no token', () async {
    expect(await repository.restoreSession(), const SignedOut());
    verifyZeroInteractions(remote);
  });

  test('an expiry signal clears the token and emits session expired', () async {
    final first = repository.observeAuthState().first;

    signals.emit(SessionSignal.expired);

    expect(await first, const SessionExpired());
    verify(() => tokenStore.clearToken()).called(1);
  });

  test('a deactivation signal emits deactivated and keeps the token', () async {
    final first = repository.observeAuthState().first;

    signals.emit(SessionSignal.deactivated);

    expect(await first, const SignedInDeactivated());
    verifyNever(() => tokenStore.clearToken());
  });

  test(
    'no token value ever reaches a log line on a full sign-in roundtrip',
    () async {
      final output = CapturingLogOutput();
      final adapter = CapturingHttpAdapter(
        statusCode: 200,
        body: _fixture('test/fixtures/api/auth/login_success.json'),
      );
      final dio = const DioFactory().create(
        config: AppConfig.fromMap({
          'APP_ENV': 'dev',
          'API_BASE_URL': 'https://api.example.com',
        }),
        authInterceptor: AuthInterceptor(
          tokenStore: tokenStore,
          signals: signals,
        ),
        logger: AppLogger(
          name: 'http',
          level: AppLogLevel.debug,
          output: output,
        ),
      )..httpClientAdapter = adapter;
      final wired = AuthRepositoryImpl(
        remote: AuthRemoteDataSource(dio),
        tokenStore: tokenStore,
        signals: signals,
        idGenerator: idGenerator,
      );

      await wired.signIn(identifier: 'driver@example.com', password: 'pw');

      expect(output.lines, isNotEmpty);
      expect(
        output.lines.where(
          (line) => line.contains('1|auth-fixture-token-value'),
        ),
        isEmpty,
      );
    },
  );
}
