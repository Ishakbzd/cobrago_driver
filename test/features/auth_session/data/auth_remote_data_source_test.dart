import 'dart:convert';
import 'dart:io';

import 'package:cobrago_driver/core/config/app_config.dart';
import 'package:cobrago_driver/core/network/auth_interceptor.dart';
import 'package:cobrago_driver/core/network/dio_factory.dart';
import 'package:cobrago_driver/core/network/session_signals.dart';
import 'package:cobrago_driver/core/storage/token_store.dart';
import 'package:cobrago_driver/features/auth_session/data/auth_remote_data_source.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/capturing_http_adapter.dart';

class MockTokenStore extends Mock implements TokenStore {}

Object _fixture(String path) {
  return jsonDecode(File(path).readAsStringSync()) as Object;
}

Dio _dio() {
  return const DioFactory().create(
    config: AppConfig.fromMap({
      'APP_ENV': 'dev',
      'API_BASE_URL': 'https://api.example.com',
    }),
  );
}

void main() {
  test('sign-in posts identifier and password to /auth/login and nothing '
      'else', () async {
    final dio = _dio();
    DioAdapter(dio: dio).onPost(
      '/auth/login',
      (server) => server.reply(
        200,
        _fixture('test/fixtures/api/auth/login_success.json'),
      ),
      data: {
        'identifier': 'driver@example.com',
        'password': 's3cret-pass',
      },
    );

    final model = await AuthRemoteDataSource(dio).signIn(
      identifier: 'driver@example.com',
      password: 's3cret-pass',
    );

    expect(model.token, '1|auth-fixture-token-value');
  });

  test('the stored token is attached as the bearer header on '
      'GET /auth/sessions', () async {
    final tokenStore = MockTokenStore();
    when(tokenStore.readToken).thenAnswer((_) async => 'stored-token');
    final signals = SessionSignals();
    addTearDown(signals.dispose);
    final adapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/auth/sessions.json'),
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
    )..httpClientAdapter = adapter;

    final sessions = await AuthRemoteDataSource(dio).listSessions();

    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer stored-token',
    );
    expect(sessions, hasLength(2));
    expect(sessions.first.toEntity().id, 'session-1');
  });

  test('sign-out sends DELETE to /auth/sessions/current with the explicit '
      'token', () async {
    final adapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
    );
    final source = AuthRemoteDataSource(_dio()..httpClientAdapter = adapter);

    await source.signOut(token: 'revoked-token');

    expect(adapter.lastRequest!.method, 'DELETE');
    expect(adapter.lastRequest!.uri.path, endsWith('/auth/sessions/current'));
    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer revoked-token',
    );
  });

  test('sign-out-everywhere sends DELETE to /auth/sessions with the explicit '
      'token', () async {
    final adapter = CapturingHttpAdapter(
      statusCode: 200,
      body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
    );
    final source = AuthRemoteDataSource(_dio()..httpClientAdapter = adapter);

    await source.signOutEverywhere(token: 'revoked-token');

    expect(adapter.lastRequest!.method, 'DELETE');
    expect(adapter.lastRequest!.uri.path, endsWith('/auth/sessions'));
    expect(
      adapter.lastRequest!.headers['Authorization'],
      'Bearer revoked-token',
    );
  });

  test('no auth call carries an Idempotency-Key', () async {
    final cases =
        <({String name, Object body, Future<void> Function(Dio) run})>[
          (
            name: 'login',
            body: _fixture('test/fixtures/api/auth/login_success.json'),
            run: (dio) => AuthRemoteDataSource(
              dio,
            ).signIn(identifier: 'driver@example.com', password: 'pw'),
          ),
          (
            name: 'sessions',
            body: _fixture('test/fixtures/api/auth/sessions.json'),
            run: (dio) => AuthRemoteDataSource(dio).listSessions(),
          ),
          (
            name: 'sign-out',
            body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
            run: (dio) => AuthRemoteDataSource(dio).signOut(token: 't'),
          ),
          (
            name: 'sign-out-everywhere',
            body: _fixture('test/fixtures/api/envelope/success_null_data.json'),
            run: (dio) =>
                AuthRemoteDataSource(dio).signOutEverywhere(token: 't'),
          ),
        ];

    for (final scenario in cases) {
      final adapter = CapturingHttpAdapter(
        statusCode: 200,
        body: scenario.body,
      );
      await scenario.run(_dio()..httpClientAdapter = adapter);

      expect(
        adapter.lastRequest!.headers.containsKey('Idempotency-Key'),
        isFalse,
        reason: '${scenario.name} must not carry a key until T-06',
      );
    }
  });
}
